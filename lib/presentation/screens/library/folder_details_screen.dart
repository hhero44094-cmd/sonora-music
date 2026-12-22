import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/folder_model.dart';
import '../../../data/models/song_model.dart';
import '../../../data/repositories/library_repository.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/song_tile.dart';

class FolderDetailsScreen extends ConsumerStatefulWidget {
  final FolderModel folder;

  const FolderDetailsScreen({super.key, required this.folder});

  @override
  ConsumerState<FolderDetailsScreen> createState() =>
      _FolderDetailsScreenState();
}

class _FolderDetailsScreenState extends ConsumerState<FolderDetailsScreen> {
  String _sortMode = 'A-Z';

  List<SongModel> _applySort(List<SongModel> songs) {
    final copy = List<SongModel>.from(songs);
    if (_sortMode == 'A-Z') {
      copy.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
    } else if (_sortMode == 'Size') {
      copy.sort((a, b) => b.fileSize.compareTo(a.fileSize));
    } else {
      copy.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    }
    return copy;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(libraryRefreshTickProvider);
    final handler = ref.read(audioHandlerProvider);
    final gradient = context.sonora.brandGradient;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.folder.folderName),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded),
            onSelected: (val) => setState(() => _sortMode = val),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'A-Z', child: Text('Sort: A-Z')),
              PopupMenuItem(value: 'Recent', child: Text('Sort: Recent')),
              PopupMenuItem(value: 'Size', child: Text('Sort: File Size')),
            ],
          ),
        ],
      ),
      body: FutureBuilder<List<SongModel>>(
        future:
            LibraryRepository.instance.getSongsByFolder(widget.folder.folderPath),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final songs = _applySort(snapshot.data ?? []);

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Sorted: $_sortMode',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.sonora.surfaceColor,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: context.sonora.borderColor),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: gradient.first.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.folder_rounded,
                                color: gradient.first,
                                size: 30,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.folder.folderName,
                                    style:
                                        Theme.of(context).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${songs.length} files • ${widget.folder.formattedSize}',
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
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
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 28),
                sliver: SliverList.builder(
                  itemCount: songs.length,
                  itemBuilder: (_, i) => SongTile(
                    song: songs[i],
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