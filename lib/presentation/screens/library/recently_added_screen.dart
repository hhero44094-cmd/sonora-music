import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/song_tile.dart';
import '../search/search_screen.dart';

class RecentlyAddedScreen extends ConsumerWidget {
  const RecentlyAddedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addedAsync = ref.watch(recentlyAddedProvider);
    final handler = ref.read(audioHandlerProvider);
    final gradient = context.sonora.brandGradient;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Recently Added'),
            Text(
              'New to your library',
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
      body: addedAsync.when(
        data: (songs) {
          final weekAgoMs = DateTime.now()
              .subtract(const Duration(days: 7))
              .millisecondsSinceEpoch;
          final thisWeekCount =
              songs.where((s) => s.dateAdded >= weekAgoMs).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 28),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 2, 8, 14),
                child: InkWell(
                  onTap: songs.isEmpty
                      ? null
                      : () => handler.setQueueAndPlay(songs, initialIndex: 0),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.sonora.surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.sonora.borderColor),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: gradient.first.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.calendar_today_rounded,
                            color: gradient.first,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'This Week',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                '$thisWeekCount new songs added',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.play_circle_fill_rounded,
                          color: gradient.first,
                          size: 32,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              ...List.generate(songs.length, (i) {
                final song = songs[i];
                final isNew = song.dateAdded >= weekAgoMs;
                return SongTile(
                  song: song,
                  indexNumber: i + 1,
                  trailingWidget: isNew
                      ? Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: gradient.first,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'NEW',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      : null,
                  onTap: () => handler.setQueueAndPlay(songs, initialIndex: i),
                );
              }),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}