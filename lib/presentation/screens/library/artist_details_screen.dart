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
import 'album_details_screen.dart';

class ArtistDetailsScreen extends ConsumerWidget {
  final ArtistModel artist;

  const ArtistDetailsScreen({super.key, required this.artist});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(libraryRefreshTickProvider);
    final handler = ref.read(audioHandlerProvider);

    return Scaffold(
      body: FutureBuilder<(List<SongModel>, List<AlbumModel>)>(
        future: Future.wait([
          LibraryRepository.instance.getSongsByArtist(artist.name),
          LibraryRepository.instance.getAlbumsByArtist(artist.name),
        ]).then((res) => (res[0] as List<SongModel>, res[1] as List<AlbumModel>)),
        builder: (context, snapshot) {
          final songs = snapshot.data?.$1 ?? [];
          final albums = snapshot.data?.$2 ?? [];

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 280,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      SonoraArtwork(
                        artworkPath: artist.artworkPath ??
                            (songs.isNotEmpty ? songs.first.artworkPath : null),
                        size: 400,
                        borderRadius: 0,
                        fallbackIcon: Icons.person_rounded,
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
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              artist.name,
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                          ),
                          Icon(
                            Icons.verified_rounded,
                            color: context.sonora.brandGradient.last,
                            size: 22,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${songs.length} Songs • ${albums.length} Albums',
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
                padding: const EdgeInsets.symmetric(horizontal: 8),
                sliver: SliverList.builder(
                  itemCount: songs.length,
                  itemBuilder: (_, i) => SongTile(
                    song: songs[i],
                    indexNumber: i + 1,
                    onTap: () => handler.setQueueAndPlay(songs, initialIndex: i),
                  ),
                ),
              ),
              if (albums.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 20, 18, 10),
                    child: Text(
                      'Albums',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 168,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                      itemCount: albums.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) {
                        final alb = albums[i];
                        return GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AlbumDetailsScreen(album: alb),
                            ),
                          ),
                          child: SizedBox(
                            width: 112,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SonoraArtwork(
                                  artworkPath: alb.artworkPath,
                                  size: 112,
                                  borderRadius: 14,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  alb.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                if (alb.year > 0)
                                  Text(
                                    '${alb.year}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}