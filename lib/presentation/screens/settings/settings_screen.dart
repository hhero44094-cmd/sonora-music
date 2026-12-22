import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/settings_backup_repository.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/player_providers.dart';
import '../../widgets/sonora_logo.dart';
import '../audio/equalizer_screen.dart';
import '../library/folders_screen.dart';
import '../search/search_screen.dart';
import '../stats/listening_stats_screen.dart';
import '../tools/sleep_timer_screen.dart';
import 'backup_restore_screen.dart';
import 'themes_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final handler = ref.watch(audioHandlerProvider);
    final sleepState =
        ref.watch(sleepTimerProvider).valueOrNull ?? handler.sleepTimerState;
    final gradient = context.sonora.brandGradient;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          // Brand Hero Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.sonora.surfaceColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: context.sonora.borderColor),
            ),
            child: Row(
              children: [
                const SonoraWaveLogo(size: 46, withGlow: false),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        AppConstants.appName,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        AppConstants.appTagline,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: gradient.first.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    AppConstants.appVersion,
                    style: TextStyle(
                      color: gradient.first,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          _settingsTile(
            context,
            icon: Icons.library_music_rounded,
            color: const Color(0xFF8B5CF6),
            title: 'Library',
            subtitle: 'Manage music & folders',
            onTap: () => _showLibrarySettings(context, ref),
          ),
          _settingsTile(
            context,
            icon: Icons.play_circle_fill_rounded,
            color: const Color(0xFF2D9CFF),
            title: 'Playback',
            subtitle: 'Resume, gapless, speed, crossfade',
            onTap: () => _showPlaybackSettings(context, ref),
          ),
          _settingsTile(
            context,
            icon: Icons.tune_rounded,
            color: const Color(0xFFEC4899),
            title: 'Equalizer',
            subtitle: 'Sound tuning & audio effects',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const EqualizerScreen()),
            ),
          ),
          _settingsTile(
            context,
            icon: Icons.palette_rounded,
            color: const Color(0xFFF97316),
            title: 'Themes & Language',
            subtitle: 'Customise look (${settings.language})',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ThemesScreen()),
            ),
          ),
          _settingsTile(
            context,
            icon: Icons.bar_chart_rounded,
            color: const Color(0xFF06B6D4),
            title: 'Listening Statistics',
            subtitle: 'Total time, top tracks & trends',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ListeningStatsScreen()),
            ),
          ),
          _settingsTile(
            context,
            icon: Icons.bedtime_rounded,
            color: const Color(0xFF6366F1),
            title: 'Sleep Timer',
            subtitle: sleepState.isActive
                ? 'Active • Tap to configure'
                : 'Auto stop playback',
            trailing: Switch(
              value: sleepState.isActive,
              onChanged: (v) {
                if (v) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SleepTimerScreen(),
                    ),
                  );
                } else {
                  handler.cancelSleepTimer();
                }
              },
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SleepTimerScreen()),
            ),
          ),
          _settingsTile(
            context,
            icon: Icons.verified_user_rounded,
            color: const Color(0xFF10B981),
            title: 'Backup & Restore',
            subtitle: 'Local backup & cache storage',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BackupRestoreScreen()),
            ),
          ),
          _settingsTile(
            context,
            icon: Icons.notifications_rounded,
            color: const Color(0xFF8B5CF6),
            title: 'Notifications',
            subtitle: 'Now playing & lock screen controls',
            trailing: Switch(
              value: settings.notificationsEnabled,
              onChanged: (v) =>
                  ref.read(appSettingsProvider.notifier).updateSettings(
                        settings.copyWith(notificationsEnabled: v),
                      ),
            ),
            onTap: () => ref.read(appSettingsProvider.notifier).updateSettings(
                  settings.copyWith(
                    notificationsEnabled: !settings.notificationsEnabled,
                  ),
                ),
          ),
          _settingsTile(
            context,
            icon: Icons.info_outline_rounded,
            color: const Color(0xFF9CA3AF),
            title: 'About',
            subtitle: 'Version, privacy, offline guarantee',
            onTap: () => _showAboutDialog(context),
          ),

          const SizedBox(height: 18),
          Center(
            child: Column(
              children: [
                const SonoraWaveLogo(size: 36, withGlow: false),
                const SizedBox(height: 8),
                const Text(
                  AppConstants.appName,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Made for offline listening\n${AppConstants.appVersion} (${AppConstants.buildNumber})',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingsTile(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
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
                  color: color.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              trailing ??
                  Icon(
                    Icons.chevron_right_rounded,
                    color: context.sonora.textSecondary,
                  ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLibrarySettings(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final settings = ref.watch(appSettingsProvider);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Library & Storage Settings',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Auto Scan on Launch'),
                    subtitle:
                        const Text('Detect newly added local audio files'),
                    value: settings.autoScanOnLaunch,
                    onChanged: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .updateSettings(
                          settings.copyWith(autoScanOnLaunch: v),
                        ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.folder_rounded),
                    title: const Text('Included & Excluded Folders'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FoldersScreen(),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.cleaning_services_outlined),
                    title: const Text('Clear Artwork Cache'),
                    onTap: () async {
                      await SettingsBackupRepository.instance
                          .clearArtworkCache();
                      await ref
                          .read(libraryControllerProvider)
                          .rescanLibrary();
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Artwork cache refreshed'),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showPlaybackSettings(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final settings = ref.watch(appSettingsProvider);
          final handler = ref.read(audioHandlerProvider);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Playback Settings',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Resume Previous Session'),
                    subtitle: const Text('Restore queue & position on launch'),
                    value: settings.resumeOnStartup,
                    onChanged: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .updateSettings(
                          settings.copyWith(resumeOnStartup: v),
                        ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Gapless Playback'),
                    subtitle: const Text('Seamless transition between tracks'),
                    value: settings.gaplessPlayback,
                    onChanged: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .updateSettings(
                          settings.copyWith(gaplessPlayback: v),
                        ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Default Playback Speed'),
                    trailing: DropdownButton<double>(
                      value: settings.playbackSpeed,
                      items: const [0.75, 1.0, 1.25, 1.5, 2.0]
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text('${s}x'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) async {
                        if (v != null) {
                          await handler.setPlaybackSpeed(v);
                          await ref
                              .read(appSettingsProvider.notifier)
                              .updateSettings(
                                settings.copyWith(playbackSpeed: v),
                              );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: AppConstants.appName,
      applicationVersion:
          '${AppConstants.appVersion} (Build ${AppConstants.buildNumber})',
      applicationIcon: const SonoraWaveLogo(size: 46, withGlow: false),
      children: const [
        Text(
          'SONORA MUSIC is a 100% offline Android music player built with Flutter, ExoPlayer (just_audio), and native Android AudioEffect DSP.\n\n'
          '• Zero internet permission\n'
          '• Zero ads, zero tracking, zero subscriptions\n'
          '• All library metadata, playlists, lyrics, and stats stay locally on your device.',
        ),
      ],
    );
  }
}