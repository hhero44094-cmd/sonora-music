import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/constants/app_constants.dart';
import 'core/database/database_helper.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/splash/splash_screen.dart';
import 'providers/app_providers.dart';
import 'providers/library_providers.dart';
import 'services/sonora_audio_handler.dart';

late final SonoraAudioHandler globalAudioHandler;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Warm up the local SQLite DB in the background; it is opened lazily
  // wherever needed and must not delay the first frame.
  unawaited(DatabaseHelper.instance.database.then((_) {}, onError: (_) {}));

  // Load preferences and start the background audio service in parallel
  // so the app opens as fast as other music players.
  final prefsFuture = SharedPreferences.getInstance();
  final orientationFuture = SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize Background Audio Service (Foreground Media Playback + Notification + Lockscreen)
  final handlerFuture = AudioService.init(
    builder: () => SonoraAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.fj.sonora_music.playback',
      androidNotificationChannelName: 'SONORA Music Playback',
      androidNotificationChannelDescription:
          'Offline music playback controls and now playing info',
      // Keep the media notification visible while paused so lock-screen /
      // notification controls stay available. (audio_service requires
      // androidNotificationOngoing to be false for this combination.)
      androidNotificationOngoing: false,
      androidStopForegroundOnPause: false,
      androidNotificationClickStartsActivity: true,
      androidNotificationIcon: 'mipmap/ic_launcher',
      // Queue artwork is already cached on disk; preloading art for the
      // whole queue delays the media session/notification for no benefit.
      preloadArtwork: false,
    ),
  );

  final prefs = await prefsFuture;
  globalAudioHandler = await handlerFuture;
  unawaited(orientationFuture);

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        audioHandlerProvider.overrideWithValue(globalAudioHandler),
      ],
      child: const SonoraMusicApp(),
    ),
  );
}

class SonoraMusicApp extends ConsumerStatefulWidget {
  const SonoraMusicApp({super.key});

  @override
  ConsumerState<SonoraMusicApp> createState() => _SonoraMusicAppState();
}

class _SonoraMusicAppState extends ConsumerState<SonoraMusicApp> {
  StreamSubscription<void>? _statsSub;

  @override
  void initState() {
    super.initState();
    // Auto-refresh UI stats, recently played, and top charts whenever playback logs listening stats
    _statsSub = globalAudioHandler.statsUpdatedStream.listen((_) {
      if (mounted) {
        ref.read(libraryControllerProvider).invalidateAll();
      }
    });
  }

  @override
  void dispose() {
    _statsSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeConfig = ref.watch(themeConfigProvider);

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(themeConfig),
      home: const SplashScreen(),
    );
  }
}
