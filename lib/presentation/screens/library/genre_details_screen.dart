import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/genre_model.dart';
import '../../../data/models/song_model.dart';
import '../../../data/repositories/library_repository.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/artwork_widget.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/song_tile.dart';

class GenreDetailsScreen extends ConsumerWidget {
  final GenreModel genre;

  const GenreDetailsScreen({super.key, required this.genre});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(libraryRefreshTickProvider);
    final handler = ref.read(audioHandlerProvider);
    final gradient = context.sonora.brandGradient;

    return Scaffold(
      body: FutureBuilder<List<SongModel>>(
        future: LibraryRepository.instance.getSongsByGenre(genre.name),
        builder: (context, snapshot) {
          final songs = snapshot.data ?? [];

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 240,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      SonoraArtwork(
                        artworkPath: genre.artworkPath,
                        size: 360,
                        borderRadius: 0,
                        fallbackIcon: Icons.graphic_eq_rounded,
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              gradient.first.withOpacity(0.45),
                              Theme.of(context).scaffoldBackgroundColor,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: gradient.first.withOpacity(0.22),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'GENRE',
                          style: TextStyle(
                            color: gradient.first,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        genre.name,
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${songs.length} Songs in library',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: SonoraGradientButton(
                              label: 'Play All',
                              icon: Icons.play_arrow_rounded,
                              height: 46,
                              onPressed: songs.isEmpty
                                  ? null
                                  : () => handler.setQueueAndPlay(
                                        songs,
                                        initialIndex: 0,
                                      ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(46),
                                side: BorderSide(
                                  color: context.sonora.borderColor,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              onPressed: songs.isEmpty
                                  ? null
                                  : () {
                                      final shuffled =
                                          List<SongModel>.from(songs)
                                            ..shuffle(Random());
                                      handler.setQueueAndPlay(
                                        shuffled,
                                        initialIndex: 0,
                                      );
                                    },
                              icon: const Icon(Icons.shuffle_rounded, size: 19),
                              label: const Text('Shuffle'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
                  child: Text(
                    'Popular Songs',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 28),
                sliver: SliverList.builder(
                  itemCount: songs.length,
                  itemBuilder: (_, i) => SongTile(
                    song: songs[i],
                    indexNumber: i + 1,
                    onTap: () => handler.setQueueAndPlay(songs, initialIndex: i),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}