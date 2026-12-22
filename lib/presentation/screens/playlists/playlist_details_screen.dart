import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/playlist_model.dart';
import '../../../data/models/song_model.dart';
import '../../../data/repositories/playlist_repository.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/artwork_widget.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/song_tile.dart';

class PlaylistDetailsScreen extends ConsumerWidget {
  final PlaylistModel playlist;

  const PlaylistDetailsScreen({super.key, required this.playlist});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songsAsync = ref.watch(playlistSongsProvider(playlist.id));
    final allSongs = ref.watch(allSongsProvider).valueOrNull ?? [];
    final handler = ref.read(audioHandlerProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSongsSheet(
          context,
          ref,
          allSongs,
          songsAsync.valueOrNull ?? [],
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Songs'),
      ),
      body: songsAsync.when(
        data: (songs) {
          final art = playlist.coverPath ??
              (songs.isNotEmpty ? songs.first.artworkPath : null);
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 260,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      SonoraArtwork(
                        artworkPath: art,
                        size: 380,
                        borderRadius: 0,
                        fallbackIcon: Icons.queue_music_rounded,
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.3),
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
                      Text(
                        playlist.name,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      if (playlist.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          playlist.description,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        '${songs.length} Songs • ${playlist.formattedDuration}',
                        style: Theme.of(context).textTheme.bodySmall,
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
              if (songs.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(36),
                    child: Center(
                      child: Text('No songs in this playlist yet.'),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 88),
                  sliver: SliverReorderableList(
                    itemCount: songs.length,
                    onReorder: (oldIndex, newIndex) async {
                      final updated = List<SongModel>.from(songs);
                      var target = newIndex;
                      if (oldIndex < target) target -= 1;
                      final item = updated.removeAt(oldIndex);
                      updated.insert(target, item);
                      await PlaylistRepository.instance
                          .reorderPlaylistSongs(playlist.id, updated);
                      ref.read(libraryControllerProvider).invalidateAll();
                    },
                    itemBuilder: (_, i) {
                      final song = songs[i];
                      return Material(
                        key: ValueKey('pl_${playlist.id}_${song.id}'),
                        color: Colors.transparent,
                        child: SongTile(
                          song: song,
                          onTap: () =>
                              handler.setQueueAndPlay(songs, initialIndex: i),
                          trailingWidget: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Remove from playlist',
                                icon: Icon(
                                  Icons.remove_circle_outline_rounded,
                                  size: 19,
                                  color: context.sonora.textSecondary,
                                ),
                                onPressed: () async {
                                  await PlaylistRepository.instance
                                      .removeSongFromPlaylist(
                                    playlist.id,
                                    song.id,
                                  );
                                  ref
                                      .read(libraryControllerProvider)
                                      .invalidateAll();
                                },
                              ),
                              ReorderableDragStartListener(
                                index: i,
                                child: Icon(
                                  Icons.drag_handle_rounded,
                                  color: context.sonora.textSecondary,
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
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

  Future<void> _showAddSongsSheet(
    BuildContext context,
    WidgetRef ref,
    List<SongModel> allSongs,
    List<SongModel> existingSongs,
  ) async {
    final existingIds = existingSongs.map((s) => s.id).toSet();
    final candidates =
        allSongs.where((s) => !existingIds.contains(s.id)).toList();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.65,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Add Songs to ${playlist.name}',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
              ),
              Expanded(
                child: candidates.isEmpty
                    ? const Center(child: Text('All library songs are already added'))
                    : ListView.builder(
                        itemCount: candidates.length,
                        itemBuilder: (_, i) {
                          final song = candidates[i];
                          return ListTile(
                            leading: SonoraArtwork(
                              artworkPath: song.artworkPath,
                              size: 42,
                            ),
                            title: Text(song.title, maxLines: 1),
                            subtitle: Text(song.artist, maxLines: 1),
                            trailing: const Icon(Icons.add_circle_outline),
                            onTap: () async {
                              await PlaylistRepository.instance
                                  .addSongToPlaylist(playlist.id, song.id);
                              ref
                                  .read(libraryControllerProvider)
                                  .invalidateAll();
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}