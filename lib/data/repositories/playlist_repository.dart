import 'package:sqflite/sqflite.dart';
import '../../core/database/database_helper.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';

class PlaylistRepository {
  PlaylistRepository._();
  static final PlaylistRepository instance = PlaylistRepository._();

  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<List<PlaylistModel>> getAllPlaylists() async {
    final db = await _db;
    final rows = await db.query('playlists', orderBy: 'updated_at DESC');
    final result = <PlaylistModel>[];

    for (final row in rows) {
      final pId = (row['id'] as num).toInt();
      final stats = await db.rawQuery('''
        SELECT COUNT(*) AS cnt, COALESCE(SUM(s.duration_ms), 0) AS total_dur
        FROM playlist_songs ps
        INNER JOIN songs s ON s.id = ps.song_id
        WHERE ps.playlist_id = ? AND s.is_available = 1
      ''', [pId]);

      final artRows = await db.rawQuery('''
        SELECT DISTINCT s.artwork_path
        FROM playlist_songs ps
        INNER JOIN songs s ON s.id = ps.song_id
        WHERE ps.playlist_id = ? AND s.artwork_path IS NOT NULL AND s.artwork_path != ''
        ORDER BY ps.position ASC
        LIMIT 4
      ''', [pId]);

      result.add(
        PlaylistModel.fromDb(
          row,
          songCount: (stats.first['cnt'] as num?)?.toInt() ?? 0,
          totalDurationMs: (stats.first['total_dur'] as num?)?.toInt() ?? 0,
          previewArtworks:
              artRows.map((a) => a['artwork_path'] as String).toList(),
        ),
      );
    }

    return result;
  }

  Future<PlaylistModel> createPlaylist({
    required String name,
    String description = '',
    String? coverPath,
    bool isPublicShare = false,
    List<int> initialSongIds = const [],
  }) async {
    final db = await _db;
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await db.transaction((txn) async {
      final playlistId = await txn.insert('playlists', {
        'name': name.trim(),
        'description': description.trim(),
        'cover_path': coverPath,
        'is_public_share': isPublicShare ? 1 : 0,
        'created_at': now,
        'updated_at': now,
      });

      for (var i = 0; i < initialSongIds.length; i++) {
        await txn.insert('playlist_songs', {
          'playlist_id': playlistId,
          'song_id': initialSongIds[i],
          'position': i,
          'added_at': now,
        });
      }
      return playlistId;
    });

    final all = await getAllPlaylists();
    return all.firstWhere((p) => p.id == id);
  }

  Future<void> updatePlaylist({
    required int playlistId,
    required String name,
    String? description,
    String? coverPath,
  }) async {
    final db = await _db;
    await db.update(
      'playlists',
      {
        'name': name.trim(),
        if (description != null) 'description': description.trim(),
        if (coverPath != null) 'cover_path': coverPath,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [playlistId],
    );
  }

  Future<void> deletePlaylist(int playlistId) async {
    final db = await _db;
    await db.delete('playlists', where: 'id = ?', whereArgs: [playlistId]);
  }

  Future<List<SongModel>> getPlaylistSongs(int playlistId) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT s.*, CASE WHEN f.song_id IS NOT NULL THEN 1 ELSE 0 END AS is_fav
      FROM playlist_songs ps
      INNER JOIN songs s ON s.id = ps.song_id
      LEFT JOIN favorites f ON f.song_id = s.id
      WHERE ps.playlist_id = ? AND s.is_available = 1
      ORDER BY ps.position ASC
    ''', [playlistId]);
    return rows.map(SongModel.fromDb).toList();
  }

  Future<void> addSongToPlaylist(int playlistId, int songId) async {
    final db = await _db;
    final existing = await db.query(
      'playlist_songs',
      where: 'playlist_id = ? AND song_id = ?',
      whereArgs: [playlistId, songId],
      limit: 1,
    );
    if (existing.isNotEmpty) return;

    final maxPosRow = await db.rawQuery(
      'SELECT COALESCE(MAX(position), -1) AS max_pos FROM playlist_songs WHERE playlist_id = ?',
      [playlistId],
    );
    final nextPos = ((maxPosRow.first['max_pos'] as num?)?.toInt() ?? -1) + 1;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert('playlist_songs', {
      'playlist_id': playlistId,
      'song_id': songId,
      'position': nextPos,
      'added_at': now,
    });
    await db.update(
      'playlists',
      {'updated_at': now},
      where: 'id = ?',
      whereArgs: [playlistId],
    );
  }

  Future<void> removeSongFromPlaylist(int playlistId, int songId) async {
    final db = await _db;
    await db.delete(
      'playlist_songs',
      where: 'playlist_id = ? AND song_id = ?',
      whereArgs: [playlistId, songId],
    );
    await db.update(
      'playlists',
      {'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [playlistId],
    );
  }

  Future<void> reorderPlaylistSongs(
    int playlistId,
    List<SongModel> orderedSongs,
  ) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (var i = 0; i < orderedSongs.length; i++) {
        await txn.update(
          'playlist_songs',
          {'position': i},
          where: 'playlist_id = ? AND song_id = ?',
          whereArgs: [playlistId, orderedSongs[i].id],
        );
      }
      await txn.update(
        'playlists',
        {'updated_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [playlistId],
      );
    });
  }
}