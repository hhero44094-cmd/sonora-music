import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/song_model.dart';
import '../../../data/repositories/playlist_repository.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/player_providers.dart';
import '../../widgets/artwork_widget.dart';

class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});

  String _formatTotalTime(List<SongModel> songs) {
    final totalSec =
        songs.fold<int>(0, (sum, s) => sum + (s.durationMs ~/ 1000));
    final mins = totalSec ~/ 60;
    final secs = totalSec % 60;
    return '$mins min $secs sec';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final handler = ref.watch(audioHandlerProvider);
    final queue =
        ref.watch(queueSongsProvider).valueOrNull ?? handler.currentSongsQueue;
    final currentSong =
        ref.watch(currentSongProvider).valueOrNull ?? handler.currentSong;
    final gradient = context.sonora.brandGradient;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Queue'),
        actions: [
          if (queue.isNotEmpty)
            IconButton(
              tooltip: 'Save Queue as Playlist',
              icon: const Icon(Icons.playlist_add_rounded),
              onPressed: () => _saveQueueAsPlaylist(context, ref, queue),
            ),
          if (queue.isNotEmpty)
            IconButton(
              tooltip: 'Clear Queue',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _confirmClear(context, handler),
            ),
        ],
      ),
      body: queue.isEmpty
          ? const Center(child: Text('Your playback queue is empty'))
          : Column(
              children: [
                if (currentSong != null)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          gradient.first.withOpacity(0.26),
                          context.sonora.surfaceColor,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: gradient.first.withOpacity(0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'NOW PLAYING',
                          style: TextStyle(
                            color: gradient.last,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            SonoraArtwork(
                              artworkPath: currentSong.artworkPath,
                              size: 48,
                              borderRadius: 10,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    currentSong.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    currentSong.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.graphic_eq_rounded,
                              color: gradient.first,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 2, 18, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'UP NEXT',
                        style: TextStyle(
                          color: context.sonora.textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                      Text(
                        '${queue.length} songs',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    itemCount: queue.length,
                    onReorder: (oldIndex, newIndex) {
                      handler.reorderQueue(oldIndex, newIndex);
                    },
                    itemBuilder: (_, i) {
                      final s = queue[i];
                      final isCurrent = s.id == currentSong?.id &&
                          i == handler.currentIndex;
                      return ListTile(
                        key: ValueKey('queue_${s.id}_$i'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        leading: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ReorderableDragStartListener(
                              index: i,
                              child: Icon(
                                Icons.drag_handle_rounded,
                                color: context.sonora.textSecondary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 8),
                            SonoraArtwork(
                              artworkPath: s.artworkPath,
                              size: 44,
                              borderRadius: 9,
                            ),
                          ],
                        ),
                        title: Text(
                          s.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isCurrent ? gradient.first : null,
                          ),
                        ),
                        subtitle: Text(
                          s.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              s.formattedDuration,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () => handler.removeFromQueue(i),
                            ),
                          ],
                        ),
                        onTap: () => handler.skipToIndex(i),
                      );
                    },
                  ),
                ),

                Container(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                  decoration: BoxDecoration(
                    color: context.sonora.surfaceColor,
                    border: Border(
                      top: BorderSide(color: context.sonora.borderColor),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total Queue Time',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            Text(
                              _formatTotalTime(queue),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(44),
                            foregroundColor: SonoraColors.error,
                            side: BorderSide(
                              color: SonoraColors.error.withOpacity(0.5),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => _confirmClear(context, handler),
                          icon: const Icon(Icons.delete_outline_rounded, size: 18),
                          label: const Text('Clear Queue'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _confirmClear(BuildContext context, dynamic handler) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Queue?'),
        content: const Text('Stop playback and remove all songs from queue?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await handler.clearQueue();
      if (context.mounted) Navigator.pop(context);
    }
  }

  Future<void> _saveQueueAsPlaylist(
    BuildContext context,
    WidgetRef ref,
    List<SongModel> queue,
  ) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save Queue as Playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Playlist name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      await PlaylistRepository.instance.createPlaylist(
        name: name,
        initialSongIds: queue.map((s) => s.id).toList(),
      );
      ref.read(libraryControllerProvider).invalidateAll();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved queue to "$name"')),
        );
      }
    }
  }
}