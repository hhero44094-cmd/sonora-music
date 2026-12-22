import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/database/database_helper.dart';
import '../models/equalizer_model.dart';
import '../models/settings_model.dart';

class SettingsBackupRepository {
  SettingsBackupRepository._();
  static final SettingsBackupRepository instance = SettingsBackupRepository._();

  Future<Database> get _db => DatabaseHelper.instance.database;

  // ===========================================================================
  // APP SETTINGS
  // ===========================================================================

  Future<AppSettingsModel> loadSettings() async {
    final db = await _db;
    final rows = await db.query('app_settings');
    final map = <String, String>{
      for (final r in rows) r['key'] as String: r['value'] as String,
    };
    return AppSettingsModel.fromKeyValueMap(map);
  }

  Future<void> saveSettings(AppSettingsModel settings) async {
    final db = await _db;
    final now = DateTime.now().millisecondsSinceEpoch;
    final map = settings.toKeyValueMap();
    await db.transaction((txn) async {
      for (final entry in map.entries) {
        await txn.insert(
          'app_settings',
          {
            'key': entry.key,
            'value': entry.value,
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  // ===========================================================================
  // EQUALIZER PRESETS & SETTINGS
  // ===========================================================================

  Future<List<EqualizerSettingsModel>> getAllEqualizerPresets() async {
    final db = await _db;
    final rows = await db.query('equalizer_settings', orderBy: 'id ASC');
    return rows.map(EqualizerSettingsModel.fromDb).toList();
  }

  Future<EqualizerSettingsModel> getActiveEqualizer() async {
    final all = await getAllEqualizerPresets();
    return all.firstWhere(
      (e) => e.isActive,
      orElse: () => all.first,
    );
  }

  Future<void> saveAndActivateEqualizer(EqualizerSettingsModel model) async {
    final db = await _db;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      await txn.update('equalizer_settings', {'is_active': 0});
      final updated = model.copyWith(isActive: true, updatedAt: now);
      await txn.insert(
        'equalizer_settings',
        updated.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<EqualizerSettingsModel> saveCustomEqualizerPreset({
    required String presetName,
    required EqualizerSettingsModel base,
  }) async {
    final db = await _db;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      await txn.update('equalizer_settings', {'is_active': 0});
      await txn.insert(
        'equalizer_settings',
        base
            .copyWith(
              presetName: presetName.trim(),
              isCustom: true,
              isActive: true,
              updatedAt: now,
            )
            .toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    return getActiveEqualizer();
  }

  // ===========================================================================
  // BACKUP & RESTORE (Playlists, Favorites, Lyrics, Settings, EQ - No Audio Dupes)
  // ===========================================================================

  Future<Directory> _getBackupDir() async {
    final docDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docDir.path, 'sonora_backups'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<BackupHistoryItem> createFullBackup() async {
    final db = await _db;
    final now = DateTime.now();

    final settingsRows = await db.query('app_settings');
    final eqRows = await db.query('equalizer_settings');
    final excludedRows = await db.query('excluded_folders');

    // Export favorites mapped by file_path
    final favRows = await db.rawQuery('''
      SELECT s.file_path, f.added_at
      FROM favorites f
      INNER JOIN songs s ON s.id = f.song_id
    ''');

    // Export lyrics mapped by file_path
    final lyricsRows = await db.rawQuery('''
      SELECT s.file_path, l.content, l.is_synced, l.source, l.updated_at
      FROM lyrics l
      INNER JOIN songs s ON s.id = l.song_id
    ''');

    // Export playlists + songs by file_path
    final playlists = await db.query('playlists');
    final exportedPlaylists = <Map<String, dynamic>>[];
    for (final pl in playlists) {
      final plSongs = await db.rawQuery('''
        SELECT s.file_path, ps.position, ps.added_at
        FROM playlist_songs ps
        INNER JOIN songs s ON s.id = ps.song_id
        WHERE ps.playlist_id = ?
        ORDER BY ps.position ASC
      ''', [pl['id']]);
      exportedPlaylists.add({
        'name': pl['name'],
        'description': pl['description'],
        'is_public_share': pl['is_public_share'],
        'created_at': pl['created_at'],
        'songs': plSongs,
      });
    }

    final payload = {
      'app': 'SONORA MUSIC',
      'backup_version': 1,
      'created_at': now.millisecondsSinceEpoch,
      'app_settings': settingsRows,
      'equalizer_settings': eqRows,
      'excluded_folders': excludedRows,
      'favorites': favRows,
      'lyrics': lyricsRows,
      'playlists': exportedPlaylists,
    };

    final dir = await _getBackupDir();
    final fileName =
        'sonora_backup_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}.json';
    final file = File(p.join(dir.path, fileName));
    final jsonStr = const JsonEncoder.withIndent('  ').convert(payload);
    await file.writeAsString(jsonStr);
    final size = await file.length();

    final id = await db.insert('backup_history', {
      'file_name': fileName,
      'file_path': file.path,
      'file_size': size,
      'created_at': now.millisecondsSinceEpoch,
    });

    return BackupHistoryItem(
      id: id,
      fileName: fileName,
      filePath: file.path,
      fileSize: size,
      createdAt: now.millisecondsSinceEpoch,
    );
  }

  Future<File> exportSpecificJson(String type) async {
    final db = await _db;
    final now = DateTime.now();
    late final Map<String, dynamic> data;

    if (type == 'playlists') {
      final playlists = await db.query('playlists');
      final list = <Map<String, dynamic>>[];
      for (final pl in playlists) {
        final plSongs = await db.rawQuery('''
          SELECT s.title, s.artist, s.album, s.file_path, ps.position
          FROM playlist_songs ps
          INNER JOIN songs s ON s.id = ps.song_id
          WHERE ps.playlist_id = ?
          ORDER BY ps.position ASC
        ''', [pl['id']]);
        list.add({...pl, 'songs': plSongs});
      }
      data = {'type': 'playlists', 'playlists': list};
    } else if (type == 'favorites') {
      final favs = await db.rawQuery('''
        SELECT s.title, s.artist, s.album, s.file_path, f.added_at
        FROM favorites f
        INNER JOIN songs s ON s.id = f.song_id
      ''');
      data = {'type': 'favorites', 'favorites': favs};
    } else {
      final songs = await db.query('songs', where: 'is_available = 1');
      final stats = await db.query('listening_statistics');
      data = {
        'type': 'library_metadata',
        'songs_count': songs.length,
        'songs': songs,
        'listening_statistics': stats,
      };
    }

    final dir = await _getBackupDir();
    final file = File(
      p.join(dir.path, 'sonora_${type}_${now.millisecondsSinceEpoch}.json'),
    );
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    return file;
  }

  Future<({bool success, String message})> restoreBackupFromFile(
    String filePath,
  ) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        return (success: false, message: 'Backup file not found');
      }
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      if (decoded['app'] != 'SONORA MUSIC') {
        return (success: false, message: 'Invalid SONORA backup file');
      }

      final db = await _db;
      final now = DateTime.now().millisecondsSinceEpoch;

      // Map existing songs by file_path
      final songRows = await db.query('songs', columns: ['id', 'file_path']);
      final pathToSongId = <String, int>{
        for (final r in songRows)
          r['file_path'] as String: (r['id'] as num).toInt(),
      };

      await db.transaction((txn) async {
        // Restore settings
        final settingsList = decoded['app_settings'] as List<dynamic>? ?? [];
        for (final item in settingsList) {
          final m = Map<String, dynamic>.from(item as Map);
          await txn.insert(
            'app_settings',
            {
              'key': m['key'],
              'value': m['value'],
              'updated_at': now,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }

        // Restore equalizer presets
        final eqList = decoded['equalizer_settings'] as List<dynamic>? ?? [];
        for (final item in eqList) {
          final m = Map<String, dynamic>.from(item as Map);
          m.remove('id');
          await txn.insert(
            'equalizer_settings',
            m,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }

        // Restore favorites
        final favList = decoded['favorites'] as List<dynamic>? ?? [];
        for (final item in favList) {
          final m = Map<String, dynamic>.from(item as Map);
          final songId = pathToSongId[m['file_path']];
          if (songId != null) {
            await txn.insert(
              'favorites',
              {
                'song_id': songId,
                'added_at': m['added_at'] ?? now,
              },
              conflictAlgorithm: ConflictAlgorithm.ignore,
            );
          }
        }

        // Restore lyrics
        final lyricsList = decoded['lyrics'] as List<dynamic>? ?? [];
        for (final item in lyricsList) {
          final m = Map<String, dynamic>.from(item as Map);
          final songId = pathToSongId[m['file_path']];
          if (songId != null) {
            await txn.insert(
              'lyrics',
              {
                'song_id': songId,
                'content': m['content'],
                'is_synced': m['is_synced'] ?? 0,
                'source': m['source'] ?? 'manual',
                'updated_at': m['updated_at'] ?? now,
              },
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }

        // Restore playlists
        final playlists = decoded['playlists'] as List<dynamic>? ?? [];
        for (final item in playlists) {
          final pl = Map<String, dynamic>.from(item as Map);
          final plId = await txn.insert('playlists', {
            'name': pl['name'] ?? 'Restored Playlist',
            'description': pl['description'] ?? '',
            'is_public_share': pl['is_public_share'] ?? 0,
            'created_at': pl['created_at'] ?? now,
            'updated_at': now,
          });
          final songs = pl['songs'] as List<dynamic>? ?? [];
          for (var i = 0; i < songs.length; i++) {
            final sm = Map<String, dynamic>.from(songs[i] as Map);
            final songId = pathToSongId[sm['file_path']];
            if (songId != null) {
              await txn.insert('playlist_songs', {
                'playlist_id': plId,
                'song_id': songId,
                'position': sm['position'] ?? i,
                'added_at': sm['added_at'] ?? now,
              });
            }
          }
        }
      });

      return (
        success: true,
        message: 'Backup restored successfully',
      );
    } catch (e) {
      return (success: false, message: 'Failed to restore backup: $e');
    }
  }

  Future<List<BackupHistoryItem>> getBackupHistory() async {
    final db = await _db;
    final rows = await db.query(
      'backup_history',
      orderBy: 'created_at DESC',
    );
    return rows.map(BackupHistoryItem.fromDb).toList();
  }

  Future<void> clearArtworkCache() async {
    final tempDir = await getTemporaryDirectory();
    final artDir = Directory(p.join(tempDir.path, 'art_cache'));
    if (await artDir.exists()) {
      await artDir.delete(recursive: true);
      await artDir.create(recursive: true);
    }
  }
}