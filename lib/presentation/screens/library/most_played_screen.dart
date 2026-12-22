import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/artwork_widget.dart';
import '../../widgets/song_tile.dart';

class MostPlayedScreen extends ConsumerWidget {
  const MostPlayedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mostPlayedAsync = ref.watch(mostPlayedProvider);
    final handler = ref.read(audioHandlerProvider);
    final gradient = context.sonora.brandGradient;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Most Played'),
            Text(
              'Your top tracks',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          if ((mostPlayedAsync.valueOrNull ?? []).isNotEmpty)
            TextButton(
              onPressed: () => handler.setQueueAndPlay(
                mostPlayedAsync.valueOrNull!,
                initialIndex: 0,
              ),
              child: const Text('Play All'),
            ),
        ],
      ),
      body: mostPlayedAsync.when(
        data: (songs) {
          if (songs.isEmpty) {
            return const Center(
              child: Text('Play some songs to see your Top Charts here!'),
            );
          }

          final top = songs.first;
          final rest = songs.skip(1).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 28),
            children: [
              // #1 Hero Card
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 14),
                child: GestureDetector(
                  onTap: () => handler.setQueueAndPlay(songs, initialIndex: 0),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        colors: [
                          gradient.first.withOpacity(0.28),
                          context.sonora.surfaceColor,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: gradient.first.withOpacity(0.45),
                      ),
                    ),
                    child: Stack(
                      children: [
                        Row(
                          children: [
                            SonoraArtwork(
                              artworkPath: top.artworkPath,
                              size: 86,
                              borderRadius: 14,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    top.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    top.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.play_circle_outline_rounded,
                                        size: 16,
                                        color: gradient.last,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        '${top.playCount} plays',
                                        style: TextStyle(
                                          color: gradient.last,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: gradient),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.play_arrow_rounded,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: gradient),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              '#1',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              ...List.generate(rest.length, (i) {
                final song = rest[i];
                return SongTile(
                  song: song,
                  indexNumber: i + 2,
                  trailingWidget: Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Text(
                      '${song.playCount} plays',
                      style: TextStyle(
                        color: gradient.first,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  onTap: () =>
                      handler.setQueueAndPlay(songs, initialIndex: i + 1),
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