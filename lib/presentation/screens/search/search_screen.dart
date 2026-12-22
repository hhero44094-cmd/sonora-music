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
import '../../widgets/song_tile.dart';
import '../library/album_details_screen.dart';
import '../library/albums_screen.dart';
import '../library/all_songs_screen.dart';
import '../library/artist_details_screen.dart';
import '../library/artists_screen.dart';
import '../library/folders_screen.dart';
import '../library/genres_screen.dart';
import '../playlists/playlists_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  String _filterTab = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(searchQueryProvider.notifier).state = '';
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _applyQuery(String q, {bool saveToHistory = false}) async {
    _controller.text = q;
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: q.length),
    );
    ref.read(searchQueryProvider.notifier).state = q;
    if (saveToHistory && q.trim().isNotEmpty) {
      await LibraryRepository.instance.saveSearchQuery(q.trim());
      ref.invalidate(searchHistoryProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider);
    final historyAsync = ref.watch(searchHistoryProvider);
    final resultsAsync = ref.watch(searchResultsProvider);
    final mostPlayed = ref.watch(mostPlayedProvider).valueOrNull ?? [];
    final allAlbums = ref.watch(allAlbumsProvider).valueOrNull ?? [];
    final allArtists = ref.watch(allArtistsProvider).valueOrNull ?? [];
    final allPlaylists = ref.watch(playlistsProvider).valueOrNull ?? [];
    final handler = ref.read(audioHandlerProvider);
    final gradient = context.sonora.brandGradient;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (v) => ref.read(searchQueryProvider.notifier).state = v,
            onSubmitted: (v) => _applyQuery(v, saveToHistory: true),
            decoration: InputDecoration(
              hintText: 'Search songs, artists, albums, folders...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => _applyQuery(''),
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
      ),
      body: query.trim().isEmpty
          ? _buildDiscoveryState(
              context,
              historyAsync.valueOrNull ?? [],
              mostPlayed,
              gradient,
            )
          : _buildResultsState(
              context,
              query,
              resultsAsync.valueOrNull ?? [],
              allAlbums,
              allArtists,
              allPlaylists.length,
              handler,
              gradient,
            ),
    );
  }

  Widget _buildDiscoveryState(
    BuildContext context,
    List<String> history,
    List<SongModel> trending,
    List<Color> gradient,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
      children: [
        if (history.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Searches',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              TextButton(
                onPressed: () async {
                  await LibraryRepository.instance.clearSearchHistory();
                  ref.invalidate(searchHistoryProvider);
                },
                child: const Text('Clear All'),
              ),
            ],
          ),
          ...history.map(
            (q) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.history_rounded,
                color: context.sonora.textSecondary,
                size: 20,
              ),
              title: Text(q),
              trailing: IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () async {
                  await LibraryRepository.instance.deleteSearchQuery(q);
                  ref.invalidate(searchHistoryProvider);
                },
              ),
              onTap: () => _applyQuery(q, saveToHistory: true),
            ),
          ),
          const SizedBox(height: 16),
        ],

        if (trending.isNotEmpty) ...[
          Text(
            'Trending in Your Library',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: trending.take(6).map((s) {
              return ActionChip(
                avatar: Icon(
                  Icons.local_fire_department_rounded,
                  color: gradient.first,
                  size: 16,
                ),
                label: Text(s.title),
                onPressed: () => _applyQuery(s.title, saveToHistory: true),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
        ],

        Text(
          'Browse Categories',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.05,
          children: [
            _CategoryTile(
              icon: Icons.music_note_rounded,
              label: 'Songs',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AllSongsScreen()),
              ),
            ),
            _CategoryTile(
              icon: Icons.album_rounded,
              label: 'Albums',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AlbumsScreen()),
              ),
            ),
            _CategoryTile(
              icon: Icons.person_rounded,
              label: 'Artists',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ArtistsScreen()),
              ),
            ),
            _CategoryTile(
              icon: Icons.queue_music_rounded,
              label: 'Playlists',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PlaylistsScreen()),
              ),
            ),
            _CategoryTile(
              icon: Icons.graphic_eq_rounded,
              label: 'Genres',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GenresScreen()),
              ),
            ),
            _CategoryTile(
              icon: Icons.folder_rounded,
              label: 'Folders',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FoldersScreen()),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildResultsState(
    BuildContext context,
    String query,
    List<SongModel> songs,
    List<AlbumModel> allAlbums,
    List<ArtistModel> allArtists,
    int playlistCount,
    dynamic handler,
    List<Color> gradient,
  ) {
    final qLower = query.toLowerCase();
    final matchingAlbums = allAlbums
        .where(
          (a) =>
              a.title.toLowerCase().contains(qLower) ||
              a.artist.toLowerCase().contains(qLower),
        )
        .toList();
    final matchingArtists =
        allArtists.where((a) => a.name.toLowerCase().contains(qLower)).toList();

    return Column(
      children: [
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            children: ['All', 'Songs', 'Albums', 'Artists'].map((tab) {
              final selected = _filterTab == tab;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(tab),
                  selected: selected,
                  onSelected: (_) => setState(() => _filterTab = tab),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: (songs.isEmpty &&
                  matchingAlbums.isEmpty &&
                  matchingArtists.isEmpty)
              ? const Center(child: Text('No matching tracks found'))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                  children: [
                    // Top Result
                    if (_filterTab == 'All' && songs.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          'Top Result',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () {
                          LibraryRepository.instance.saveSearchQuery(query);
                          handler.setQueueAndPlay(songs, initialIndex: 0);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: context.sonora.surfaceColor,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: gradient.first.withOpacity(0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              SonoraArtwork(
                                artworkPath: songs.first.artworkPath,
                                size: 64,
                                borderRadius: 12,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      songs.first.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${songs.first.artist} • ${songs.first.album}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      songs.first.formattedDuration,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              CircleAvatar(
                                backgroundColor: gradient.first,
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    if ((_filterTab == 'All' || _filterTab == 'Songs') &&
                        songs.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          'Songs',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      ...List.generate(
                        songs.length,
                        (i) => SongTile(
                          song: songs[i],
                          onTap: () {
                            LibraryRepository.instance.saveSearchQuery(query);
                            handler.setQueueAndPlay(songs, initialIndex: i);
                          },
                        ),
                      ),
                    ],

                    if ((_filterTab == 'All' || _filterTab == 'Albums') &&
                        matchingAlbums.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(6, 14, 6, 8),
                        child: Text(
                          'Albums',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      ...matchingAlbums.map(
                        (alb) => ListTile(
                          leading: SonoraArtwork(
                            artworkPath: alb.artworkPath,
                            size: 48,
                          ),
                          title: Text(alb.title),
                          subtitle: Text('${alb.artist} • ${alb.songCount} songs'),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AlbumDetailsScreen(album: alb),
                            ),
                          ),
                        ),
                      ),
                    ],

                    if ((_filterTab == 'All' || _filterTab == 'Artists') &&
                        matchingArtists.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(6, 14, 6, 8),
                        child: Text(
                          'Artists',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      ...matchingArtists.map(
                        (art) => ListTile(
                          leading: SonoraArtwork(
                            artworkPath: art.artworkPath,
                            size: 48,
                            isCircle: true,
                          ),
                          title: Text(art.name),
                          subtitle: Text(
                            '${art.albumCount} Albums • ${art.songCount} Songs',
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ArtistDetailsScreen(artist: art),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = context.sonora.brandGradient.first;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: context.sonora.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.sonora.borderColor),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: accent, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}