import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/album_model.dart';
import '../../../data/models/artist_model.dart';
import '../../../data/models/song_model.dart';
import '../../../data/repositories/library_repository.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/artwork_widget.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/song_tile.dart';
import 'artist_details_screen.dart';

class AlbumDetailsScreen extends ConsumerWidget {
  final AlbumModel album;

  const AlbumDetailsScreen({super.key, required this.album});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(libraryRefreshTickProvider);
    final handler = ref.read(audioHandlerProvider);

    return Scaffold(
      body: FutureBuilder<List<SongModel>>(
        future: LibraryRepository.instance.getSongsByAlbum(album.title),
        builder: (context, snapshot) {
          final songs = snapshot.data ?? [];

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 300,
                pinned: true,
                actions: [
                  IconButton(
                    tooltip: 'Add Album to Queue',
                    icon: const Icon(Icons.queue_music_rounded),
                    onPressed: () async {
                      for (final s in songs) {
                        await handler.addToQueue(s);
                      }
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Added ${songs.length} songs to queue',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      SonoraArtwork(
                        artworkPath: album.artworkPath,
                        size: 400,
                        borderRadius: 0,
                        fallbackIcon: Icons.album_rounded,
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.35),
                              Colors.transparent,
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
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        album.title,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ArtistDetailsScreen(
                              artist: ArtistModel(
                                id: album.artistId,
                                name: album.artist,
                                artworkPath: album.artworkPath,
                              ),
                            ),
                          ),
                        ),
                        child: Text(
                          album.artist,
                          style: TextStyle(
                            color: context.sonora.brandGradient.first,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${album.year > 0 ? '${album.year} • ' : ''}${songs.length} Songs • ${album.formattedTotalDuration}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: SonoraGradientButton(
                              label: 'Play All',
                              icon: Icons.play_arrow_rounded,
                              height: 46,
                              onPressed: songs.isEmpty
                                  ? null
                                  : () {
                                      handler.setShuffle(false);
                                      handler.setQueueAndPlay(
                                        songs,
                                        initialIndex: 0,
                                      );
                                    },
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
              if (snapshot.connectionState == ConnectionState.waiting)
                const SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 28),
                  sliver: SliverList.builder(
                    itemCount: songs.length,
                    itemBuilder: (_, i) => SongTile(
                      song: songs[i],
                      indexNumber: i + 1,
                      showFavoriteHeart: true,
                      onTap: () =>
                          handler.setQueueAndPlay(songs, initialIndex: i),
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