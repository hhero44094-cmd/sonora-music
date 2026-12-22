class PlaylistModel {
  final int id;
  final String name;
  final String description;
  final String? coverPath;
  final bool isPublicShare;
  final int createdAt;
  final int updatedAt;
  final int songCount;
  final int totalDurationMs;
  final List<String> previewArtworks;

  const PlaylistModel({
    required this.id,
    required this.name,
    this.description = '',
    this.coverPath,
    this.isPublicShare = false,
    required this.createdAt,
    required this.updatedAt,
    this.songCount = 0,
    this.totalDurationMs = 0,
    this.previewArtworks = const [],
  });

  String get formattedDuration {
    final totalMinutes = (totalDurationMs / 60000).round();
    if (totalMinutes < 60) return '${totalMinutes}m';
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    return '${hours}h ${mins}m';
  }

  factory PlaylistModel.fromDb(
    Map<String, dynamic> map, {
    int songCount = 0,
    int totalDurationMs = 0,
    List<String> previewArtworks = const [],
  }) {
    return PlaylistModel(
      id: (map['id'] as num).toInt(),
      name: map['name'] as String? ?? 'Untitled Playlist',
      description: map['description'] as String? ?? '',
      coverPath: map['cover_path'] as String?,
      isPublicShare: ((map['is_public_share'] as num?)?.toInt() ?? 0) == 1,
      createdAt: (map['created_at'] as num?)?.toInt() ?? 0,
      updatedAt: (map['updated_at'] as num?)?.toInt() ?? 0,
      songCount: songCount,
      totalDurationMs: totalDurationMs,
      previewArtworks: previewArtworks,
    );
  }

  PlaylistModel copyWith({
    int? id,
    String? name,
    String? description,
    String? coverPath,
    bool? isPublicShare,
    int? createdAt,
    int? updatedAt,
    int? songCount,
    int? totalDurationMs,
    List<String>? previewArtworks,
  }) {
    return PlaylistModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      coverPath: coverPath ?? this.coverPath,
      isPublicShare: isPublicShare ?? this.isPublicShare,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      songCount: songCount ?? this.songCount,
      totalDurationMs: totalDurationMs ?? this.totalDurationMs,
      previewArtworks: previewArtworks ?? this.previewArtworks,
    );
  }
}