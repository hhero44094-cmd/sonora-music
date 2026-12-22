import 'dart:io';
import 'dart:ui';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/lyrics_model.dart';
import '../../../data/models/song_model.dart';
import '../../../data/repositories/library_repository.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/player_providers.dart';
import '../../widgets/artwork_widget.dart';
import '../../widgets/gradient_button.dart';
import 'queue_screen.dart';

class LyricsScreen extends ConsumerStatefulWidget {
  final SongModel song;

  const LyricsScreen({super.key, required this.song});

  @override
  ConsumerState<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends ConsumerState<LyricsScreen> {
  final ScrollController _scrollController = ScrollController();
  int _lastActiveIdx = -1;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  int _findActiveLineIndex(List<LyricLine> lines, Duration position) {
    var active = -1;
    for (var i = 0; i < lines.length; i++) {
      final ts = lines[i].timestamp;
      if (ts != null && position >= ts) {
        active = i;
      }
    }
    return active;
  }

  void _autoScrollTo(int index, int total) {
    if (!_scrollController.hasClients || index < 0 || index == _lastActiveIdx) {
      return;
    }
    _lastActiveIdx = index;
    final maxExtent = _scrollController.position.maxScrollExtent;
    final targetOffset =
        ((index / total.clamp(1, 9999)) * maxExtent - 90).clamp(0.0, maxExtent);
    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _editLyricsDialog(
    BuildContext context,
    SongModel song,
    String initialText,
  ) async {
    final controller = TextEditingController(text: initialText);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit / Paste Lyrics'),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: controller,
            maxLines: 12,
            decoration: const InputDecoration(
              hintText:
                  'Paste plain lyrics or LRC format:\n[00:12.40]First lyric line...',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true && controller.text.trim().isNotEmpty) {
      await LibraryRepository.instance
          .saveManualLyrics(song.id, controller.text);
      ref.invalidate(songLyricsProvider(song));
    }
  }

  Future<void> _importLrcFile(SongModel song) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['lrc', 'txt'],
    );
    if (result != null && result.files.single.path != null) {
      final text = await File(result.files.single.path!).readAsString();
      if (text.trim().isNotEmpty) {
        await LibraryRepository.instance.saveManualLyrics(song.id, text);
        ref.invalidate(songLyricsProvider(song));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final handler = ref.watch(audioHandlerProvider);
    final song =
        ref.watch(currentSongProvider).valueOrNull ?? widget.song;
    final isPlaying =
        ref.watch(isPlayingProvider).valueOrNull ?? handler.isPlaying;
    final position =
        ref.watch(positionProvider).valueOrNull ?? handler.currentPosition;
    final duration =
        ref.watch(durationProvider).valueOrNull ?? song.duration;
    final lyricsAsync = ref.watch(songLyricsProvider(song));
    final gradient = context.sonora.brandGradient;

    final hasArt = song.artworkPath != null &&
        song.artworkPath!.isNotEmpty &&
        File(song.artworkPath!).existsSync();

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (hasArt)
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: Image.file(File(song.artworkPath!), fit: BoxFit.cover),
            ),
          Container(
            color: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.86),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 30,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Text(
                        'LYRICS',
                        style: TextStyle(
                          color: context.sonora.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.6,
                        ),
                      ),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_horiz_rounded),
                        onSelected: (val) async {
                          if (val == 'edit') {
                            await _editLyricsDialog(
                              context,
                              song,
                              lyricsAsync.valueOrNull?.content ?? '',
                            );
                          } else if (val == 'import') {
                            await _importLrcFile(song);
                          } else if (val == 'delete') {
                            await LibraryRepository.instance
                                .deleteLyrics(song.id);
                            ref.invalidate(songLyricsProvider(song));
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Text('Add / Edit Lyrics'),
                          ),
                          PopupMenuItem(
                            value: 'import',
                            child: Text('Import .LRC / .TXT File'),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Clear Saved Lyrics'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Compact Song Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                  child: Row(
                    children: [
                      SonoraArtwork(
                        artworkPath: song.artworkPath,
                        size: 46,
                        borderRadius: 10,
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              song.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          song.isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: song.isFavorite
                              ? gradient.first
                              : context.sonora.textSecondary,
                        ),
                        onPressed: () => ref
                            .read(libraryControllerProvider)
                            .toggleFavorite(song.id),
                      ),
                    ],
                  ),
                ),

                // Lyrics Body
                Expanded(
                  child: lyricsAsync.when(
                    data: (lyrics) {
                      if (lyrics == null || lyrics.content.trim().isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.lyrics_outlined,
                                  size: 56,
                                  color: gradient.first,
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No lyrics stored for this track',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Paste lyrics manually or import a local .LRC synchronized file.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 20),
                                SonoraGradientButton(
                                  label: 'Add Lyrics',
                                  icon: Icons.edit_note_rounded,
                                  onPressed: () =>
                                      _editLyricsDialog(context, song, ''),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: () => _importLrcFile(song),
                                  icon: const Icon(Icons.upload_file_rounded),
                                  label: const Text('Import .LRC File'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      final lines = lyrics.parseLines();
                      final activeIdx = lyrics.isSynced
                          ? _findActiveLineIndex(lines, position)
                          : -1;
                      if (lyrics.isSynced && activeIdx >= 0) {
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => _autoScrollTo(activeIdx, lines.length),
                        );
                      }

                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 20,
                        ),
                        itemCount: lines.length,
                        itemBuilder: (_, i) {
                          final line = lines[i];
                          final isActive = i == activeIdx;
                          return GestureDetector(
                            onTap: line.timestamp != null
                                ? () => handler.seek(line.timestamp!)
                                : null,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              padding: isActive
                                  ? const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    )
                                  : const EdgeInsets.symmetric(vertical: 6),
                              decoration: isActive
                                  ? BoxDecoration(
                                      color: gradient.first.withOpacity(0.18),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: gradient.first.withOpacity(0.55),
                                      ),
                                    )
                                  : null,
                              child: Text(
                                line.text,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: isActive ? 19 : 15.5,
                                  fontWeight: isActive
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: isActive
                                      ? Colors.white
                                      : context.sonora.textSecondary,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('Error: $e')),
                  ),
                ),

                // Mini Transport Controls
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: duration.inMilliseconds > 0
                              ? (position.inMilliseconds /
                                      duration.inMilliseconds)
                                  .clamp(0.0, 1.0)
                              : 0,
                          minHeight: 3.5,
                          backgroundColor: context.sonora.borderColor,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(gradient.first),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_note_rounded),
                            onPressed: () => _editLyricsDialog(
                              context,
                              song,
                              lyricsAsync.valueOrNull?.content ?? '',
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.skip_previous_rounded,
                                size: 32),
                            onPressed: () => handler.skipToPrevious(),
                          ),
                          GestureDetector(
                            onTap: () =>
                                isPlaying ? handler.pause() : handler.play(),
                            child: Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(colors: gradient),
                              ),
                              child: Icon(
                                isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.skip_next_rounded, size: 32),
                            onPressed: () => handler.skipToNext(),
                          ),
                          IconButton(
                            icon: const Icon(Icons.queue_music_rounded),
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const QueueScreen(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}