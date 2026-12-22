import 'song_model.dart';

class DailyListeningStat {
  final String statDate; // YYYY-MM-DD
  final String dayLabel; // Mon, Tue...
  final int totalDurationMs;
  final int songsPlayedCount;
  final String topGenre;

  const DailyListeningStat({
    required this.statDate,
    required this.dayLabel,
    required this.totalDurationMs,
    required this.songsPlayedCount,
    required this.topGenre,
  });
}

class GenreListeningStat {
  final String genre;
  final int playCount;
  final double percentage;

  const GenreListeningStat({
    required this.genre,
    required this.playCount,
    required this.percentage,
  });
}

class ArtistListeningStat {
  final String artist;
  final String? artworkPath;
  final int totalDurationMs;
  final int playCount;

  const ArtistListeningStat({
    required this.artist,
    this.artworkPath,
    required this.totalDurationMs,
    required this.playCount,
  });
}

class ListeningStatsSummary {
  final int totalListeningMs;
  final int thisWeekListeningMs;
  final int previousWeekListeningMs;
  final int totalSongsPlayed;
  final int totalFavorites;
  final SongModel? topSong;
  final ArtistListeningStat? topArtist;
  final List<DailyListeningStat> last7Days;
  final List<GenreListeningStat> genreBreakdown;

  const ListeningStatsSummary({
    this.totalListeningMs = 0,
    this.thisWeekListeningMs = 0,
    this.previousWeekListeningMs = 0,
    this.totalSongsPlayed = 0,
    this.totalFavorites = 0,
    this.topSong,
    this.topArtist,
    this.last7Days = const [],
    this.genreBreakdown = const [],
  });

  double get weeklyChangePercent {
    if (previousWeekListeningMs <= 0) {
      return thisWeekListeningMs > 0 ? 100.0 : 0.0;
    }
    return ((thisWeekListeningMs - previousWeekListeningMs) /
            previousWeekListeningMs) *
        100.0;
  }

  String get formattedTotalTime {
    final totalMinutes = (totalListeningMs / 60000).floor();
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    if (hours == 0) return '${mins}m';
    return '${hours}h ${mins}m';
  }
}