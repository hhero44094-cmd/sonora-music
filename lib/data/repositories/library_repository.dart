import 'dart:io';
import 'package:sqflite/sqflite.dart';
import '../../core/database/database_helper.dart';
import '../../services/native_media_service.dart';
import '../models/album_model.dart';
import '../models/artist_model.dart';
import '../models/folder_model.dart';
import '../models/genre_model.dart';
import '../models/lyrics_model.dart';
import '../models/song_model.dart';

enum SongSortOption {
  titleAz,
  dateAdded,
  mostPlayed,
  artist,
  duration,
}

class LibraryRepository {
  LibraryRepository._();
  static final LibraryRepository instance = LibraryRepository._();

  Future<Database> get _db => DatabaseHelper.instance.database;

  // ===========================================================================
  // DEVICE MEDIASTORE SCAN & SQLITE SYNC
  // ===========================================================================

  Future<int> syncDeviceLibrary() async {
    final scanned = await NativeMediaService.instance.scanAudioFiles();
    final db = await _db;

    final excludedRows = await db.query('excluded_folders');
    final excludedPaths =
        excludedRows.map((e) => e['folder_path'] as String).toSet();

    final filtered = scanned
        .where((s) => !excludedPaths.contains(s.folderPath))
        .toList();

    await db.transaction((txn) async {
      // Preserve existing play counts and technical info
      final existingRows = await txn.query(
        'songs',
        columns: [
          'media_store_id',
          'play_count',
          'last_played_at',
          'bitrate',
          'sample_rate',
        ],
      );
      final preserved = <int, Map<String, dynamic>>{
        for (final row in existingRows)
          (row['media_store_id'] as num).toInt(): row,
      };

      final scannedIds = <int>{};

      for (final song in filtered) {
        scannedIds.add(song.mediaStoreId);
        final prev = preserved[song.mediaStoreId];
        final merged = song.copyWith(
          playCount: (prev?['play_count'] as num?)?.toInt() ?? 0,
          lastPlayedAt: (prev?['last_played_at'] as num?)?.toInt() ?? 0,
          bitrate: (prev?['bitrate'] as num?)?.toInt() ?? 0,
          sampleRate: (prev?['sample_rate'] as num?)?.toInt() ?? 44100,
          isAvailable: true,
        );

        final exists = await txn.query(
          'songs',
          columns: ['id'],
          where: 'media_store_id = ? OR file_path = ?',
          whereArgs: [song.mediaStoreId, song.filePath],
          limit: 1,
        );

        if (exists.isEmpty) {
          await txn.insert(
            'songs',
            merged.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        } else {
          final rowId = (exists.first['id'] as num).toInt();
          await txn.update(
            'songs',
            merged.toDbMap(),
            where: 'id = ?',
            whereArgs: [rowId],
          );
        }
      }

      // Mark songs no longer on device/included folders unavailable
      if (scannedIds.isEmpty) {
        await txn.update('songs', {'is_available': 0});
      } else {
        final allExisting = await txn.query(
          'songs',
          columns: ['id', 'media_store_id'],
        );
        for (final row in allExisting) {
          final mId = (row['media_store_id'] as num).toInt();
          if (!scannedIds.contains(mId)) {
            await txn.delete(
              'songs',
              where: 'id = ?',
              whereArgs: [row['id']],
            );
          }
        }
      }

      await _rebuildDerivedTables(txn);
    });

    return filtered.length;
  }

  Future<void> _rebuildDerivedTables(Transaction txn) async {
    await txn.delete('albums');
    await txn.delete('artists');
    await txn.delete('genres');

    // Rebuild Albums
    await txn.execute('''
      INSERT INTO albums (id, title, artist, artist_id, artwork_path, year, song_count, total_duration_ms)
      SELECT
        CASE WHEN album_id > 0 THEN album_id ELSE ABS(id) + 1000000 END,
        album,
        MIN(artist),
        MIN(artist_id),
        MAX(artwork_path),
        MAX(year),
        COUNT(*),
        SUM(duration_ms)
      FROM songs
      WHERE is_available = 1
      GROUP BY album, CASE WHEN album_id > 0 THEN album_id ELSE id END
    ''');

    // Rebuild Artists
    final artistRows = await txn.rawQuery('''
      SELECT
        MIN(CASE WHEN artist_id > 0 THEN artist_id ELSE id + 2000000 END) as aid,
        artist,
        MAX(artwork_path) as art,
        COUNT(DISTINCT album) as album_cnt,
        COUNT(*) as song_cnt
      FROM songs
      WHERE is_available = 1
      GROUP BY artist
    ''');
    for (final row in artistRows) {
      await txn.insert(
        'artists',
        {
          'id': (row['aid'] as num).toInt(),
          'name': row['artist'] as String,
          'artwork_path': row['art'],
          'album_count': (row['album_cnt'] as num).toInt(),
          'song_count': (row['song_cnt'] as num).toInt(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    // Rebuild Genres
    final genreRows = await txn.rawQuery('''
      SELECT
        genre,
        COUNT(*) as song_cnt,
        MAX(artwork_path) as art
      FROM songs
      WHERE is_available = 1
      GROUP BY genre
    ''');
    for (final row in genreRows) {
      await txn.insert(
        'genres',
        {
          'name': row['genre'] as String,
          'song_count': (row['song_cnt'] as num).toInt(),
          'artwork_path': row['art'],
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  // ===========================================================================
  // SONGS, ALBUMS, ARTISTS, GENRES, FOLDERS QUERIES
  // ===========================================================================

  Future<List<SongModel>> getAllSongs({
    SongSortOption sort = SongSortOption.dateAdded,
  }) async {
    final db = await _db;
    final orderBy = switch (sort) {
      SongSortOption.titleAz => 's.title COLLATE NOCASE ASC',
      SongSortOption.dateAdded => 's.date_added DESC',
      SongSortOption.mostPlayed => 's.play_count DESC, s.title COLLATE NOCASE ASC',
      SongSortOption.artist => 's.artist COLLATE NOCASE ASC, s.title COLLATE NOCASE ASC',
      SongSortOption.duration => 's.duration_ms DESC',
    };

    final rows = await db.rawQuery('''
      SELECT s.*, CASE WHEN f.song_id IS NOT NULL THEN 1 ELSE 0 END AS is_fav
      FROM songs s
      LEFT JOIN favorites f ON f.song_id = s.id
      WHERE s.is_available = 1
      ORDER BY $orderBy
    ''');
    return rows.map(SongModel.fromDb).toList();
  }

  Future<List<SongModel>> getRecentlyPlayed({int limit = 40}) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT s.*, CASE WHEN f.song_id IS NOT NULL THEN 1 ELSE 0 END AS is_fav
      FROM songs s
      LEFT JOIN favorites f ON f.song_id = s.id
      WHERE s.is_available = 1 AND s.last_played_at > 0
      ORDER BY s.last_played_at DESC
      LIMIT ?
    ''', [limit]);
    return rows.map(SongModel.fromDb).toList();
  }

  Future<List<SongModel>> getRecentlyAdded({int limit = 50}) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT s.*, CASE WHEN f.song_id IS NOT NULL THEN 1 ELSE 0 END AS is_fav
      FROM songs s
      LEFT JOIN favorites f ON f.song_id = s.id
      WHERE s.is_available = 1
      ORDER BY s.date_added DESC
      LIMIT ?
    ''', [limit]);
    return rows.map(SongModel.fromDb).toList();
  }

  Future<List<SongModel>> getMostPlayed({int limit = 40}) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT s.*, CASE WHEN f.song_id IS NOT NULL THEN 1 ELSE 0 END AS is_fav
      FROM songs s
      LEFT JOIN favorites f ON f.song_id = s.id
      WHERE s.is_available = 1 AND s.play_count > 0
      ORDER BY s.play_count DESC, s.last_played_at DESC
      LIMIT ?
    ''', [limit]);
    return rows.map(SongModel.fromDb).toList();
  }

  Future<List<SongModel>> getFavoriteSongs() async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT s.*, 1 AS is_fav
      FROM songs s
      INNER JOIN favorites f ON f.song_id = s.id
      WHERE s.is_available = 1
      ORDER BY f.added_at DESC
    ''');
    return rows.map(SongModel.fromDb).toList();
  }

  Future<bool> toggleFavorite(int songId) async {
    final db = await _db;
    final existing = await db.query(
      'favorites',
      where: 'song_id = ?',
      whereArgs: [songId],
      limit: 1,
    );
    if (existing.isEmpty) {
      await db.insert('favorites', {
        'song_id': songId,
        'added_at': DateTime.now().millisecondsSinceEpoch,
      });
      return true;
    } else {
      await db.delete('favorites', where: 'song_id = ?', whereArgs: [songId]);
      return false;
    }
  }

  Future<List<AlbumModel>> getAllAlbums() async {
    final db = await _db;
    final rows = await db.query('albums', orderBy: 'title COLLATE NOCASE ASC');
    return rows.map(AlbumModel.fromDb).toList();
  }

  Future<List<SongModel>> getSongsByAlbum(String albumTitle) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT s.*, CASE WHEN f.song_id IS NOT NULL THEN 1 ELSE 0 END AS is_fav
      FROM songs s
      LEFT JOIN favorites f ON f.song_id = s.id
      WHERE s.is_available = 1 AND s.album = ?
      ORDER BY s.disc_number ASC, s.track_number ASC, s.title COLLATE NOCASE ASC
    ''', [albumTitle]);
    return rows.map(SongModel.fromDb).toList();
  }

  Future<List<ArtistModel>> getAllArtists() async {
    final db = await _db;
    final rows = await db.query('artists', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(ArtistModel.fromDb).toList();
  }

  Future<List<SongModel>> getSongsByArtist(String artistName) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT s.*, CASE WHEN f.song_id IS NOT NULL THEN 1 ELSE 0 END AS is_fav
      FROM songs s
      LEFT JOIN favorites f ON f.song_id = s.id
      WHERE s.is_available = 1 AND s.artist = ?
      ORDER BY s.play_count DESC, s.title COLLATE NOCASE ASC
    ''', [artistName]);
    return rows.map(SongModel.fromDb).toList();
  }

  Future<List<AlbumModel>> getAlbumsByArtist(String artistName) async {
    final db = await _db;
    final rows = await db.query(
      'albums',
      where: 'artist = ?',
      whereArgs: [artistName],
      orderBy: 'year DESC, title COLLATE NOCASE ASC',
    );
    return rows.map(AlbumModel.fromDb).toList();
  }

  Future<List<GenreModel>> getAllGenres() async {
    final db = await _db;
    final rows = await db.query('genres', orderBy: 'song_count DESC, name ASC');
    return rows.map(GenreModel.fromDb).toList();
  }

  Future<List<SongModel>> getSongsByGenre(String genreName) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT s.*, CASE WHEN f.song_id IS NOT NULL THEN 1 ELSE 0 END AS is_fav
      FROM songs s
      LEFT JOIN favorites f ON f.song_id = s.id
      WHERE s.is_available = 1 AND s.genre = ?
      ORDER BY s.play_count DESC, s.title COLLATE NOCASE ASC
    ''', [genreName]);
    return rows.map(SongModel.fromDb).toList();
  }

  Future<List<FolderModel>> getAllFolders() async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT
        folder_path,
        folder_name,
        COUNT(*) AS song_cnt,
        SUM(file_size) AS total_size
      FROM songs
      WHERE is_available = 1
      GROUP BY folder_path
      ORDER BY song_cnt DESC, folder_name COLLATE NOCASE ASC
    ''');

    final excludedRows = await db.query('excluded_folders');
    final excluded =
        excludedRows.map((e) => e['folder_path'] as String).toSet();

    final folders = rows
        .map(
          (r) => FolderModel(
            folderPath: r['folder_path'] as String? ?? '',
            folderName: r['folder_name'] as String? ?? 'Folder',
            songCount: (r['song_cnt'] as num?)?.toInt() ?? 0,
            totalSizeBytes: (r['total_size'] as num?)?.toInt() ?? 0,
            isExcluded: excluded.contains(r['folder_path']),
          ),
        )
        .toList();

    for (final exPath in excluded) {
      if (!folders.any((f) => f.folderPath == exPath)) {
        final name = exPath.split('/').where((e) => e.isNotEmpty).lastOrNull ??
            'Excluded Folder';
        folders.add(
          FolderModel(
            folderPath: exPath,
            folderName: name,
            songCount: 0,
            totalSizeBytes: 0,
            isExcluded: true,
          ),
        );
      }
    }
    return folders;
  }

  Future<List<SongModel>> getSongsByFolder(String folderPath) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT s.*, CASE WHEN f.song_id IS NOT NULL THEN 1 ELSE 0 END AS is_fav
      FROM songs s
      LEFT JOIN favorites f ON f.song_id = s.id
      WHERE s.is_available = 1 AND s.folder_path = ?
      ORDER BY s.title COLLATE NOCASE ASC
    ''', [folderPath]);
    return rows.map(SongModel.fromDb).toList();
  }

  Future<void> toggleExcludeFolder(String folderPath) async {
    final db = await _db;
    final existing = await db.query(
      'excluded_folders',
      where: 'folder_path = ?',
      whereArgs: [folderPath],
    );
    if (existing.isEmpty) {
      await db.insert('excluded_folders', {
        'folder_path': folderPath,
        'added_at': DateTime.now().millisecondsSinceEpoch,
      });
    } else {
      await db.delete(
        'excluded_folders',
        where: 'folder_path = ?',
        whereArgs: [folderPath],
      );
    }
  }

  // ===========================================================================
  // SEARCH & SEARCH HISTORY
  // ===========================================================================

  Future<List<SongModel>> searchSongs(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    final db = await _db;
    final pattern = '%$q%';
    final rows = await db.rawQuery('''
      SELECT s.*, CASE WHEN f.song_id IS NOT NULL THEN 1 ELSE 0 END AS is_fav
      FROM songs s
      LEFT JOIN favorites f ON f.song_id = s.id
      WHERE s.is_available = 1 AND (
        s.title LIKE ? OR
        s.artist LIKE ? OR
        s.album LIKE ? OR
        s.genre LIKE ? OR
        s.folder_name LIKE ?
      )
      ORDER BY s.play_count DESC, s.title COLLATE NOCASE ASC
    ''', [pattern, pattern, pattern, pattern, pattern]);
    return rows.map(SongModel.fromDb).toList();
  }

  Future<List<String>> getSearchHistory() async {
    final db = await _db;
    final rows = await db.query(
      'search_history',
      orderBy: 'searched_at DESC',
      limit: 12,
    );
    return rows.map((e) => e['query'] as String).toList();
  }

  Future<void> saveSearchQuery(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    final db = await _db;
    await db.insert(
      'search_history',
      {
        'query': q,
        'searched_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteSearchQuery(String query) async {
    final db = await _db;
    await db.delete('search_history', where: 'query = ?', whereArgs: [query]);
  }

  Future<void> clearSearchHistory() async {
    final db = await _db;
    await db.delete('search_history');
  }

  // ===========================================================================
  // LYRICS (LOCAL DATABASE + EMBEDDED ID3 USLT)
  // ===========================================================================

  Future<LyricsModel?> getLyricsForSong(SongModel song) async {
    final db = await _db;
    final rows = await db.query(
      'lyrics',
      where: 'song_id = ?',
      whereArgs: [song.id],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      return LyricsModel.fromDb(rows.first);
    }

    // Attempt reading embedded lyrics from file
    final tech =
        await NativeMediaService.instance.getSongTechnicalInfo(song.filePath);
    if (tech.embeddedLyrics != null && tech.embeddedLyrics!.trim().isNotEmpty) {
      final content = tech.embeddedLyrics!.trim();
      final isSynced = LyricsModel.detectSynced(content);
      final now = DateTime.now().millisecondsSinceEpoch;
      final id = await db.insert(
        'lyrics',
        {
          'song_id': song.id,
          'content': content,
          'is_synced': isSynced ? 1 : 0,
          'source': 'embedded',
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return LyricsModel(
        id: id,
        songId: song.id,
        content: content,
        isSynced: isSynced,
        source: 'embedded',
        updatedAt: now,
      );
    }
    return null;
  }

  Future<LyricsModel> saveManualLyrics(int songId, String content) async {
    final db = await _db;
    final now = DateTime.now().millisecondsSinceEpoch;
    final isSynced = LyricsModel.detectSynced(content);
    final id = await db.insert(
      'lyrics',
      {
        'song_id': songId,
        'content': content.trim(),
        'is_synced': isSynced ? 1 : 0,
        'source': 'manual',
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return LyricsModel(
      id: id,
      songId: songId,
      content: content.trim(),
      isSynced: isSynced,
      source: 'manual',
      updatedAt: now,
    );
  }

  Future<void> deleteLyrics(int songId) async {
    final db = await _db;
    await db.delete('lyrics', where: 'song_id = ?', whereArgs: [songId]);
  }

  // ===========================================================================
  // SONG TECHNICAL INFO, METADATA EDIT & FILE MANAGEMENT
  // ===========================================================================

  Future<SongModel> refreshTechnicalInfo(SongModel song) async {
    final info =
        await NativeMediaService.instance.getSongTechnicalInfo(song.filePath);
    final updated = song.copyWith(
      bitrate: info.bitrate > 0 ? info.bitrate : song.bitrate,
      sampleRate: info.sampleRate > 0 ? info.sampleRate : song.sampleRate,
      genre: (info.genre != null && info.genre!.isNotEmpty)
          ? info.genre
          : song.genre,
      year: info.year > 0 ? info.year : song.year,
    );
    final db = await _db;
    await db.update(
      'songs',
      {
        'bitrate': updated.bitrate,
        'sample_rate': updated.sampleRate,
        'genre': updated.genre,
        'year': updated.year,
      },
      where: 'id = ?',
      whereArgs: [song.id],
    );
    return updated;
  }

  Future<({bool success, String message, SongModel? updatedSong})>
      updateSongMetadata({
    required SongModel song,
    required String title,
    required String artist,
    required String album,
    required String genre,
    required int year,
    required int trackNumber,
    int? discNumber,
    String? artworkPath,
  }) async {
    final nativeRes = await NativeMediaService.instance.updateSongMetadata(
      mediaStoreId: song.mediaStoreId,
      path: song.filePath,
      title: title,
      artist: artist,
      album: album,
      genre: genre,
      year: year,
      track: trackNumber,
      artworkPath: artworkPath,
    );

    if (!nativeRes.success) {
      return (success: false, message: nativeRes.message, updatedSong: null);
    }

    final updated = song.copyWith(
      title: title,
      artist: artist,
      album: album,
      genre: genre,
      year: year,
      trackNumber: trackNumber,
      discNumber: discNumber ?? song.discNumber,
      artworkPath: artworkPath ?? song.artworkPath,
    );

    final db = await _db;
    await db.transaction((txn) async {
      await txn.update(
        'songs',
        {
          'title': updated.title,
          'artist': updated.artist,
          'album': updated.album,
          'genre': updated.genre,
          'year': updated.year,
          'track_number': updated.trackNumber,
          'disc_number': updated.discNumber,
          'artwork_path': updated.artworkPath,
        },
        where: 'id = ?',
        whereArgs: [song.id],
      );
      await _rebuildDerivedTables(txn);
    });

    return (
      success: true,
      message: nativeRes.message,
      updatedSong: updated,
    );
  }

  Future<({bool success, String message, SongModel? updatedSong})>
      renameSongFile({
    required SongModel song,
    required String newName,
  }) async {
    final res = await NativeMediaService.instance.renameAudioFile(
      mediaStoreId: song.mediaStoreId,
      path: song.filePath,
      newName: newName,
    );
    if (!res.success || res.newPath == null) {
      return (success: false, message: res.message, updatedSong: null);
    }
    final updated = song.copyWith(filePath: res.newPath);
    final db = await _db;
    await db.update(
      'songs',
      {'file_path': res.newPath},
      where: 'id = ?',
      whereArgs: [song.id],
    );
    return (success: true, message: res.message, updatedSong: updated);
  }

  Future<bool> deleteSongFromDevice(SongModel song) async {
    final ok = await NativeMediaService.instance.deleteAudioFile(
      mediaStoreId: song.mediaStoreId,
      path: song.filePath,
    );
    if (!ok && File(song.filePath).existsSync()) {
      return false;
    }
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('songs', where: 'id = ?', whereArgs: [song.id]);
      await _rebuildDerivedTables(txn);
    });
    return true;
  }

  Future<void> removeSongFromLibraryOnly(int songId) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.update(
        'songs',
        {'is_available': 0},
        where: 'id = ?',
        whereArgs: [songId],
      );
      await _rebuildDerivedTables(txn);
    });
  }

  Future<List<List<SongModel>>> findDuplicateSongs() async {
    final all = await getAllSongs(sort: SongSortOption.titleAz);
    final grouped = <String, List<SongModel>>{};
    for (final song in all) {
      final key =
          '${song.title.toLowerCase().trim()}|${song.artist.toLowerCase().trim()}|${(song.durationMs / 1000).round()}';
      grouped.putIfAbsent(key, () => []).add(song);
    }
    return grouped.values.where((group) => group.length > 1).toList();
  }
}