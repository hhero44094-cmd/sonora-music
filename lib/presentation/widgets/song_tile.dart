import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/song_model.dart';
import '../../providers/app_providers.dart';
import '../../providers/player_providers.dart';
import 'artwork_widget.dart';
import 'song_options_sheet.dart';

class SongTile extends ConsumerWidget {
  final SongModel song;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final int? indexNumber;
  final bool showFavoriteHeart;
  final bool isSelectionMode;
  final bool isSelected;
  final Widget? trailingWidget;

  const SongTile({
    super.key,
    required this.song,
    required this.onTap,
    this.onLongPress,
    this.indexNumber,
    this.showFavoriteHeart = false,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.trailingWidget,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final handler = ref.watch(audioHandlerProvider);
    final streamSong = ref.watch(currentSongProvider).valueOrNull;
    final activeSong = streamSong ?? handler.currentSong;
    final isPlayingNow = activeSong?.id == song.id;
    final isPlayingStream =
        ref.watch(isPlayingProvider).valueOrNull ?? handler.isPlaying;
    final accent = context.sonora.brandGradient.first;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withOpacity(0.14)
              : isPlayingNow
                  ? context.sonora.surfaceColor.withOpacity(0.85)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            if (isSelectionMode) ...[
              Checkbox(
                value: isSelected,
                activeColor: accent,
                onChanged: (_) => onTap(),
              ),
            ] else if (indexNumber != null) ...[
              SizedBox(
                width: 26,
                child: Text(
                  '$indexNumber',
                  style: TextStyle(
                    color: isPlayingNow
                        ? accent
                        : context.sonora.textSecondary,
                    fontWeight:
                        isPlayingNow ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
            SonoraArtwork(
              artworkPath: song.artworkPath,
              size: 48,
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
                    style: TextStyle(
                      color: isPlayingNow
                          ? accent
                          : Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.sonora.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isPlayingNow) ...[
              _MiniEqualizerBars(isPlaying: isPlayingStream),
              const SizedBox(width: 8),
            ],
            if (showFavoriteHeart && song.isFavorite) ...[
              Icon(Icons.favorite_rounded, color: accent, size: 18),
              const SizedBox(width: 8),
            ],
            Text(
              song.formattedDuration,
              style: TextStyle(
                color: context.sonora.textSecondary,
                fontSize: 12,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (trailingWidget != null)
              trailingWidget!
            else if (!isSelectionMode)
              IconButton(
                icon: Icon(
                  Icons.more_horiz_rounded,
                  color: context.sonora.textSecondary,
                  size: 20,
                ),
                onPressed: () => SongOptionsSheet.show(context, song),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ),
    );
  }
}

class _MiniEqualizerBars extends StatefulWidget {
  final bool isPlaying;
  const _MiniEqualizerBars({required this.isPlaying});

  @override
  State<_MiniEqualizerBars> createState() => _MiniEqualizerBarsState();
}

class _MiniEqualizerBarsState extends State<_MiniEqualizerBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    if (widget.isPlaying) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _MiniEqualizerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.isPlaying && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradient = context.sonora.brandGradient;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final h1 = widget.isPlaying ? 6 + 10 * t : 6.0;
        final h2 = widget.isPlaying ? 16 - 8 * t : 11.0;
        final h3 = widget.isPlaying ? 8 + 8 * (1 - t) : 8.0;
        return SizedBox(
          width: 18,
          height: 16,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _bar(h1, gradient.first),
              _bar(h2, gradient.last),
              _bar(h3, gradient.first),
            ],
          ),
        );
      },
    );
  }

  Widget _bar(double h, Color color) {
    return Container(
      width: 3.5,
      height: h,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}