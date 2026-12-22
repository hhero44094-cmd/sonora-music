import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/gradient_button.dart';
import '../main_shell.dart';

class PermissionScreen extends ConsumerStatefulWidget {
  const PermissionScreen({super.key});

  @override
  ConsumerState<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends ConsumerState<PermissionScreen> {
  bool _isRequesting = false;

  Future<void> _requestAndProceed() async {
    setState(() => _isRequesting = true);
    final granted =
        await PermissionController.requestAudioAndNotificationPermissions();

    if (granted) {
      await ref
          .read(libraryControllerProvider)
          .rescanLibrary(restoreSessionIfEmpty: false);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
    } else {
      setState(() => _isRequesting = false);
      if (!mounted) return;
      final openSettings = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Audio Permission Required'),
          content: const Text(
            'SONORA MUSIC needs access to your device audio files to scan and play your offline music library.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Open Settings'),
            ),
          ],
        ),
      );
      if (openSettings == true) {
        await openAppSettings();
      }
    }
  }

  void _skipForNow() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gradient = context.sonora.brandGradient;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  onPressed: _skipForNow,
                ),
              ),
              const Spacer(),
              // Glowing Music Folder Illustration
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      gradient.first.withOpacity(0.28),
                      gradient.last.withOpacity(0.08),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 72,
                    height: 62,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: gradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: gradient.first.withOpacity(0.4),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.music_note_rounded,
                      color: Colors.white,
                      size: 34,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Access Your Music',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'SONORA needs permission to find songs stored on this device.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 14,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 26),
              _infoCard(
                context,
                icon: Icons.library_music_rounded,
                title: 'Find all your songs',
                subtitle: 'Audio files on your device',
              ),
              const SizedBox(height: 12),
              _infoCard(
                context,
                icon: Icons.verified_user_outlined,
                title: '100% Offline',
                subtitle: 'Your music never leaves your phone',
              ),
              const SizedBox(height: 12),
              _infoCard(
                context,
                icon: Icons.lock_outline_rounded,
                title: 'Private by design',
                subtitle: 'No uploads. No tracking.',
              ),
              const Spacer(flex: 2),
              SonoraGradientButton(
                label: 'Allow Access',
                icon: Icons.arrow_forward_rounded,
                iconAfter: true,
                isLoading: _isRequesting,
                onPressed: _requestAndProceed,
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: _skipForNow,
                child: Text(
                  'Not Now',
                  style: TextStyle(
                    color: context.sonora.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: context.sonora.surfaceColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.sonora.borderColor),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 17,
                      color: gradient.first,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Your music stays on this device.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final accent = context.sonora.brandGradient.first;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: context.sonora.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.sonora.borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}