import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/artwork_widget.dart';
import '../search/search_screen.dart';
import 'genre_details_screen.dart';

class GenresScreen extends ConsumerWidget {
  final bool embeddedInHub;

  const GenresScreen({super.key, this.embeddedInHub = false});

  static const List<List<Color>> _genrePalettes = [
    [Color(0xFF8B5CF6), Color(0xFFEC4899)],
    [Color(0xFFEF4444), Color(0xFFF97316)],
    [Color(0xFF2D9CFF), Color(0xFF6366F1)],
    [Color(0xFF06B6D4), Color(0xFF10B981)],
    [Color(0xFFF59E0B), Color(0xFFEA580C)],
    [Color(0xFF6366F1), Color(0xFF8B5CF6)],
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final genresAsync = ref.watch(allGenresProvider);

    final body = genresAsync.when(
      data: (genres) {
        if (genres.isEmpty) {
          return const Center(child: Text('No genres found'));
        }
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.4,
          ),
          itemCount: genres.length,
          itemBuilder: (_, i) {
            final genre = genres[i];
            final colors = _genrePalettes[i % _genrePalettes.length];

            return GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => GenreDetailsScreen(genre: genre),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (genre.artworkPath != null)
                      SonoraArtwork(
                        artworkPath: genre.artworkPath,
                        size: 200,
                        borderRadius: 0,
                      ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            colors.first.withOpacity(0.75),
                            colors.last.withOpacity(0.85),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            genre.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${genre.songCount} songs',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.88),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );

    if (embeddedInHub) return body;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Genres'),
            Text(
              '${genresAsync.valueOrNull?.length ?? 0} genres',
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
        ],
      ),
      body: body,
    );
  }
}