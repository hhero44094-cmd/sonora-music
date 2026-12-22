import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/playlist_model.dart';
import '../../../data/repositories/playlist_repository.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/artwork_widget.dart';
import '../library/favorite_songs_screen.dart';
import 'create_playlist_screen.dart';
import 'playlist_details_screen.dart';

class PlaylistsScreen extends ConsumerStatefulWidget {
  const PlaylistsScreen({super.key});

  @override
  ConsumerState<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends ConsumerState<PlaylistsScreen> {
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final playlistsAsync = ref.watch(playlistsProvider);
    final favCount = ref.watch(favoriteSongsProvider).valueOrNull?.length ?? 0;
    final gradient = context.sonora.brandGradient;

    return Scaffold(
      body: SafeArea(
        child: playlistsAsync.when(
          data: (playlists) {
            final filtered = playlists
                .where(
                  (p) => p.name.toLowerCase().contains(_filter.toLowerCase()),
                )
                .toList();
            final totalSongs =
                playlists.fold<int>(0, (s, p) => s + p.songCount) + favCount;

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Playlists',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            Text(
                              '${playlists.length + 1} playlists • $totalSongs songs',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CreatePlaylistScreen(),
                          ),
                        ),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: gradient),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 2, 18, 14),
                  child: TextField(
                    onChanged: (v) => setState(() => _filter = v),
                    decoration: const InputDecoration(
                      hintText: 'Search playlists...',
                      prefixIcon: Icon(Icons.search_rounded, size: 20),
                    ),
                  ),
                ),

                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      // Built-in Favourites smart playlist card
                      if (_filter.isEmpty ||
                          'favourites'.contains(_filter.toLowerCase()))
                        InkWell(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const FavoriteSongsScreen(),
                            ),
                          ),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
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
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: gradient),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.favorite_rounded,
                                    color: Colors.white,
                                    size: 32,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Favourites',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '$favCount songs • Loved tracks',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.favorite_rounded,
                                  color: gradient.first,
                                ),
                              ],
                            ),
                          ),
                        ),

                      ...filtered.map((pl) => _PlaylistCard(playlist: pl)),
                    ],
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
        ),
      ),
    );
  }
}

class _PlaylistCard extends ConsumerWidget {
  final PlaylistModel playlist;

  const _PlaylistCard({required this.playlist});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final art = playlist.coverPath ??
        (playlist.previewArtworks.isNotEmpty
            ? playlist.previewArtworks.first
            : null);

    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlaylistDetailsScreen(playlist: playlist),
        ),
      ),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.sonora.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.sonora.borderColor),
        ),
        child: Row(
          children: [
            SonoraArtwork(
              artworkPath: art,
              size: 68,
              borderRadius: 14,
              fallbackIcon: Icons.queue_music_rounded,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${playlist.songCount} songs • ${playlist.formattedDuration}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: Icon(
                Icons.more_horiz_rounded,
                color: context.sonora.textSecondary,
              ),
              onSelected: (val) async {
                if (val == 'play') {
                  final songs = await PlaylistRepository.instance
                      .getPlaylistSongs(playlist.id);
                  if (songs.isNotEmpty) {
                    ref
                        .read(audioHandlerProvider)
                        .setQueueAndPlay(songs, initialIndex: 0);
                  }
                } else if (val == 'rename') {
                  await _renamePlaylist(context, ref);
                } else if (val == 'delete') {
                  await PlaylistRepository.instance.deletePlaylist(playlist.id);
                  ref.read(libraryControllerProvider).invalidateAll();
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'play', child: Text('Play')),
                PopupMenuItem(value: 'rename', child: Text('Rename')),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    'Delete',
                    style: TextStyle(color: SonoraColors.error),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _renamePlaylist(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(text: playlist.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Playlist'),
        content: TextField(controller: controller, autofocus: true),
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
    if (newName != null && newName.isNotEmpty) {
      await PlaylistRepository.instance.updatePlaylist(
        playlistId: playlist.id,
        name: newName,
      );
      ref.read(libraryControllerProvider).invalidateAll();
    }
  }
}