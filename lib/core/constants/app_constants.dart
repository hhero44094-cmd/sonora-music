class AppConstants {
  AppConstants._();

  static const String appName = 'SONORA MUSIC';
  static const String appTagline = 'Your Music. Offline. Beautiful.';
  static const String appVersion = 'v1.0.2';
  static const int buildNumber = 100;
  static const String packageName = 'com.fj.sonora_music';

  // Database
  static const String dbName = 'sonora_music.db';
  static const int dbVersion = 1;

  // Platform Channels
  static const String mediaChannel = 'com.fj.sonora_music/media';
  static const String effectsChannel = 'com.fj.sonora_music/audio_effects';

  // Preference Keys
  static const String prefOnboardingDone = 'onboarding_done';
  static const String prefLastSongId = 'last_song_id';
  static const String prefLastPositionMs = 'last_position_ms';
  static const String prefLastQueueIds = 'last_queue_ids';
  static const String prefLastQueueIndex = 'last_queue_index';

  // Supported Audio Extensions (Android MediaCodec native support)
  static const List<String> supportedExtensions = [
    'mp3',
    'aac',
    'm4a',
    'wav',
    'flac',
    'ogg',
    'opus',
  ];

  // Equalizer Preset Names (matched with Screen 23 & PRD)
  static const List<String> eqPresetNames = [
    'Flat',
    'Pop',
    'Rock',
    'Jazz',
    'Classical',
    'Dance',
    'Hip-Hop',
    'Electronic',
    'Acoustic',
    'Bass',
    'Custom',
  ];
}