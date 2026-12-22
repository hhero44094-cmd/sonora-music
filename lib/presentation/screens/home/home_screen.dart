import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/song_model.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/player_providers.dart';
import '../../widgets/artwork_widget.dart';
import '../../widgets/song_tile.dart';
import '../audio/equalizer_screen.dart';
import '../library/albums_screen.dart';
import '../library/all_songs_screen.dart';
import '../library/artists_screen.dart';
import '../library/favorite_songs_screen.dart';
import '../library/folders_screen.dart';
import '../library/genres_screen.dart';
import '../library/most_played_screen.dart';
import '../library/recently_added_screen.dart';
import '../library/recently_played_screen.dart';
import '../onboarding/permission_screen.dart';
import '../player/full_player_screen.dart';
import '../playlists/create_playlist_screen.dart';
import '../playlists/playlist_details_screen.dart';
import '../search/search_screen.dart';
import '../stats/listening_stats_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String _formatRemaining(Duration total, Duration pos) {
    final rem = total - pos;
    if (rem <= Duration.zero) return '0:00 left';
    final mins = rem.inMinutes;
    final secs = rem.inSeconds % 60;
    return '$mins:${secs.toString().padLeft(2, '0')} left';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allSongsAsync = ref.watch(allSongsProvider);
    final recentAsync = ref.watch(recentlyPlayedProvider);
    final playlistsAsync = ref.watch(playlistsProvider);
    final favsAsync = ref.watch(favoriteSongsProvider);
    final handler = ref.watch(audioHandlerProvider);
    final activeSong =
        ref.watch(currentSongProvider).valueOrNull ?? handler.currentSong;
    final isPlaying =
        ref.watch(isPlayingProvider).valueOrNull ?? handler.isPlaying;
    final position =
        ref.watch(positionProvider).valueOrNull ?? handler.currentPosition;
    final isScanning = ref.watch(isScanningProvider);

    final gradient = context.sonora.brandGradient;

    return SafeArea(
      child: RefreshIndicator(
        color: gradient.first,
        onRefresh: () =>
            ref.read(libraryControllerProvider).rescanLibrary(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _greeting(),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "Let's vibe",
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Listening Stats',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ListeningStatsScreen(),
                          ),
                        );
                      },
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: context.sonora.surfaceColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: context.sonora.borderColor),
                        ),
                        child: Icon(
                          Icons.bar_chart_rounded,
                          color: gradient.first,
                          size: 20,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Rescan Library',
                      onPressed: isScanning
                          ? null
                          : () async {
                              final hasPerm = await PermissionController
                                  .hasAudioPermission();
                              if (!hasPerm) {
                                if (context.mounted) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const PermissionScreen(),
                                    ),
                                  );
                                }
                                return;
                              }
                              final cnt = await ref
                                  .read(libraryControllerProvider)
                                  .rescanLibrary();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Synced $cnt local tracks'),
                                  ),
                                );
                              }
                            },
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: context.sonora.surfaceColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: context.sonora.borderColor),
                        ),
                        child: isScanning
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: gradient.first,
                                ),
                              )
                            : const Icon(Icons.sync_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Search Bar + Equalizer shortcut
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SearchScreen(),
                            ),
                          );
                        },
                        child: Container(
                          height: 46,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: context.sonora.surfaceColor,
                            borderRadius: BorderRadius.circular(14),
                            border:
                                Border.all(color: context.sonora.borderColor),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                color: context.sonora.textSecondary,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Search songs, artists, albums...',
                                  style: TextStyle(
                                    color: context.sonora.textSecondary,
                                    fontSize: 13.5,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EqualizerScreen(),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: context.sonora.surfaceColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: context.sonora.borderColor),
                        ),
                        child: Icon(
                          Icons.tune_rounded,
                          color: gradient.first,
                          size: 21,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Continue Listening / Quick Start Hero Card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                child: allSongsAsync.when(
                  data: (allSongs) => _ContinueListeningCard(
                    activeSong: activeSong,
                    allSongs: allSongs,
                    isPlaying: isPlaying,
                    position: position,
                    remainingLabel: activeSong != null
                        ? _formatRemaining(activeSong.duration, position)
                        : '${allSongs.length} offline tracks ready',
                    onPlayPause: () {
                      if (activeSong != null) {
                        isPlaying ? handler.pause() : handler.play();
                      } else if (allSongs.isNotEmpty) {
                        handler.setQueueAndPlay(allSongs, initialIndex: 0);
                      }
                    },
                    onOpenPlayer: () {
                      if (activeSong != null) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FullPlayerScreen(),
                          ),
                        );
                      }
                    },
                  ),
                  loading: () => const SizedBox(height: 112),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ),
            ),

            // Quick Actions Row (Play All, Shuffle All, All Songs, Albums, Artists, Genres, Folders)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  children: [
                    _QuickChip(
                      icon: Icons.play_arrow_rounded,
                      label: 'Play All',
                      highlighted: true,
                      onTap: () {
                        final songs = allSongsAsync.valueOrNull ?? [];
                        if (songs.isNotEmpty) {
                          handler.setShuffle(false);
                          handler.setQueueAndPlay(songs, initialIndex: 0);
                        }
                      },
                    ),
                    _QuickChip(
                      icon: Icons.shuffle_rounded,
                      label: 'Shuffle All',
                      onTap: () {
                        final songs =
                            List<SongModel>.from(allSongsAsync.valueOrNull ?? []);
                        if (songs.isNotEmpty) {
                          songs.shuffle(Random());
                          handler.setQueueAndPlay(songs, initialIndex: 0);
                        }
                      },
                    ),
                    _QuickChip(
                      icon: Icons.music_note_rounded,
                      label: 'Songs',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AllSongsScreen(),
                        ),
                      ),
                    ),
                    _QuickChip(
                      icon: Icons.album_rounded,
                      label: 'Albums',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AlbumsScreen()),
                      ),
                    ),
                    _QuickChip(
                      icon: Icons.person_rounded,
                      label: 'Artists',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ArtistsScreen(),
                        ),
                      ),
                    ),
                    _QuickChip(
                      icon: Icons.graphic_eq_rounded,
                      label: 'Genres',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const GenresScreen()),
                      ),
                    ),
                    _QuickChip(
                      icon: Icons.folder_rounded,
                      label: 'Folders',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FoldersScreen(),
                        ),
                      ),
                    ),
                    _QuickChip(
                      icon: Icons.fiber_new_rounded,
                      label: 'New',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const RecentlyAddedScreen(),
                        ),
                      ),
                    ),
                    _QuickChip(
                      icon: Icons.trending_up_rounded,
                      label: 'Top Charts',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MostPlayedScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Recently Played Section
            SliverToBoxAdapter(
              child: _SectionHeader(
                title: 'Recently Played',
                onSeeAll: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RecentlyPlayedScreen(),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: recentAsync.when(
                data: (recent) {
                  final list = recent.isNotEmpty
                      ? recent.take(10).toList()
                      : (allSongsAsync.valueOrNull ?? []).take(6).toList();
                  if (list.isEmpty) {
                    return _EmptySectionHint(
                      message: 'No local tracks yet. Tap Sync to scan device.',
                      onTap: () => ref
                          .read(libraryControllerProvider)
                          .rescanLibrary(),
                    );
                  }
                  return SizedBox(
                    height: 158,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (ctx, i) {
                        final song = list[i];
                        return GestureDetector(
                          onTap: () =>
                              handler.setQueueAndPlay(list, initialIndex: i),
                          child: SizedBox(
                            width: 112,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SonoraArtwork(
                                  artworkPath: song.artworkPath,
                                  size: 112,
                                  borderRadius: 14,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  song.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: context.sonora.textSecondary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
                loading: () => const SizedBox(height: 140),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ),

            // Your Playlists Section
            SliverToBoxAdapter(
              child: _SectionHeader(
                title: 'Your Playlists',
                onSeeAll: () =>
                    ref.read(navTabIndexProvider.notifier).state = 2,
              ),
            ),
            SliverToBoxAdapter(
              child: playlistsAsync.when(
                data: (playlists) {
                  return SizedBox(
                    height: 156,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      itemCount: playlists.length + 1,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (ctx, i) {
                        if (i == playlists.length) {
                          return GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CreatePlaylistScreen(),
                              ),
                            ),
                            child: Container(
                              width: 112,
                              decoration: BoxDecoration(
                                color: context.sonora.surfaceColor,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: context.sonora.borderColor,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_circle_outline_rounded,
                                    color: gradient.first,
                                    size: 34,
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'New Playlist',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        final pl = playlists[i];
                        final art = pl.coverPath ??
                            (pl.previewArtworks.isNotEmpty
                                ? pl.previewArtworks.first
                                : null);
                        return GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  PlaylistDetailsScreen(playlist: pl),
                            ),
                          ),
                          child: SizedBox(
                            width: 112,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SonoraArtwork(
                                  artworkPath: art,
                                  size: 112,
                                  borderRadius: 14,
                                  fallbackIcon: Icons.queue_music_rounded,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  pl.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  '${pl.songCount} songs',
                                  style: TextStyle(
                                    color: context.sonora.textSecondary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
                loading: () => const SizedBox(height: 120),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ),

            // Favorite Songs Section
            SliverToBoxAdapter(
              child: _SectionHeader(
                title: 'Favorite Songs',
                onSeeAll: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const FavoriteSongsScreen(),
                  ),
                ),
              ),
            ),
            favsAsync.when(
              data: (favs) {
                final items = favs.take(5).toList();
                if (items.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(18, 4, 18, 28),
                      child: Text(
                        'Tap the heart icon on any track to save your favorites here.',
                      ),
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
                  sliver: SliverList.builder(
                    itemCount: items.length,
                    itemBuilder: (_, idx) => SongTile(
                      song: items[idx],
                      showFavoriteHeart: true,
                      onTap: () =>
                          handler.setQueueAndPlay(items, initialIndex: idx),
                    ),
                  ),
                );
              },
              loading: () => const SliverToBoxAdapter(child: SizedBox(height: 80)),
              error: (_, __) => const SliverToBoxAdapter(child: SizedBox.shrink()),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueListeningCard extends StatelessWidget {
  final SongModel? activeSong;
  final List<SongModel> allSongs;
  final bool isPlaying;
  final Duration position;
  final String remainingLabel;
  final VoidCallback onPlayPause;
  final VoidCallback onOpenPlayer;

  const _ContinueListeningCard({
    required this.activeSong,
    required this.allSongs,
    required this.isPlaying,
    required this.position,
    required this.remainingLabel,
    required this.onPlayPause,
    required this.onOpenPlayer,
  });

  @override
  Widget build(BuildContext context) {
    final gradient = context.sonora.brandGradient;
    final durMs = activeSong?.durationMs ?? 1;
    final progress = durMs > 0
        ? (position.inMilliseconds / durMs).clamp(0.0, 1.0)
        : 0.0;

    return GestureDetector(
      onTap: activeSong != null ? onOpenPlayer : onPlayPause,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: [
              gradient.first.withOpacity(0.28),
              context.sonora.surfaceColor,
              gradient.last.withOpacity(0.18),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: gradient.first.withOpacity(0.35),
          ),
        ),
        child: Row(
          children: [
            SonoraArtwork(
              artworkPath: activeSong?.artworkPath ??
                  (allSongs.isNotEmpty ? allSongs.first.artworkPath : null),
              size: 66,
              borderRadius: 14,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activeSong != null ? 'Continue Listening' : 'Ready to Vibe',
                    style: TextStyle(
                      color: gradient.last,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    activeSong?.title ??
                        (allSongs.isNotEmpty
                            ? allSongs.first.title
                            : 'No tracks found'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    activeSong != null
                        ? '${activeSong!.artist} • $remainingLabel'
                        : remainingLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.sonora.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: activeSong != null ? progress : 0,
                      minHeight: 4,
                      backgroundColor: Colors.white.withOpacity(0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(gradient.first),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: onPlayPause,
              child: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.black,
                  size: 26,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlighted;
  final VoidCallback onTap;

  const _QuickChip({
    required this.icon,
    required this.label,
    this.highlighted = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final gradient = context.sonora.brandGradient;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            gradient: highlighted ? LinearGradient(colors: gradient) : null,
            color: highlighted ? null : context.sonora.surfaceColor,
            borderRadius: BorderRadius.circular(20),
            border: highlighted
                ? null
                : Border.all(color: context.sonora.borderColor),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: highlighted
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurface,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: highlighted
                      ? Colors.white
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onSeeAll;

  const _SectionHeader({required this.title, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 12, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          TextButton(
            onPressed: onSeeAll,
            child: Text(
              'See All',
              style: TextStyle(
                color: context.sonora.brandGradient.first,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySectionHint extends StatelessWidget {
  final String message;
  final VoidCallback onTap;

  const _EmptySectionHint({required this.message, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.sonora.surfaceColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.sonora.borderColor),
          ),
          child: Row(
            children: [
              Icon(Icons.sync_rounded,
                  color: context.sonora.brandGradient.first),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      ),
    );
  }
}