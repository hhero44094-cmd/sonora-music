import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/library_repository.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/gradient_button.dart';
import '../search/search_screen.dart';
import 'folder_details_screen.dart';

class FoldersScreen extends ConsumerWidget {
  final bool embeddedInHub;

  const FoldersScreen({super.key, this.embeddedInHub = false});

  String _formatBytes(int bytes) {
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foldersAsync = ref.watch(allFoldersProvider);
    final storageAsync = ref.watch(storageStatsProvider);
    final isScanning = ref.watch(isScanningProvider);
    final gradient = context.sonora.brandGradient;

    final body = foldersAsync.when(
      data: (folders) {
        final totalMusicBytes =
            folders.fold<int>(0, (sum, f) => sum + f.totalSizeBytes);
        final storage = storageAsync.valueOrNull;
        final totalDevice = storage?.totalBytes ?? 1;
        final ratio = totalDevice > 0
            ? (totalMusicBytes / totalDevice).clamp(0.05, 1.0)
            : 0.3;

        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                children: [
                  // Internal Storage Summary Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.sonora.surfaceColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: gradient.first.withOpacity(0.35),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: gradient.first.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.sd_storage_rounded,
                                color: gradient.first,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Internal Storage',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    '${_formatBytes(totalMusicBytes)} of music',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              storage?.formattedFree ?? '',
                              style: TextStyle(
                                color: gradient.last,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 6,
                            backgroundColor: context.sonora.borderColor,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(gradient.first),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (folders.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No music folders detected')),
                    )
                  else
                    ...folders.map((folder) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          onTap: folder.isExcluded
                              ? null
                              : () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          FolderDetailsScreen(folder: folder),
                                    ),
                                  ),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: context.sonora.surfaceColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: context.sonora.borderColor,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: (folder.isExcluded
                                            ? Colors.grey
                                            : gradient.first)
                                        .withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    folder.isExcluded
                                        ? Icons.folder_off_rounded
                                        : Icons.folder_rounded,
                                    color: folder.isExcluded
                                        ? Colors.grey
                                        : gradient.first,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        folder.folderName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: folder.isExcluded
                                              ? context.sonora.textSecondary
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        folder.isExcluded
                                            ? 'Excluded from library'
                                            : '${folder.songCount} files • ${folder.formattedSize}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: folder.isExcluded
                                      ? 'Include Folder'
                                      : 'Exclude Folder',
                                  icon: Icon(
                                    folder.isExcluded
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    size: 20,
                                    color: context.sonora.textSecondary,
                                  ),
                                  onPressed: () async {
                                    await LibraryRepository.instance
                                        .toggleExcludeFolder(folder.folderPath);
                                    await ref
                                        .read(libraryControllerProvider)
                                        .rescanLibrary();
                                  },
                                ),
                                if (!folder.isExcluded)
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: context.sonora.textSecondary,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: SonoraGradientButton(
                label: 'Scan Library',
                icon: Icons.sync_rounded,
                isLoading: isScanning,
                onPressed: () async {
                  final cnt = await ref
                      .read(libraryControllerProvider)
                      .rescanLibrary();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Scanned $cnt tracks across folders')),
                    );
                  }
                },
              ),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );

    if (embeddedInHub) return body;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Music Folders'),
            Text(
              '${foldersAsync.valueOrNull?.length ?? 0} folders on this device',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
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
      body: body,
    );
  }
}