import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/database/database_helper.dart';
import '../models/song_model.dart';
import '../models/stats_model.dart';

class StatsRepository {
  StatsRepository._();
  static final StatsRepository instance = StatsRepository._();

  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<void> clearPlaybackHistory() async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('playback_history');
      await txn.rawUpdate('UPDATE songs SET last_played_at = 0');
    });
  }

  Future<ListeningStatsSummary> getListeningStatsSummary() async {
    final db = await _db;

    final totals = await db.rawQuery('''
      SELECT
        COALESCE(SUM(total_duration_ms), 0) AS total_ms,
        COALESCE(SUM(songs_played_count), 0) AS total_plays
      FROM listening_statistics
    ''');
    final totalMs = (totals.first['total_ms'] as num?)?.toInt() ?? 0;
    final totalPlays = (totals.first['total_plays'] as num?)?.toInt() ?? 0;

    final favRow =
        await db.rawQuery('SELECT COUNT(*) AS cnt FROM favorites');
    final totalFavs = (favRow.first['cnt'] as num?)?.toInt() ?? 0;

    // Top Song
    SongModel? topSong;
    final topSongRows = await db.rawQuery('''
      SELECT s.*, CASE WHEN f.song_id IS NOT NULL THEN 1 ELSE 0 END AS is_fav
      FROM songs s
      LEFT JOIN favorites f ON f.song_id = s.id
      WHERE s.is_available = 1 AND s.play_count > 0
      ORDER BY s.play_count DESC
      LIMIT 1
    ''');
    if (topSongRows.isNotEmpty) {
      topSong = SongModel.fromDb(topSongRows.first);
    }

    // Top Artist
    ArtistListeningStat? topArtist;
    final topArtistRows = await db.rawQuery('''
      SELECT
        s.artist,
        MAX(s.artwork_path) AS art,
        COALESCE(SUM(ph.duration_listened_ms), 0) AS total_ms,
        SUM(s.play_count) AS plays
      FROM songs s
      LEFT JOIN playback_history ph ON ph.song_id = s.id
      WHERE s.is_available = 1 AND s.play_count > 0
      GROUP BY s.artist
      ORDER BY plays DESC, total_ms DESC
      LIMIT 1
    ''');
    if (topArtistRows.isNotEmpty) {
      final row = topArtistRows.first;
      topArtist = ArtistListeningStat(
        artist: row['artist'] as String? ?? 'Unknown Artist',
        artworkPath: row['art'] as String?,
        totalDurationMs: (row['total_ms'] as num?)?.toInt() ?? 0,
        playCount: (row['plays'] as num?)?.toInt() ?? 0,
      );
    }

    // Last 7 days & Previous 7 days
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final last7Days = <DailyListeningStat>[];
    var thisWeekMs = 0;
    var prevWeekMs = 0;

    final statRows = await db.query('listening_statistics');
    final statByDate = <String, Map<String, dynamic>>{
      for (final r in statRows) r['stat_date'] as String: r,
    };

    for (var i = 6; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      final dateStr = DateFormat('yyyy-MM-dd').format(d);
      final dayLabel = DateFormat('E').format(d);
      final row = statByDate[dateStr];
      final dur = (row?['total_duration_ms'] as num?)?.toInt() ?? 0;
      thisWeekMs += dur;
      last7Days.add(
        DailyListeningStat(
          statDate: dateStr,
          dayLabel: dayLabel,
          totalDurationMs: dur,
          songsPlayedCount: (row?['songs_played_count'] as num?)?.toInt() ?? 0,
          topGenre: row?['top_genre'] as String? ?? 'Unknown',
        ),
      );
    }

    for (var i = 13; i >= 7; i--) {
      final d = today.subtract(Duration(days: i));
      final dateStr = DateFormat('yyyy-MM-dd').format(d);
      final row = statByDate[dateStr];
      prevWeekMs += (row?['total_duration_ms'] as num?)?.toInt() ?? 0;
    }

    // Genre breakdown
    final genreRows = await db.rawQuery('''
      SELECT genre, SUM(play_count) AS plays
      FROM songs
      WHERE is_available = 1 AND play_count > 0
      GROUP BY genre
      ORDER BY plays DESC
    ''');
    final totalGenrePlays = genreRows.fold<int>(
      0,
      (sum, r) => sum + ((r['plays'] as num?)?.toInt() ?? 0),
    );
    final genreBreakdown = <GenreListeningStat>[];
    if (totalGenrePlays > 0) {
      for (var i = 0; i < genreRows.length; i++) {
        final plays = (genreRows[i]['plays'] as num?)?.toInt() ?? 0;
        if (i < 3) {
          genreBreakdown.add(
            GenreListeningStat(
              genre: genreRows[i]['genre'] as String? ?? 'Unknown',
              playCount: plays,
              percentage: (plays / totalGenrePlays) * 100,
            ),
          );
        } else {
          final existingOtherIdx =
              genreBreakdown.indexWhere((g) => g.genre == 'Other');
          if (existingOtherIdx == -1) {
            genreBreakdown.add(
              GenreListeningStat(
                genre: 'Other',
                playCount: plays,
                percentage: (plays / totalGenrePlays) * 100,
              ),
            );
          } else {
            final prev = genreBreakdown[existingOtherIdx];
            final combined = prev.playCount + plays;
            genreBreakdown[existingOtherIdx] = GenreListeningStat(
              genre: 'Other',
              playCount: combined,
              percentage: (combined / totalGenrePlays) * 100,
            );
          }
        }
      }
    }

    return ListeningStatsSummary(
      totalListeningMs: totalMs,
      thisWeekListeningMs: thisWeekMs,
      previousWeekListeningMs: prevWeekMs,
      totalSongsPlayed: totalPlays,
      totalFavorites: totalFavs,
      topSong: topSong,
      topArtist: topArtist,
      last7Days: last7Days,
      genreBreakdown: genreBreakdown,
    );
  }
}