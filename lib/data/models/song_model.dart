class SongModel {
  final int id;
  final int mediaStoreId;
  final String contentUri;
  final String filePath;
  final String title;
  final String artist;
  final int artistId;
  final String album;
  final int albumId;
  final String genre;
  final int durationMs;
  final int fileSize;
  final String mimeType;
  final String format;
  final int bitrate;
  final int sampleRate;
  final int year;
  final int trackNumber;
  final int discNumber;
  final String? artworkPath;
  final int dateAdded;
  final String folderPath;
  final String folderName;
  final int playCount;
  final int lastPlayedAt;
  final bool isAvailable;
  final bool isFavorite;

  const SongModel({
    required this.id,
    required this.mediaStoreId,
    required this.contentUri,
    required this.filePath,
    required this.title,
    required this.artist,
    required this.artistId,
    required this.album,
    required this.albumId,
    required this.genre,
    required this.durationMs,
    required this.fileSize,
    required this.mimeType,
    required this.format,
    this.bitrate = 0,
    this.sampleRate = 44100,
    this.year = 0,
    this.trackNumber = 0,
    this.discNumber = 1,
    this.artworkPath,
    required this.dateAdded,
    required this.folderPath,
    required this.folderName,
    this.playCount = 0,
    this.lastPlayedAt = 0,
    this.isAvailable = true,
    this.isFavorite = false,
  });

  Duration get duration => Duration(milliseconds: durationMs);

  String get formattedDuration {
    final totalSeconds = (durationMs / 1000).floor();
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String get formattedSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  factory SongModel.fromDb(Map<String, dynamic> map, {bool isFavorite = false}) {
    return SongModel(
      id: (map['id'] as num).toInt(),
      mediaStoreId: (map['media_store_id'] as num).toInt(),
      contentUri: map['content_uri'] as String? ?? '',
      filePath: map['file_path'] as String? ?? '',
      title: map['title'] as String? ?? 'Unknown Title',
      artist: map['artist'] as String? ?? 'Unknown Artist',
      artistId: (map['artist_id'] as num?)?.toInt() ?? 0,
      album: map['album'] as String? ?? 'Unknown Album',
      albumId: (map['album_id'] as num?)?.toInt() ?? 0,
      genre: map['genre'] as String? ?? 'Unknown',
      durationMs: (map['duration_ms'] as num?)?.toInt() ?? 0,
      fileSize: (map['file_size'] as num?)?.toInt() ?? 0,
      mimeType: map['mime_type'] as String? ?? 'audio/mpeg',
      format: map['format'] as String? ?? 'MP3',
      bitrate: (map['bitrate'] as num?)?.toInt() ?? 0,
      sampleRate: (map['sample_rate'] as num?)?.toInt() ?? 44100,
      year: (map['year'] as num?)?.toInt() ?? 0,
      trackNumber: (map['track_number'] as num?)?.toInt() ?? 0,
      discNumber: (map['disc_number'] as num?)?.toInt() ?? 1,
      artworkPath: map['artwork_path'] as String?,
      dateAdded: (map['date_added'] as num?)?.toInt() ?? 0,
      folderPath: map['folder_path'] as String? ?? '',
      folderName: map['folder_name'] as String? ?? '',
      playCount: (map['play_count'] as num?)?.toInt() ?? 0,
      lastPlayedAt: (map['last_played_at'] as num?)?.toInt() ?? 0,
      isAvailable: ((map['is_available'] as num?)?.toInt() ?? 1) == 1,
      isFavorite: isFavorite || ((map['is_fav'] as num?)?.toInt() ?? 0) == 1,
    );
  }

  factory SongModel.fromPlatform(Map<String, dynamic> map) {
    return SongModel(
      id: 0,
      mediaStoreId: (map['mediaStoreId'] as num).toInt(),
      contentUri: map['contentUri'] as String? ?? '',
      filePath: map['filePath'] as String? ?? '',
      title: map['title'] as String? ?? 'Unknown Title',
      artist: map['artist'] as String? ?? 'Unknown Artist',
      artistId: (map['artistId'] as num?)?.toInt() ?? 0,
      album: map['album'] as String? ?? 'Unknown Album',
      albumId: (map['albumId'] as num?)?.toInt() ?? 0,
      genre: map['genre'] as String? ?? 'Unknown',
      durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
      fileSize: (map['fileSize'] as num?)?.toInt() ?? 0,
      mimeType: map['mimeType'] as String? ?? 'audio/mpeg',
      format: map['format'] as String? ?? 'MP3',
      year: (map['year'] as num?)?.toInt() ?? 0,
      trackNumber: (map['trackNumber'] as num?)?.toInt() ?? 0,
      discNumber: (map['discNumber'] as num?)?.toInt() ?? 1,
      artworkPath: map['artworkPath'] as String?,
      dateAdded: (map['dateAdded'] as num?)?.toInt() ?? 0,
      folderPath: map['folderPath'] as String? ?? '',
      folderName: map['folderName'] as String? ?? '',
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'media_store_id': mediaStoreId,
      'content_uri': contentUri,
      'file_path': filePath,
      'title': title,
      'artist': artist,
      'artist_id': artistId,
      'album': album,
      'album_id': albumId,
      'genre': genre,
      'duration_ms': durationMs,
      'file_size': fileSize,
      'mime_type': mimeType,
      'format': format,
      'bitrate': bitrate,
      'sample_rate': sampleRate,
      'year': year,
      'track_number': trackNumber,
      'disc_number': discNumber,
      'artwork_path': artworkPath,
      'date_added': dateAdded,
      'folder_path': folderPath,
      'folder_name': folderName,
      'play_count': playCount,
      'last_played_at': lastPlayedAt,
      'is_available': isAvailable ? 1 : 0,
    };
  }

  SongModel copyWith({
    int? id,
    int? mediaStoreId,
    String? contentUri,
    String? filePath,
    String? title,
    String? artist,
    int? artistId,
    String? album,
    int? albumId,
    String? genre,
    int? durationMs,
    int? fileSize,
    String? mimeType,
    String? format,
    int? bitrate,
    int? sampleRate,
    int? year,
    int? trackNumber,
    int? discNumber,
    String? artworkPath,
    int? dateAdded,
    String? folderPath,
    String? folderName,
    int? playCount,
    int? lastPlayedAt,
    bool? isAvailable,
    bool? isFavorite,
  }) {
    return SongModel(
      id: id ?? this.id,
      mediaStoreId: mediaStoreId ?? this.mediaStoreId,
      contentUri: contentUri ?? this.contentUri,
      filePath: filePath ?? this.filePath,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      artistId: artistId ?? this.artistId,
      album: album ?? this.album,
      albumId: albumId ?? this.albumId,
      genre: genre ?? this.genre,
      durationMs: durationMs ?? this.durationMs,
      fileSize: fileSize ?? this.fileSize,
      mimeType: mimeType ?? this.mimeType,
      format: format ?? this.format,
      bitrate: bitrate ?? this.bitrate,
      sampleRate: sampleRate ?? this.sampleRate,
      year: year ?? this.year,
      trackNumber: trackNumber ?? this.trackNumber,
      discNumber: discNumber ?? this.discNumber,
      artworkPath: artworkPath ?? this.artworkPath,
      dateAdded: dateAdded ?? this.dateAdded,
      folderPath: folderPath ?? this.folderPath,
      folderName: folderName ?? this.folderName,
      playCount: playCount ?? this.playCount,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      isAvailable: isAvailable ?? this.isAvailable,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}