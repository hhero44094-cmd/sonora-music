import '../../core/theme/app_theme.dart';

class AppSettingsModel {
  final SonoraThemePreset themePreset;
  final SonoraAccentOption accentOption;
  final bool darkMode;
  final bool albumArtBlur;
  final bool resumeOnStartup;
  final bool gaplessPlayback;
  final int crossfadeSeconds;
  final double playbackSpeed;
  final bool autoScanOnLaunch;
  final bool notificationsEnabled;
  final String language;
  final String defaultPlayMode; // 'normal' | 'shuffle' | 'repeat_all'

  const AppSettingsModel({
    this.themePreset = SonoraThemePreset.amoledBlack,
    this.accentOption = SonoraAccentOption.purpleBlue,
    this.darkMode = true,
    this.albumArtBlur = true,
    this.resumeOnStartup = true,
    this.gaplessPlayback = true,
    this.crossfadeSeconds = 0,
    this.playbackSpeed = 1.0,
    this.autoScanOnLaunch = true,
    this.notificationsEnabled = true,
    this.language = 'English',
    this.defaultPlayMode = 'normal',
  });

  SonoraThemeConfig toThemeConfig() => SonoraThemeConfig(
        preset: themePreset,
        accent: accentOption,
        isDarkMode: darkMode,
        albumArtBlur: albumArtBlur,
      );

  factory AppSettingsModel.fromKeyValueMap(Map<String, String> map) {
    return AppSettingsModel(
      themePreset: SonoraThemePreset.values.firstWhere(
        (e) => e.name == map['theme_preset'],
        orElse: () => SonoraThemePreset.amoledBlack,
      ),
      accentOption: SonoraAccentOption.values.firstWhere(
        (e) => e.name == map['accent_option'],
        orElse: () => SonoraAccentOption.purpleBlue,
      ),
      darkMode: (map['dark_mode'] ?? 'true') == 'true',
      albumArtBlur: (map['album_art_blur'] ?? 'true') == 'true',
      resumeOnStartup: (map['resume_on_startup'] ?? 'true') == 'true',
      gaplessPlayback: (map['gapless_playback'] ?? 'true') == 'true',
      crossfadeSeconds: int.tryParse(map['crossfade_seconds'] ?? '0') ?? 0,
      playbackSpeed: double.tryParse(map['playback_speed'] ?? '1.0') ?? 1.0,
      autoScanOnLaunch: (map['auto_scan_on_launch'] ?? 'true') == 'true',
      notificationsEnabled: (map['notifications_enabled'] ?? 'true') == 'true',
      language: map['language'] ?? 'English',
      defaultPlayMode: map['default_play_mode'] ?? 'normal',
    );
  }

  Map<String, String> toKeyValueMap() {
    return {
      'theme_preset': themePreset.name,
      'accent_option': accentOption.name,
      'dark_mode': darkMode.toString(),
      'album_art_blur': albumArtBlur.toString(),
      'resume_on_startup': resumeOnStartup.toString(),
      'gapless_playback': gaplessPlayback.toString(),
      'crossfade_seconds': crossfadeSeconds.toString(),
      'playback_speed': playbackSpeed.toString(),
      'auto_scan_on_launch': autoScanOnLaunch.toString(),
      'notifications_enabled': notificationsEnabled.toString(),
      'language': language,
      'default_play_mode': defaultPlayMode,
    };
  }

  AppSettingsModel copyWith({
    SonoraThemePreset? themePreset,
    SonoraAccentOption? accentOption,
    bool? darkMode,
    bool? albumArtBlur,
    bool? resumeOnStartup,
    bool? gaplessPlayback,
    int? crossfadeSeconds,
    double? playbackSpeed,
    bool? autoScanOnLaunch,
    bool? notificationsEnabled,
    String? language,
    String? defaultPlayMode,
  }) {
    return AppSettingsModel(
      themePreset: themePreset ?? this.themePreset,
      accentOption: accentOption ?? this.accentOption,
      darkMode: darkMode ?? this.darkMode,
      albumArtBlur: albumArtBlur ?? this.albumArtBlur,
      resumeOnStartup: resumeOnStartup ?? this.resumeOnStartup,
      gaplessPlayback: gaplessPlayback ?? this.gaplessPlayback,
      crossfadeSeconds: crossfadeSeconds ?? this.crossfadeSeconds,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      autoScanOnLaunch: autoScanOnLaunch ?? this.autoScanOnLaunch,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      language: language ?? this.language,
      defaultPlayMode: defaultPlayMode ?? this.defaultPlayMode,
    );
  }
}

class BackupHistoryItem {
  final int id;
  final String fileName;
  final String filePath;
  final int fileSize;
  final int createdAt;

  const BackupHistoryItem({
    required this.id,
    required this.fileName,
    required this.filePath,
    required this.fileSize,
    required this.createdAt,
  });

  String get formattedSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  factory BackupHistoryItem.fromDb(Map<String, dynamic> map) {
    return BackupHistoryItem(
      id: (map['id'] as num).toInt(),
      fileName: map['file_name'] as String? ?? '',
      filePath: map['file_path'] as String? ?? '',
      fileSize: (map['file_size'] as num?)?.toInt() ?? 0,
      createdAt: (map['created_at'] as num?)?.toInt() ?? 0,
    );
  }
}