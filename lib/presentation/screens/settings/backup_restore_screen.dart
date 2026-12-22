import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/settings_backup_repository.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/player_providers.dart';
import '../../widgets/gradient_button.dart';

class BackupRestoreScreen extends ConsumerStatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  ConsumerState<BackupRestoreScreen> createState() =>
      _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends ConsumerState<BackupRestoreScreen> {
  bool _busy = false;

  Future<void> _createBackup() async {
    setState(() => _busy = true);
    final item = await SettingsBackupRepository.instance.createFullBackup();
    ref.invalidate(backupHistoryProvider);
    setState(() => _busy = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backup created: ${item.fileName} (${item.formattedSize})'),
          action: SnackBarAction(
            label: 'Share',
            onPressed: () => Share.shareXFiles([XFile(item.filePath)]),
          ),
        ),
      );
    }
  }

  Future<void> _restoreFromPicker() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (res == null || res.files.single.path == null) return;
    await _restoreFile(res.files.single.path!);
  }

  Future<void> _restoreFile(String path) async {
    setState(() => _busy = true);
    final outcome =
        await SettingsBackupRepository.instance.restoreBackupFromFile(path);
    if (outcome.success) {
      await ref.read(appSettingsProvider.notifier).load();
      await ref.read(equalizerProvider.notifier).load();
      ref.read(libraryControllerProvider).invalidateAll();
    }
    setState(() => _busy = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(outcome.message)),
      );
    }
  }

  Future<void> _exportJson(String type) async {
    final file = await SettingsBackupRepository.instance.exportSpecificJson(type);
    await Share.shareXFiles([XFile(file.path)], text: 'SONORA $type export');
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(backupHistoryProvider);
    final gradient = context.sonora.brandGradient;
    final history = historyAsync.valueOrNull ?? [];
    final latest = history.isNotEmpty ? history.first : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
          children: [
            // Glowing Shield Header
            Center(
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      gradient.first.withOpacity(0.32),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Icon(
                  Icons.verified_user_rounded,
                  size: 46,
                  color: gradient.first,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Your Music, Backed Up',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Safely store your playlists, favourites, lyrics & settings without duplicating audio files.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),

            // Last Backup Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.sonora.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.sonora.borderColor),
              ),
              child: Row(
                children: [
                  Icon(Icons.schedule_rounded, color: gradient.first),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Last Backup',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          latest == null
                              ? 'No backups created yet'
                              : DateFormat('dd MMM yyyy • hh:mm a').format(
                                  DateTime.fromMillisecondsSinceEpoch(
                                    latest.createdAt,
                                  ),
                                ),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (latest != null)
                    Text(
                      latest.formattedSize,
                      style: TextStyle(
                        color: gradient.last,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            SonoraGradientButton(
              label: 'Create Backup',
              icon: Icons.backup_outlined,
              isLoading: _busy,
              onPressed: _createBackup,
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                side: BorderSide(color: context.sonora.borderColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _busy ? null : _restoreFromPicker,
              icon: const Icon(Icons.restore_rounded),
              label: const Text('Restore Backup (.json)'),
            ),

            if (history.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                'Recent Backups',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...history.take(4).map(
                    (b) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        dense: true,
                        leading: const Icon(Icons.description_outlined),
                        title: Text(b.fileName, maxLines: 1),
                        subtitle: Text(b.formattedSize),
                        trailing: TextButton(
                          onPressed: () => _restoreFile(b.filePath),
                          child: const Text('Restore'),
                        ),
                      ),
                    ),
                  ),
            ],

            const SizedBox(height: 20),
            Text(
              'Export',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),

            Container(
              decoration: BoxDecoration(
                color: context.sonora.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.sonora.borderColor),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.queue_music_rounded,
                        color: gradient.first),
                    title: const Text('Playlists'),
                    subtitle: const Text('Export as .json'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _exportJson('playlists'),
                  ),
                  Divider(color: context.sonora.borderColor, height: 1),
                  ListTile(
                    leading: Icon(Icons.favorite_border_rounded,
                        color: gradient.first),
                    title: const Text('Favourites'),
                    subtitle: const Text('Export liked songs'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _exportJson('favorites'),
                  ),
                  Divider(color: context.sonora.borderColor, height: 1),
                  ListTile(
                    leading: Icon(Icons.library_books_outlined,
                        color: gradient.first),
                    title: const Text('Library Data'),
                    subtitle: const Text('All metadata & stats'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _exportJson('library'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.sonora.surfaceColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.sonora.borderColor),
              ),
              child: Row(
                children: [
                  Icon(Icons.shield_outlined, color: gradient.first),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Stored locally & offline. No uploads. No tracking.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}