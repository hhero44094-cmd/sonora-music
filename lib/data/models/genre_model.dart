class GenreModel {
  final int id;
  final String name;
  final int songCount;
  final String? artworkPath;

  const GenreModel({
    required this.id,
    required this.name,
    required this.songCount,
    this.artworkPath,
  });

  factory GenreModel.fromDb(Map<String, dynamic> map) {
    return GenreModel(
      id: (map['id'] as num).toInt(),
      name: map['name'] as String? ?? 'Unknown',
      songCount: (map['song_count'] as num?)?.toInt() ?? 0,
      artworkPath: map['artwork_path'] as String?,
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'name': name,
      'song_count': songCount,
      'artwork_path': artworkPath,
    };
  }
}