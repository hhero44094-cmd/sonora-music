import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/player_providers.dart';
import '../../widgets/artwork_widget.dart';
import '../../widgets/gradient_button.dart';
import '../player/full_player_screen.dart';

class SleepTimerScreen extends ConsumerStatefulWidget {
  const SleepTimerScreen({super.key});

  @override
  ConsumerState<SleepTimerScreen> createState() => _SleepTimerScreenState();
}

class _SleepTimerScreenState extends ConsumerState<SleepTimerScreen> {
  int _selectedMinutes = 30;
  bool _endOfSong = false;
  bool _fadeOut = true;
  String _endAction = 'pause';

  @override
  void initState() {
    super.initState();
    final state = ref.read(audioHandlerProvider).sleepTimerState;
    if (state.isActive) {
      _fadeOut = state.fadeOut;
      _endAction = state.endAction;
      _endOfSong = state.stopAfterCurrentSong;
    }
  }

  String _formatClock(Duration d) {
    final total = d.inSeconds.clamp(0, 86400);
    final mins = total ~/ 60;
    final secs = total % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  Future<void> _pickCustomMinutes() async {
    final ctrl = TextEditingController(text: _selectedMinutes.toString());
    final val = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Custom Timer (Minutes)'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. 25'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(ctrl.text.trim());
              Navigator.pop(ctx, parsed);
            },
            child: const Text('Set'),
          ),
        ],
      ),
    );
    if (val != null && val > 0 && val <= 480) {
      setState(() {
        _endOfSong = false;
        _selectedMinutes = val;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final handler = ref.watch(audioHandlerProvider);
    final timerState =
        ref.watch(sleepTimerProvider).valueOrNull ?? handler.sleepTimerState;
    final currentSong =
        ref.watch(currentSongProvider).valueOrNull ?? handler.currentSong;
    final isPlaying =
        ref.watch(isPlayingProvider).valueOrNull ?? handler.isPlaying;
    final gradient = context.sonora.brandGradient;

    final progress = timerState.isActive &&
            !timerState.stopAfterCurrentSong &&
            timerState.totalDuration.inSeconds > 0
        ? (timerState.remaining.inSeconds /
                timerState.totalDuration.inSeconds)
            .clamp(0.0, 1.0)
        : 1.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sleep Timer'),
        actions: [
          IconButton(
            tooltip: 'Custom Minutes',
            icon: const Icon(Icons.more_horiz_rounded),
            onPressed: _pickCustomMinutes,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                children: [
                  Center(
                    child: Icon(
                      Icons.bedtime_rounded,
                      color: gradient.first,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Circular Timer Dial
                  Center(
                    child: SizedBox(
                      width: 196,
                      height: 196,
                      child: CustomPaint(
                        painter: _TimerDialPainter(
                          progress: progress,
                          gradient: gradient,
                          trackColor: context.sonora.borderColor,
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                timerState.isActive
                                    ? (timerState.stopAfterCurrentSong
                                        ? 'End of Song'
                                        : _formatClock(timerState.remaining))
                                    : (_endOfSong
                                        ? 'End of Song'
                                        : '$_selectedMinutes:00'),
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                timerState.isActive ? 'remaining' : 'ready',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),

                  Center(
                    child: Text(
                      'Set Timer',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Preset Duration Grid
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final mins in [5, 10, 15, 30, 45, 60])
                        _TimerChip(
                          label: '$mins min',
                          selected: !_endOfSong && _selectedMinutes == mins,
                          onTap: () => setState(() {
                            _endOfSong = false;
                            _selectedMinutes = mins;
                          }),
                        ),
                      _TimerChip(
                        label: 'End of Song',
                        selected: _endOfSong,
                        onTap: () => setState(() => _endOfSong = true),
                      ),
                      _TimerChip(
                        label: 'Custom',
                        selected: !_endOfSong &&
                            ![5, 10, 15, 30, 45, 60].contains(_selectedMinutes),
                        onTap: _pickCustomMinutes,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Fade Out Switch Card
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: context.sonora.surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.sonora.borderColor),
                    ),
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: Icon(
                        Icons.volume_down_rounded,
                        color: gradient.first,
                      ),
                      title: const Text('Fade Out'),
                      subtitle: const Text('Gradually lower volume'),
                      value: _fadeOut,
                      onChanged: (v) {
                        setState(() => _fadeOut = v);
                        if (timerState.isActive) {
                          handler.updateSleepTimerOptions(fadeOut: v);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 10),

                  // When Timer Ends Action Card
                  InkWell(
                    onTap: () {
                      final next = _endAction == 'pause' ? 'stop' : 'pause';
                      setState(() => _endAction = next);
                      if (timerState.isActive) {
                        handler.updateSleepTimerOptions(endAction: next);
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.sonora.surfaceColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: context.sonora.borderColor),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.notifications_none_rounded,
                            color: gradient.first,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'When timer ends',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  _endAction == 'pause'
                                      ? 'Pause playback'
                                      : 'Stop playback',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.swap_horiz_rounded,
                            color: context.sonora.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  SonoraGradientButton(
                    label: timerState.isActive ? 'Restart Timer' : 'Start Timer',
                    onPressed: () {
                      handler.startSleepTimer(
                        duration: Duration(minutes: _selectedMinutes),
                        stopAfterCurrentSong: _endOfSong,
                        fadeOut: _fadeOut,
                        endAction: _endAction,
                      );
                    },
                  ),
                  if (timerState.isActive) ...[
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton(
                        onPressed: () => handler.cancelSleepTimer(),
                        child: const Text(
                          'Cancel Timer',
                          style: TextStyle(
                            color: SonoraColors.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Mini Now Playing Bar
            if (currentSong != null)
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FullPlayerScreen()),
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: context.sonora.surfaceColor,
                    border: Border(
                      top: BorderSide(color: context.sonora.borderColor),
                    ),
                  ),
                  child: Row(
                    children: [
                      SonoraArtwork(
                        artworkPath: currentSong.artworkPath,
                        size: 42,
                        borderRadius: 10,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              currentSong.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              currentSong.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          isPlaying
                              ? Icons.pause_circle_filled_rounded
                              : Icons.play_circle_filled_rounded,
                          color: gradient.first,
                          size: 32,
                        ),
                        onPressed: () =>
                            isPlaying ? handler.pause() : handler.play(),
                      ),
                      IconButton(
                        icon: const Icon(Icons.skip_next_rounded),
                        onPressed: () => handler.skipToNext(),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TimerChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TimerChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final gradient = context.sonora.brandGradient;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          gradient: selected ? LinearGradient(colors: gradient) : null,
          color: selected ? null : context.sonora.surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: selected
              ? null
              : Border.all(color: context.sonora.borderColor),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : context.sonora.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _TimerDialPainter extends CustomPainter {
  final double progress;
  final List<Color> gradient;
  final Color trackColor;

  _TimerDialPainter({
    required this.progress,
    required this.gradient,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9;
    canvas.drawCircle(center, radius, trackPaint);

    final rect = Rect.fromCircle(center: center, radius: radius);
    final arcPaint = Paint()
      ..shader = LinearGradient(colors: gradient).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 10;

    canvas.drawArc(
      rect,
      -pi / 2,
      2 * pi * progress,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _TimerDialPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.gradient != gradient;
}