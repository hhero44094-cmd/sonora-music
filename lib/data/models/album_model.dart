class AlbumModel {
  final int id;
  final String title;
  final String artist;
  final int artistId;
  final String? artworkPath;
  final int year;
  final int songCount;
  final int totalDurationMs;

  const AlbumModel({
    required this.id,
    required this.title,
    required this.artist,
    this.artistId = 0,
    this.artworkPath,
    this.year = 0,
    this.songCount = 0,
    this.totalDurationMs = 0,
  });

  String get formattedTotalDuration {
    final totalMinutes = (totalDurationMs / 60000).round();
    if (totalMinutes < 60) return '$totalMinutes min';
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    return '${hours}h ${mins}m';
  }

  factory AlbumModel.fromDb(Map<String, dynamic> map) {
    return AlbumModel(
      id: (map['id'] as num).toInt(),
      title: map['title'] as String? ?? 'Unknown Album',
      artist: map['artist'] as String? ?? 'Unknown Artist',
      artistId: (map['artist_id'] as num?)?.toInt() ?? 0,
      artworkPath: map['artwork_path'] as String?,
      year: (map['year'] as num?)?.toInt() ?? 0,
      songCount: (map['song_count'] as num?)?.toInt() ?? 0,
      totalDurationMs: (map['total_duration_ms'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'artist_id': artistId,
      'artwork_path': artworkPath,
      'year': year,
      'song_count': songCount,
      'total_duration_ms': totalDurationMs,
    };
  }
}