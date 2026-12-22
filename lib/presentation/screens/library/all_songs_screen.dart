import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/song_model.dart';
import '../../../data/repositories/library_repository.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/song_tile.dart';
import '../playlists/create_playlist_screen.dart';
import '../search/search_screen.dart';

class AllSongsScreen extends ConsumerStatefulWidget {
  final bool embeddedInHub;

  const AllSongsScreen({super.key, this.embeddedInHub = false});

  @override
  ConsumerState<AllSongsScreen> createState() => _AllSongsScreenState();
}

class _AllSongsScreenState extends ConsumerState<AllSongsScreen> {
  bool _selectionMode = false;
  final Set<int> _selectedIds = {};

  void _toggleSelection(SongModel song) {
    setState(() {
      if (_selectedIds.contains(song.id)) {
        _selectedIds.remove(song.id);
        if (_selectedIds.isEmpty) _selectionMode = false;
      } else {
        _selectedIds.add(song.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final songsAsync = ref.watch(allSongsProvider);
    final sort = ref.watch(songSortProvider);
    final handler = ref.read(audioHandlerProvider);
    final gradient = context.sonora.brandGradient;

    final body = songsAsync.when(
      data: (songs) {
        return Column(
          children: [
            // Sort Chips Bar
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                children: [
                  _SortChip(
                    label: 'All',
                    selected: sort == SongSortOption.dateAdded,
                    onTap: () => ref.read(songSortProvider.notifier).state =
                        SongSortOption.dateAdded,
                  ),
                  _SortChip(
                    label: 'A-Z',
                    selected: sort == SongSortOption.titleAz,
                    onTap: () => ref.read(songSortProvider.notifier).state =
                        SongSortOption.titleAz,
                  ),
                  _SortChip(
                    label: 'Recent',
                    selected: sort == SongSortOption.dateAdded,
                    onTap: () => ref.read(songSortProvider.notifier).state =
                        SongSortOption.dateAdded,
                  ),
                  _SortChip(
                    label: 'Most Played',
                    selected: sort == SongSortOption.mostPlayed,
                    onTap: () => ref.read(songSortProvider.notifier).state =
                        SongSortOption.mostPlayed,
                  ),
                  _SortChip(
                    label: 'Artist',
                    selected: sort == SongSortOption.artist,
                    onTap: () => ref.read(songSortProvider.notifier).state =
                        SongSortOption.artist,
                  ),
                  _SortChip(
                    label: 'Duration',
                    selected: sort == SongSortOption.duration,
                    onTap: () => ref.read(songSortProvider.notifier).state =
                        SongSortOption.duration,
                  ),
                ],
              ),
            ),

            // Multi-select action banner
            if (_selectionMode)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: context.sonora.surfaceColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: gradient.first.withOpacity(0.5)),
                ),
                child: Row(
                  children: [
                    Text(
                      '${_selectedIds.length} selected',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Play Selected',
                      icon: const Icon(Icons.play_arrow_rounded),
                      onPressed: () {
                        final selected = songs
                            .where((s) => _selectedIds.contains(s.id))
                            .toList();
                        if (selected.isNotEmpty) {
                          handler.setQueueAndPlay(selected, initialIndex: 0);
                        }
                        setState(() {
                          _selectionMode = false;
                          _selectedIds.clear();
                        });
                      },
                    ),
                    IconButton(
                      tooltip: 'Add to Queue',
                      icon: const Icon(Icons.queue_music_rounded),
                      onPressed: () async {
                        final selected = songs
                            .where((s) => _selectedIds.contains(s.id))
                            .toList();
                        for (final s in selected) {
                          await handler.addToQueue(s);
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Added ${selected.length} songs to queue',
                              ),
                            ),
                          );
                        }
                        setState(() {
                          _selectionMode = false;
                          _selectedIds.clear();
                        });
                      },
                    ),
                    IconButton(
                      tooltip: 'Create Playlist',
                      icon: const Icon(Icons.playlist_add_rounded),
                      onPressed: () {
                        final ids = _selectedIds.toList();
                        setState(() {
                          _selectionMode = false;
                          _selectedIds.clear();
                        });
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                CreatePlaylistScreen(initialSongIds: ids),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      tooltip: 'Cancel',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        setState(() {
                          _selectionMode = false;
                          _selectedIds.clear();
                        });
                      },
                    ),
                  ],
                ),
              ),

            if (songs.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.music_off_rounded,
                        size: 56,
                        color: context.sonora.textSecondary,
                      ),
                      const SizedBox(height: 12),
                      const Text('No local songs found'),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => ref
                            .read(libraryControllerProvider)
                            .rescanLibrary(),
                        icon: const Icon(Icons.sync_rounded),
                        label: const Text('Scan Device'),
                      ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(8, 2, 8, 20),
                  itemCount: songs.length,
                  itemBuilder: (_, i) {
                    final song = songs[i];
                    return SongTile(
                      song: song,
                      isSelectionMode: _selectionMode,
                      isSelected: _selectedIds.contains(song.id),
                      onLongPress: () {
                        setState(() {
                          _selectionMode = true;
                          _selectedIds.add(song.id);
                        });
                      },
                      onTap: () {
                        if (_selectionMode) {
                          _toggleSelection(song);
                        } else {
                          handler.setQueueAndPlay(songs, initialIndex: i);
                        }
                      },
                    );
                  },
                ),
              ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading songs: $e')),
    );

    if (widget.embeddedInHub) return body;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('All Songs'),
            Text(
              '${songsAsync.valueOrNull?.length ?? 0} songs',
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
          IconButton(
            tooltip: 'Select Multiple',
            icon: Icon(
              _selectionMode
                  ? Icons.checklist_rtl_rounded
                  : Icons.checklist_rounded,
            ),
            onPressed: () {
              setState(() {
                _selectionMode = !_selectionMode;
                if (!_selectionMode) _selectedIds.clear();
              });
            },
          ),
        ],
      ),
      body: body,
    );
  }
}

class _SortChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SortChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final gradient = context.sonora.brandGradient;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            gradient: selected ? LinearGradient(colors: gradient) : null,
            color: selected ? null : context.sonora.surfaceColor,
            borderRadius: BorderRadius.circular(18),
            border: selected
                ? null
                : Border.all(color: context.sonora.borderColor),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected
                    ? Colors.white
                    : context.sonora.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}