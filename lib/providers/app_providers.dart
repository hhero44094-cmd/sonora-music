import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme/app_theme.dart';
import '../data/models/settings_model.dart';
import '../data/repositories/settings_backup_repository.dart';
import '../services/sonora_audio_handler.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

final audioHandlerProvider = Provider<SonoraAudioHandler>((ref) {
  throw UnimplementedError('audioHandlerProvider must be overridden');
});

final navTabIndexProvider = StateProvider<int>((ref) => 0);

class AppSettingsNotifier extends StateNotifier<AppSettingsModel> {
  AppSettingsNotifier() : super(const AppSettingsModel()) {
    load();
  }

  Future<void> load() async {
    state = await SettingsBackupRepository.instance.loadSettings();
  }

  Future<void> updateSettings(AppSettingsModel updated) async {
    state = updated;
    await SettingsBackupRepository.instance.saveSettings(updated);
  }

  Future<void> setTheme({
    SonoraThemePreset? preset,
    SonoraAccentOption? accent,
    bool? darkMode,
    bool? albumArtBlur,
  }) async {
    final updated = state.copyWith(
      themePreset: preset,
      accentOption: accent,
      darkMode: darkMode,
      albumArtBlur: albumArtBlur,
    );
    await updateSettings(updated);
  }
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettingsModel>((ref) {
  return AppSettingsNotifier();
});

final themeConfigProvider = Provider<SonoraThemeConfig>((ref) {
  final settings = ref.watch(appSettingsProvider);
  return settings.toThemeConfig();
});

class PermissionController {
  PermissionController._();

  static Future<bool> hasAudioPermission() async {
    final info = await DeviceInfoPlugin().androidInfo;
    if (info.version.sdkInt >= 33) {
      return Permission.audio.isGranted;
    }
    return Permission.storage.isGranted;
  }

  static Future<bool> requestAudioAndNotificationPermissions() async {
    final info = await DeviceInfoPlugin().androidInfo;
    bool granted;
    if (info.version.sdkInt >= 33) {
      final audioStatus = await Permission.audio.request();
      await Permission.notification.request();
      granted = audioStatus.isGranted;
    } else {
      final storageStatus = await Permission.storage.request();
      granted = storageStatus.isGranted;
    }
    return granted;
  }

  /// Re-ask for the notification permission if it is not granted yet.
  /// Called after the home screen opens (non-blocking) so playback
  /// notification / lock-screen controls can actually show on Android 13+.
  /// Returns the resulting status, or null on Android <= 12 where no
  /// runtime notification permission exists.
  static Future<PermissionStatus?> ensureNotificationPermission() async {
    final info = await DeviceInfoPlugin().androidInfo;
    if (info.version.sdkInt < 33) return null;
    final status = await Permission.notification.status;
    if (status.isGranted) return status;
    if (status.isPermanentlyDenied) return status;
    return Permission.notification.request();
  }
}

final backupHistoryProvider =
    FutureProvider<List<BackupHistoryItem>>((ref) async {
  return SettingsBackupRepository.instance.getBackupHistory();
});
