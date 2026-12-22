import 'package:flutter/services.dart';
import '../core/constants/app_constants.dart';
import '../data/models/song_model.dart';

class SongTechnicalInfo {
  final int bitrate;
  final int sampleRate;
  final String? genre;
  final int year;
  final String? embeddedLyrics;

  const SongTechnicalInfo({
    required this.bitrate,
    required this.sampleRate,
    this.genre,
    this.year = 0,
    this.embeddedLyrics,
  });
}

class DeviceStorageStats {
  final int totalBytes;
  final int freeBytes;

  const DeviceStorageStats({
    required this.totalBytes,
    required this.freeBytes,
  });

  String get formattedFree {
    final gb = freeBytes / (1024 * 1024 * 1024);
    return '${gb.toStringAsFixed(1)} GB free';
  }
}

class NativeMediaService {
  NativeMediaService._();
  static final NativeMediaService instance = NativeMediaService._();

  static const MethodChannel _channel =
      MethodChannel(AppConstants.mediaChannel);

  Future<List<SongModel>> scanAudioFiles() async {
    final rawList =
        await _channel.invokeMethod<List<dynamic>>('scanAudioFiles');
    if (rawList == null) return [];
    return rawList
        .map((e) => SongModel.fromPlatform(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<SongTechnicalInfo> getSongTechnicalInfo(String path) async {
    final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'getSongTechnicalInfo',
      {'path': path},
    );
    if (raw == null) {
      return const SongTechnicalInfo(bitrate: 0, sampleRate: 44100);
    }
    return SongTechnicalInfo(
      bitrate: (raw['bitrate'] as num?)?.toInt() ?? 0,
      sampleRate: (raw['sampleRate'] as num?)?.toInt() ?? 44100,
      genre: raw['genre'] as String?,
      year: (raw['year'] as num?)?.toInt() ?? 0,
      embeddedLyrics: raw['embeddedLyrics'] as String?,
    );
  }

  Future<({bool success, bool fileTagged, String message})> updateSongMetadata({
    required int mediaStoreId,
    required String path,
    required String title,
    required String artist,
    required String album,
    required String genre,
    required int year,
    required int track,
    String? artworkPath,
  }) async {
    final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'updateSongMetadata',
      {
        'mediaStoreId': mediaStoreId,
        'path': path,
        'title': title,
        'artist': artist,
        'album': album,
        'genre': genre,
        'year': year,
        'track': track,
        'artworkPath': artworkPath,
      },
    );
    return (
      success: raw?['success'] == true,
      fileTagged: raw?['fileTagged'] == true,
      message: (raw?['message'] as String?) ?? 'Update completed',
    );
  }

  Future<bool> deleteAudioFile({
    required int mediaStoreId,
    required String path,
  }) async {
    final result = await _channel.invokeMethod<bool>(
      'deleteAudioFile',
      {'mediaStoreId': mediaStoreId, 'path': path},
    );
    return result == true;
  }

  Future<({bool success, String? newPath, String message})> renameAudioFile({
    required int mediaStoreId,
    required String path,
    required String newName,
  }) async {
    final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'renameAudioFile',
      {
        'mediaStoreId': mediaStoreId,
        'path': path,
        'newName': newName,
      },
    );
    return (
      success: raw?['success'] == true,
      newPath: raw?['newPath'] as String?,
      message: (raw?['message'] as String?) ?? 'Rename finished',
    );
  }

  Future<DeviceStorageStats> getStorageStats() async {
    final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'getStorageStats',
    );
    return DeviceStorageStats(
      totalBytes: (raw?['totalBytes'] as num?)?.toInt() ?? 0,
      freeBytes: (raw?['freeBytes'] as num?)?.toInt() ?? 0,
    );
  }
}