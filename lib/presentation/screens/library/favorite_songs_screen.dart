import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/song_model.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/song_tile.dart';

class FavoriteSongsScreen extends ConsumerWidget {
  const FavoriteSongsScreen({super.key});

  String _formatTotal(List<SongModel> songs) {
    final totalMin =
        (songs.fold<int>(0, (s, e) => s + e.durationMs) / 60000).round();
    final h = totalMin ~/ 60;
    final m = totalMin % 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favsAsync = ref.watch(favoriteSongsProvider);
    final handler = ref.read(audioHandlerProvider);
    final gradient = context.sonora.brandGradient;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Favorite Songs'),
            Text(
              '${favsAsync.valueOrNull?.length ?? 0} songs • ${_formatTotal(favsAsync.valueOrNull ?? [])}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: CircleAvatar(
              radius: 17,
              backgroundColor: gradient.first.withOpacity(0.22),
              child: Icon(
                Icons.favorite_rounded,
                color: gradient.first,
                size: 19,
              ),
            ),
          ),
        ],
      ),
      body: favsAsync.when(
        data: (songs) {
          if (songs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.favorite_border_rounded,
                    size: 56,
                    color: gradient.first,
                  ),
                  const SizedBox(height: 12),
                  const Text('No favorite songs yet'),
                  const SizedBox(height: 4),
                  Text(
                    'Heart any song in player or options menu.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: SonoraGradientButton(
                        label: 'Play All',
                        icon: Icons.play_arrow_rounded,
                        height: 46,
                        onPressed: () =>
                            handler.setQueueAndPlay(songs, initialIndex: 0),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          side: BorderSide(color: context.sonora.borderColor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        onPressed: () {
                          final shuffled = List<SongModel>.from(songs)
                            ..shuffle(Random());
                          handler.setQueueAndPlay(shuffled, initialIndex: 0);
                        },
                        icon: const Icon(Icons.shuffle_rounded, size: 19),
                        label: const Text('Shuffle'),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 28),
                  itemCount: songs.length,
                  itemBuilder: (_, i) => SongTile(
                    song: songs[i],
                    indexNumber: i + 1,
                    trailingWidget: IconButton(
                      icon: Icon(
                        Icons.favorite_rounded,
                        color: gradient.first,
                        size: 20,
                      ),
                      onPressed: () => ref
                          .read(libraryControllerProvider)
                          .toggleFavorite(songs[i].id),
                    ),
                    onTap: () => handler.setQueueAndPlay(songs, initialIndex: i),
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}