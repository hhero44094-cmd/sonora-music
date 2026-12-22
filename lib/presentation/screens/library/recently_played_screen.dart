import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/song_model.dart';
import '../../../data/repositories/stats_repository.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/song_tile.dart';

class RecentlyPlayedScreen extends ConsumerWidget {
  const RecentlyPlayedScreen({super.key});

  String _relativeTime(int ms) {
    final diff =
        DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms));
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentAsync = ref.watch(recentlyPlayedProvider);
    final handler = ref.read(audioHandlerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Recently Played'),
            Text(
              'Your recent listening',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Clear Listening History?'),
                  content: const Text(
                    'This clears your recently played history. Your audio files are not affected.',
                  ),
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
              if (confirmed == true) {
                await StatsRepository.instance.clearPlaybackHistory();
                ref.read(libraryControllerProvider).invalidateAll();
              }
            },
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Clear History'),
          ),
        ],
      ),
      body: recentAsync.when(
        data: (songs) {
          if (songs.isEmpty) {
            return const Center(
              child: Text('No listening history yet. Play a track!'),
            );
          }

          final now = DateTime.now();
          final todayStart =
              DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
          final yesterdayStart = todayStart - const Duration(days: 1).inMilliseconds;

          final todaySongs = <SongModel>[];
          final yesterdaySongs = <SongModel>[];
          final earlierSongs = <SongModel>[];

          for (final s in songs) {
            if (s.lastPlayedAt >= todayStart) {
              todaySongs.add(s);
            } else if (s.lastPlayedAt >= yesterdayStart) {
              yesterdaySongs.add(s);
            } else {
              earlierSongs.add(s);
            }
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 28),
            children: [
              if (todaySongs.isNotEmpty) ...[
                _groupHeader(context, 'Today'),
                ...List.generate(
                  todaySongs.length,
                  (i) => SongTile(
                    song: todaySongs[i],
                    trailingWidget: Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        _relativeTime(todaySongs[i].lastPlayedAt),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    onTap: () => handler.setQueueAndPlay(
                      todaySongs,
                      initialIndex: i,
                    ),
                  ),
                ),
              ],
              if (yesterdaySongs.isNotEmpty) ...[
                _groupHeader(context, 'Yesterday'),
                ...List.generate(
                  yesterdaySongs.length,
                  (i) => SongTile(
                    song: yesterdaySongs[i],
                    trailingWidget: Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        _relativeTime(yesterdaySongs[i].lastPlayedAt),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    onTap: () => handler.setQueueAndPlay(
                      yesterdaySongs,
                      initialIndex: i,
                    ),
                  ),
                ),
              ],
              if (earlierSongs.isNotEmpty) ...[
                _groupHeader(context, 'Earlier'),
                ...List.generate(
                  earlierSongs.length,
                  (i) => SongTile(
                    song: earlierSongs[i],
                    onTap: () => handler.setQueueAndPlay(
                      earlierSongs,
                      initialIndex: i,
                    ),
                  ),
                ),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _groupHeader(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: Text(
        label,
        style: TextStyle(
          color: context.sonora.textSecondary,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}