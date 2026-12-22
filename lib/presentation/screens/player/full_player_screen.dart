import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/artist_model.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../../providers/player_providers.dart';
import '../../../services/sonora_audio_handler.dart';
import '../../widgets/artwork_widget.dart';
import '../../widgets/song_options_sheet.dart';
import '../audio/equalizer_screen.dart';
import '../library/artist_details_screen.dart';
import '../tools/sleep_timer_screen.dart';
import 'lyrics_screen.dart';
import 'queue_screen.dart';

class FullPlayerScreen extends ConsumerStatefulWidget {
  const FullPlayerScreen({super.key});

  @override
  ConsumerState<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends ConsumerState<FullPlayerScreen> {
  double? _dragSeekMs;

  String _formatDuration(Duration d) {
    final totalSecs = d.inSeconds.clamp(0, 359999);
    final mins = totalSecs ~/ 60;
    final secs = totalSecs % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final handler = ref.watch(audioHandlerProvider);
    final song =
        ref.watch(currentSongProvider).valueOrNull ?? handler.currentSong;

    if (song == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('No track playing')),
      );
    }

    final isPlaying =
        ref.watch(isPlayingProvider).valueOrNull ?? handler.isPlaying;
    final position =
        ref.watch(positionProvider).valueOrNull ?? handler.currentPosition;
    final duration =
        ref.watch(durationProvider).valueOrNull ?? song.duration;
    final sleepState =
        ref.watch(sleepTimerProvider).valueOrNull ?? handler.sleepTimerState;
    final gradient = context.sonora.brandGradient;
    final useBlur = context.sonora.albumArtBlur;

    final maxMs =
        duration.inMilliseconds > 0 ? duration.inMilliseconds.toDouble() : 1.0;
    final sliderValue =
        (_dragSeekMs ?? position.inMilliseconds.toDouble()).clamp(0.0, maxMs);
    final displayPos = Duration(milliseconds: sliderValue.round());
    final remaining = duration - displayPos;

    final hasArtFile = song.artworkPath != null &&
        song.artworkPath!.isNotEmpty &&
        File(song.artworkPath!).existsSync();

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Blurred Album Artwork Ambient Backdrop
          if (useBlur && hasArtFile)
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 55, sigmaY: 55),
              child: Image.file(
                File(song.artworkPath!),
                fit: BoxFit.cover,
              ),
            ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Theme.of(context).scaffoldBackgroundColor.withOpacity(0.76),
                  Theme.of(context).scaffoldBackgroundColor.withOpacity(0.92),
                  Theme.of(context).scaffoldBackgroundColor,
                ],
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(
                children: [
                  // Top Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 30,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Column(
                        children: [
                          Text(
                            'NOW PLAYING',
                            style: TextStyle(
                              color: context.sonora.textSecondary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.6,
                            ),
                          ),
                          if (sleepState.isActive)
                            Text(
                              sleepState.stopAfterCurrentSong
                                  ? 'Sleep: End of song'
                                  : 'Sleep: ${_formatDuration(sleepState.remaining)}',
                              style: TextStyle(
                                color: gradient.first,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'More Options',
                            icon: const Icon(Icons.more_horiz_rounded),
                            onPressed: () => SongOptionsSheet.show(context, song),
                          ),
                          IconButton(
                            tooltip: 'Equalizer',
                            icon: const Icon(Icons.tune_rounded, size: 22),
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const EqualizerScreen(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const Spacer(),

                  // Large Rounded Album Artwork
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: gradient.first.withOpacity(0.24),
                          blurRadius: 36,
                          offset: const Offset(0, 14),
                        ),
                        BoxShadow(
                          color: Colors.black.withOpacity(0.55),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: SonoraArtwork(
                      artworkPath: song.artworkPath,
                      size: MediaQuery.of(context).size.width * 0.78,
                      borderRadius: 24,
                    ),
                  ),

                  const Spacer(),

                  // Title, Artist, Favorite Heart
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(fontSize: 22),
                            ),
                            const SizedBox(height: 4),
                            GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ArtistDetailsScreen(
                                    artist: ArtistModel(
                                      id: song.artistId,
                                      name: song.artist,
                                      artworkPath: song.artworkPath,
                                    ),
                                  ),
                                ),
                              ),
                              child: Text(
                                song.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: context.sonora.textSecondary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              song.album,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: context.sonora.textSecondary
                                    .withOpacity(0.75),
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: Icon(
                          song.isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: song.isFavorite
                              ? gradient.first
                              : context.sonora.textSecondary,
                          size: 28,
                        ),
                        onPressed: () => ref
                            .read(libraryControllerProvider)
                            .toggleFavorite(song.id),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Progress Slider
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4.5,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 15,
                      ),
                      activeTrackColor: gradient.first,
                      inactiveTrackColor: Colors.white.withOpacity(0.16),
                      thumbColor: Colors.white,
                    ),
                    child: Slider(
                      value: sliderValue,
                      min: 0,
                      max: maxMs,
                      onChanged: (v) {
                        setState(() => _dragSeekMs = v);
                      },
                      onChangeEnd: (v) async {
                        await handler.seek(Duration(milliseconds: v.round()));
                        if (mounted) {
                          setState(() => _dragSeekMs = null);
                        }
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _formatDuration(displayPos),
                          style: TextStyle(
                            color: context.sonora.textSecondary,
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          '-${_formatDuration(remaining.isNegative ? Duration.zero : remaining)}',
                          style: TextStyle(
                            color: context.sonora.textSecondary,
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Transport Controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        tooltip: 'Shuffle',
                        icon: Icon(
                          Icons.shuffle_rounded,
                          color: handler.shuffleEnabled
                              ? gradient.first
                              : context.sonora.textSecondary,
                          size: 24,
                        ),
                        onPressed: () async {
                          await handler.toggleShuffle();
                          setState(() {});
                        },
                      ),
                      IconButton(
                        tooltip: 'Previous',
                        icon: const Icon(Icons.skip_previous_rounded, size: 38),
                        onPressed: () => handler.skipToPrevious(),
                      ),
                      GestureDetector(
                        onTap: () =>
                            isPlaying ? handler.pause() : handler.play(),
                        child: Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: gradient,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: gradient.first.withOpacity(0.45),
                                blurRadius: 22,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 38,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next',
                        icon: const Icon(Icons.skip_next_rounded, size: 38),
                        onPressed: () => handler.skipToNext(),
                      ),
                      IconButton(
                        tooltip: 'Repeat',
                        icon: Icon(
                          handler.repeatMode == SonoraRepeatMode.one
                              ? Icons.repeat_one_rounded
                              : Icons.repeat_rounded,
                          color: handler.repeatMode != SonoraRepeatMode.off
                              ? gradient.first
                              : context.sonora.textSecondary,
                          size: 24,
                        ),
                        onPressed: () async {
                          await handler.cycleRepeatMode();
                          setState(() {});
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  // Bottom Action Strip (Lyrics, Queue, Sleep Timer, Speed/Share)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _BottomUtilityButton(
                        icon: Icons.lyrics_outlined,
                        label: 'Lyrics',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LyricsScreen(song: song),
                          ),
                        ),
                      ),
                      _BottomUtilityButton(
                        icon: Icons.queue_music_rounded,
                        label: 'Queue',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const QueueScreen(),
                          ),
                        ),
                      ),
                      _BottomUtilityButton(
                        icon: Icons.bedtime_outlined,
                        label: 'Timer',
                        active: sleepState.isActive,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SleepTimerScreen(),
                          ),
                        ),
                      ),
                      _BottomUtilityButton(
                        icon: Icons.speed_rounded,
                        label: '${handler.playbackSpeed}x',
                        active: handler.playbackSpeed != 1.0,
                        onTap: () => _showSpeedPicker(context, handler),
                      ),
                      _BottomUtilityButton(
                        icon: Icons.share_outlined,
                        label: 'Share',
                        onTap: () => Share.shareXFiles(
                          [XFile(song.filePath)],
                          text: '${song.title} - ${song.artist}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSpeedPicker(BuildContext context, SonoraAudioHandler handler) {
    const speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Playback Speed',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: speeds.map((sp) {
                  final selected = handler.playbackSpeed == sp;
                  return ChoiceChip(
                    label: Text('${sp}x'),
                    selected: selected,
                    onSelected: (_) async {
                      await handler.setPlaybackSpeed(sp);
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) setState(() {});
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomUtilityButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _BottomUtilityButton({
    required this.icon,
    required this.label,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = context.sonora.brandGradient.first;
    final color = active ? accent : context.sonora.textSecondary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}