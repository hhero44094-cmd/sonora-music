class ArtistModel {
  final int id;
  final String name;
  final String? artworkPath;
  final int albumCount;
  final int songCount;

  const ArtistModel({
    required this.id,
    required this.name,
    this.artworkPath,
    this.albumCount = 0,
    this.songCount = 0,
  });

  factory ArtistModel.fromDb(Map<String, dynamic> map) {
    return ArtistModel(
      id: (map['id'] as num).toInt(),
      name: map['name'] as String? ?? 'Unknown Artist',
      artworkPath: map['artwork_path'] as String?,
      albumCount: (map['album_count'] as num?)?.toInt() ?? 0,
      songCount: (map['song_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'id': id,
      'name': name,
      'artwork_path': artworkPath,
      'album_count': albumCount,
      'song_count': songCount,
    };
  }
}