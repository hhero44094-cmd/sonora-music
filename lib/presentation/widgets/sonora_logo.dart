import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class SonoraWaveLogo extends StatelessWidget {
  final double size;
  final bool withGlow;

  const SonoraWaveLogo({
    super.key,
    this.size = 92,
    this.withGlow = true,
  });

  @override
  Widget build(BuildContext context) {
    final gradient = context.sonora.brandGradient;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (withGlow)
            Container(
              width: size * 0.9,
              height: size * 0.9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: gradient.first.withOpacity(0.28),
                    blurRadius: size * 0.5,
                    spreadRadius: size * 0.06,
                  ),
                  BoxShadow(
                    color: gradient.last.withOpacity(0.20),
                    blurRadius: size * 0.4,
                    spreadRadius: size * 0.04,
                  ),
                ],
              ),
            ),
          CustomPaint(
            size: Size(size, size),
            painter: _WaveLogoPainter(gradient: gradient),
          ),
        ],
      ),
    );
  }
}

class _WaveLogoPainter extends CustomPainter {
  final List<Color> gradient;

  _WaveLogoPainter({required this.gradient});

  @override
  void paint(Canvas canvas, Size size) {
    // 9 vertical rounded audio spectrum bars matching SONORA brand mark
    const heights = [0.22, 0.40, 0.64, 0.88, 1.0, 0.84, 0.60, 0.36, 0.20];
    final barCount = heights.length;
    final totalW = size.width * 0.86;
    final barW = totalW / (barCount * 1.85);
    final gap = barW * 0.85;
    final startX = (size.width - (barCount * barW + (barCount - 1) * gap)) / 2;

    final shader = LinearGradient(
      colors: gradient,
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final paint = Paint()
      ..shader = shader
      ..style = PaintingStyle.fill;

    for (var i = 0; i < barCount; i++) {
      final h = size.height * 0.78 * heights[i];
      final x = startX + i * (barW + gap);
      final y = (size.height - h) / 2;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barW, h),
        Radius.circular(barW / 2),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveLogoPainter oldDelegate) =>
      oldDelegate.gradient != gradient;
}