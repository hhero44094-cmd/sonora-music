import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/song_model.dart';
import '../../data/repositories/library_repository.dart';
import '../../data/repositories/playlist_repository.dart';
import '../../providers/app_providers.dart';
import '../../providers/library_providers.dart';
import '../screens/playlists/create_playlist_screen.dart';
import '../screens/song_info/song_info_screen.dart';
import 'artwork_widget.dart';

class SongOptionsSheet extends ConsumerWidget {
  final SongModel song;
  final VoidCallback? onRemovedFromList;

  const SongOptionsSheet({
    super.key,
    required this.song,
    this.onRemovedFromList,
  });

  static Future<void> show(
    BuildContext context,
    SongModel song, {
    VoidCallback? onRemovedFromList,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => SongOptionsSheet(
        song: song,
        onRemovedFromList: onRemovedFromList,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final handler = ref.read(audioHandlerProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.sonora.borderColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                SonoraArtwork(
                  artworkPath: song.artworkPath,
                  size: 52,
                  borderRadius: 12,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${song.artist} • ${song.album}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: context.sonora.borderColor, height: 1),
            const SizedBox(height: 6),
            _option(
              context,
              icon: Icons.playlist_play_rounded,
              label: 'Play Next',
              onTap: () async {
                Navigator.pop(context);
                await handler.playNext(song);
                if (context.mounted) {
                  _snack(context, 'Added "${song.title}" to play next');
                }
              },
            ),
            _option(
              context,
              icon: Icons.queue_music_rounded,
              label: 'Add to Queue',
              onTap: () async {
                Navigator.pop(context);
                await handler.addToQueue(song);
                if (context.mounted) {
                  _snack(context, 'Added "${song.title}" to queue');
                }
              },
            ),
            _option(
              context,
              icon: song.isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              label: song.isFavorite
                  ? 'Remove from Favourites'
                  : 'Add to Favourites',
              onTap: () async {
                Navigator.pop(context);
                final fav = await ref
                    .read(libraryControllerProvider)
                    .toggleFavorite(song.id);
                if (context.mounted) {
                  _snack(
                    context,
                    fav ? 'Added to favourites' : 'Removed from favourites',
                  );
                }
              },
            ),
            _option(
              context,
              icon: Icons.playlist_add_rounded,
              label: 'Add to Playlist',
              onTap: () async {
                Navigator.pop(context);
                await _showPlaylistPicker(context, ref, song);
              },
            ),
            _option(
              context,
              icon: Icons.info_outline_rounded,
              label: 'Song Info & Edit Tags',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SongInfoScreen(song: song),
                  ),
                );
              },
            ),
            _option(
              context,
              icon: Icons.drive_file_rename_outline_rounded,
              label: 'Rename Audio File',
              onTap: () async {
                Navigator.pop(context);
                await _showRenameDialog(context, ref, song);
              },
            ),
            _option(
              context,
              icon: Icons.share_rounded,
              label: 'Share Audio File',
              onTap: () async {
                Navigator.pop(context);
                await Share.shareXFiles(
                  [XFile(song.filePath)],
                  text: '${song.title} - ${song.artist}',
                );
              },
            ),
            _option(
              context,
              icon: Icons.visibility_off_outlined,
              label: 'Remove from Library',
              onTap: () async {
                Navigator.pop(context);
                await LibraryRepository.instance
                    .removeSongFromLibraryOnly(song.id);
                ref.read(libraryControllerProvider).invalidateAll();
                onRemovedFromList?.call();
                if (context.mounted) {
                  _snack(context, 'Removed from library (file kept on device)');
                }
              },
            ),
            _option(
              context,
              icon: Icons.delete_outline_rounded,
              label: 'Delete from Device',
              isDestructive: true,
              onTap: () async {
                Navigator.pop(context);
                await _confirmDelete(context, ref, song);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _option(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final color = isDestructive
        ? SonoraColors.error
        : Theme.of(context).colorScheme.onSurface;
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
      leading: Icon(icon, color: color, size: 22),
      title: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }

  static Future<void> _showPlaylistPicker(
    BuildContext context,
    WidgetRef ref,
    SongModel song,
  ) async {
    final playlists = await PlaylistRepository.instance.getAllPlaylists();
    if (!context.mounted) return;

    await showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Add to Playlist',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CreatePlaylistScreen(
                            initialSongIds: [song.id],
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('New'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (playlists.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: Text('No playlists yet. Create one!')),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: playlists.length,
                    itemBuilder: (_, i) {
                      final pl = playlists[i];
                      return ListTile(
                        leading: SonoraArtwork(
                          artworkPath: pl.coverPath ??
                              (pl.previewArtworks.isNotEmpty
                                  ? pl.previewArtworks.first
                                  : null),
                          size: 44,
                        ),
                        title: Text(pl.name),
                        subtitle: Text('${pl.songCount} songs'),
                        onTap: () async {
                          await PlaylistRepository.instance
                              .addSongToPlaylist(pl.id, song.id);
                          ref.read(libraryControllerProvider).invalidateAll();
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            _snack(context, 'Added to ${pl.name}');
                          }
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

  static Future<void> _showRenameDialog(
    BuildContext context,
    WidgetRef ref,
    SongModel song,
  ) async {
    final fileName = song.filePath.split('/').last;
    final dotIdx = fileName.lastIndexOf('.');
    final baseName = dotIdx > 0 ? fileName.substring(0, dotIdx) : fileName;
    final controller = TextEditingController(text: baseName);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Audio File'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'New file name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Rename'),
          ),
        ],
      ),
    );

    if (confirmed == true && controller.text.trim().isNotEmpty) {
      final res = await LibraryRepository.instance.renameSongFile(
        song: song,
        newName: controller.text.trim(),
      );
      if (res.success && res.updatedSong != null) {
        ref.read(audioHandlerProvider).updateSongInQueue(res.updatedSong!);
        ref.read(libraryControllerProvider).invalidateAll();
      }
      if (context.mounted) {
        _snack(context, res.message);
      }
    }
  }

  static Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    SongModel song,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Audio File?'),
        content: Text(
          'This will permanently delete "${song.title}" from your device storage. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: SonoraColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final ok = await LibraryRepository.instance.deleteSongFromDevice(song);
      ref.read(libraryControllerProvider).invalidateAll();
      if (context.mounted) {
        _snack(
          context,
          ok ? 'Deleted "${song.title}"' : 'Could not delete file',
        );
      }
    }
  }

  static void _snack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}