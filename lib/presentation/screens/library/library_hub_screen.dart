import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/library_repository.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../search/search_screen.dart';
import 'albums_screen.dart';
import 'all_songs_screen.dart';
import 'artists_screen.dart';
import 'favorite_songs_screen.dart';
import 'folders_screen.dart';
import 'genres_screen.dart';
import 'most_played_screen.dart';
import 'recently_added_screen.dart';
import 'recently_played_screen.dart';

class LibraryHubScreen extends ConsumerWidget {
  const LibraryHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gradient = context.sonora.brandGradient;
    final allSongsCount = ref.watch(allSongsProvider).valueOrNull?.length ?? 0;

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Library'),
              Text(
                '$allSongsCount offline tracks',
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
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (val) async {
                switch (val) {
                  case 'recent_played':
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const RecentlyPlayedScreen(),
                      ),
                    );
                    break;
                  case 'recent_added':
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const RecentlyAddedScreen(),
                      ),
                    );
                    break;
                  case 'favorites':
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const FavoriteSongsScreen(),
                      ),
                    );
                    break;
                  case 'most_played':
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MostPlayedScreen(),
                      ),
                    );
                    break;
                  case 'duplicates':
                    _showDuplicatesDialog(context, ref);
                    break;
                  case 'rescan':
                    final cnt = await ref
                        .read(libraryControllerProvider)
                        .rescanLibrary();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Rescanned $cnt songs')),
                      );
                    }
                    break;
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'recent_played',
                  child: Text('Recently Played'),
                ),
                PopupMenuItem(
                  value: 'recent_added',
                  child: Text('Recently Added'),
                ),
                PopupMenuItem(
                  value: 'favorites',
                  child: Text('Favorite Songs'),
                ),
                PopupMenuItem(
                  value: 'most_played',
                  child: Text('Most Played Charts'),
                ),
                PopupMenuDivider(),
                PopupMenuItem(
                  value: 'duplicates',
                  child: Text('Find Duplicate Songs'),
                ),
                PopupMenuItem(
                  value: 'rescan',
                  child: Text('Rescan Device Library'),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: gradient.first,
            indicatorWeight: 3,
            labelColor: gradient.first,
            unselectedLabelColor: context.sonora.textSecondary,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
            tabs: const [
              Tab(text: 'Songs'),
              Tab(text: 'Albums'),
              Tab(text: 'Artists'),
              Tab(text: 'Genres'),
              Tab(text: 'Folders'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            AllSongsScreen(embeddedInHub: true),
            AlbumsScreen(embeddedInHub: true),
            ArtistsScreen(embeddedInHub: true),
            GenresScreen(embeddedInHub: true),
            FoldersScreen(embeddedInHub: true),
          ],
        ),
      ),
    );
  }

  Future<void> _showDuplicatesDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final groups = await LibraryRepository.instance.findDuplicateSongs();
    if (!context.mounted) return;
    final handler = ref.read(audioHandlerProvider);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Duplicate Detection',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                groups.isEmpty
                    ? 'No duplicate songs detected in your library.'
                    : '${groups.length} duplicate track groups found.',
                style: Theme.of(ctx).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              if (groups.isNotEmpty)
                SizedBox(
                  height: 320,
                  child: ListView.builder(
                    itemCount: groups.length,
                    itemBuilder: (_, gi) {
                      final group = groups[gi];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(14, 10, 14, 4),
                              child: Text(
                                '${group.first.title} • ${group.first.artist}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            ...group.map(
                              (song) => ListTile(
                                dense: true,
                                title: Text(
                                  song.filePath,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                subtitle: Text(
                                  '${song.format} • ${song.formattedSize}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.play_arrow_rounded,
                                        size: 20,
                                      ),
                                      onPressed: () => handler.setQueueAndPlay(
                                        [song],
                                        initialIndex: 0,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: SonoraColors.error,
                                        size: 20,
                                      ),
                                      onPressed: () async {
                                        await LibraryRepository.instance
                                            .deleteSongFromDevice(song);
                                        ref
                                            .read(libraryControllerProvider)
                                            .invalidateAll();
                                        if (ctx.mounted) Navigator.pop(ctx);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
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