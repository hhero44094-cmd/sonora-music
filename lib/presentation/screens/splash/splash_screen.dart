import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/sonora_logo.dart';
import '../main_shell.dart';
import '../onboarding/permission_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();

    _fadeAnim = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeOutCubic,
    );

    _bootstrapApp();
  }

  Future<void> _bootstrapApp() async {
    final minSplash = Future<void>.delayed(const Duration(milliseconds: 600));
    final hasPerm = await PermissionController.hasAudioPermission();

    if (hasPerm) {
      // Capture everything needed before navigating away, then run the
      // library rescan / session restore in the background so the home
      // screen opens immediately like other music players.
      final settings = ref.read(appSettingsProvider);
      final libraryController = ref.read(libraryControllerProvider);
      final audioHandler = ref.read(audioHandlerProvider);
      if (settings.autoScanOnLaunch) {
        unawaited(
          libraryController
              .rescanLibrary(restoreSessionIfEmpty: true)
              .catchError((_) => 0),
        );
      } else if (settings.resumeOnStartup) {
        unawaited(
          ref.read(allSongsProvider.future).then(
                (songs) => audioHandler.restoreLastSession(songs),
              ),
        );
      }
    }

    await minSplash;
    if (!mounted) return;

    final nextScreen = hasPerm ? const MainShell() : const PermissionScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => nextScreen,
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 420),
      ),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradient = context.sonora.brandGradient;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Subtle ambient background glow
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.2),
                  radius: 0.9,
                  colors: [
                    gradient.first.withOpacity(0.16),
                    gradient.last.withOpacity(0.05),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: SafeArea(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Spacer(flex: 3),
                      const SonoraWaveLogo(size: 112),
                      const SizedBox(height: 22),
                      const Text(
                        'SONORA',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.2,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'M  U  S  I  C',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 5,
                          color: gradient.first.withOpacity(0.95),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        AppConstants.appTagline,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: context.sonora.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(flex: 2),
                      SizedBox(
                        width: 42,
                        height: 42,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(gradient.first),
                          backgroundColor: context.sonora.borderColor,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'LOADING YOUR WORLD...',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: context.sonora.textSecondary,
                          fontSize: 11.5,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Text(
                          AppConstants.appVersion,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:
                                context.sonora.textSecondary.withOpacity(0.7),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
