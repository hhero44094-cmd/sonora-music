import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/stats_model.dart';
import '../../../providers/app_providers.dart';
import '../../../providers/library_providers.dart';
import '../../widgets/artwork_widget.dart';

class ListeningStatsScreen extends ConsumerWidget {
  const ListeningStatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(listeningStatsProvider);
    final handler = ref.read(audioHandlerProvider);
    final gradient = context.sonora.brandGradient;

    return Scaffold(
      appBar: AppBar(title: const Text('Your Stats')),
      body: statsAsync.when(
        data: (stats) {
          final change = stats.weeklyChangePercent;
          final changePrefix = change >= 0 ? '+' : '';
          final maxDailyMs = stats.last7Days.fold<int>(
            1,
            (m, d) => max(m, d.totalDurationMs),
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              // Total Listening Time Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.sonora.surfaceColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.sonora.borderColor),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Listening Time',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            stats.formattedTotalTime,
                            style: Theme.of(context).textTheme.headlineLarge,
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(
                                'This Week',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: SonoraColors.success.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '$changePrefix${change.round()}%',
                                  style: const TextStyle(
                                    color: SonoraColors.success,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.graphic_eq_rounded,
                      color: gradient.first,
                      size: 48,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Daily Listening Bar Chart (Last 7 Days)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.sonora.surfaceColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.sonora.borderColor),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Daily Listening',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          'Last 7 Days',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 130,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: stats.last7Days.map((day) {
                          final ratio = maxDailyMs > 0
                              ? (day.totalDurationMs / maxDailyMs)
                                  .clamp(0.06, 1.0)
                              : 0.06;
                          return Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                width: 18,
                                height: 96 * ratio,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: gradient,
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                day.dayLabel,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Most Played Song & Artist Row
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: stats.topSong == null
                          ? null
                          : () => handler.setQueueAndPlay(
                                [stats.topSong!],
                                initialIndex: 0,
                              ),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: context.sonora.surfaceColor,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: context.sonora.borderColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Most Played Song',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 10),
                            SonoraArtwork(
                              artworkPath: stats.topSong?.artworkPath,
                              size: 64,
                              borderRadius: 12,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              stats.topSong?.title ?? 'No data yet',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              stats.topSong != null
                                  ? '${stats.topSong!.playCount} plays'
                                  : '-',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.sonora.surfaceColor,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: context.sonora.borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Most Played Artist',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 10),
                          SonoraArtwork(
                            artworkPath: stats.topArtist?.artworkPath,
                            size: 64,
                            isCircle: true,
                            fallbackIcon: Icons.person_rounded,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            stats.topArtist?.artist ?? 'No data yet',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            stats.topArtist != null
                                ? '${stats.topArtist!.playCount} plays'
                                : '-',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Genre Breakdown + Quick Totals
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.sonora.surfaceColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.sonora.borderColor),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 108,
                      height: 108,
                      child: CustomPaint(
                        painter: _DonutChartPainter(
                          genres: stats.genreBreakdown,
                          palette: [
                            gradient.first,
                            gradient.last,
                            const Color(0xFF06B6D4),
                            Colors.grey,
                          ],
                        ),
                        child: Center(
                          child: Text(
                            stats.genreBreakdown.isNotEmpty
                                ? '${stats.genreBreakdown.first.percentage.round()}%'
                                : '0%',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _statCounter(
                            context,
                            Icons.music_note_rounded,
                            '${stats.totalSongsPlayed}',
                            'Songs Played',
                          ),
                          const SizedBox(height: 8),
                          _statCounter(
                            context,
                            Icons.access_time_rounded,
                            stats.formattedTotalTime,
                            'Total Time',
                          ),
                          const SizedBox(height: 8),
                          _statCounter(
                            context,
                            Icons.favorite_border_rounded,
                            '${stats.totalFavorites}',
                            'Favourite Tracks',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _statCounter(
    BuildContext context,
    IconData icon,
    String value,
    String label,
  ) {
    return Row(
      children: [
        Icon(icon, size: 17, color: context.sonora.brandGradient.first),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ],
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final List<GenreListeningStat> genres;
  final List<Color> palette;

  _DonutChartPainter({required this.genres, required this.palette});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    final rect = Rect.fromCircle(center: center, radius: radius);

    if (genres.isEmpty) {
      final p = Paint()
        ..color = Colors.white12
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14;
      canvas.drawCircle(center, radius, p);
      return;
    }

    var startAngle = -pi / 2;
    for (var i = 0; i < genres.length; i++) {
      final sweep = (genres[i].percentage / 100.0) * 2 * pi;
      final paint = Paint()
        ..color = palette[i % palette.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) =>
      oldDelegate.genres != genres;
}