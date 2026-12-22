import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class SonoraArtwork extends StatelessWidget {
  final String? artworkPath;
  final double size;
  final double borderRadius;
  final IconData fallbackIcon;
  final bool isCircle;

  const SonoraArtwork({
    super.key,
    required this.artworkPath,
    this.size = 52,
    this.borderRadius = 12,
    this.fallbackIcon = Icons.music_note_rounded,
    this.isCircle = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = artworkPath != null &&
        artworkPath!.isNotEmpty &&
        File(artworkPath!).existsSync();

    final radius =
        isCircle ? BorderRadius.circular(size / 2) : BorderRadius.circular(borderRadius);

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: size,
        height: size,
        child: hasFile
            ? Image.file(
                File(artworkPath!),
                width: size,
                height: size,
                fit: BoxFit.cover,
                cacheWidth: (size * 2.5).round(),
                errorBuilder: (_, __, ___) => _FallbackArt(
                  size: size,
                  icon: fallbackIcon,
                ),
              )
            : _FallbackArt(
                size: size,
                icon: fallbackIcon,
              ),
      ),
    );
  }
}

class _FallbackArt extends StatelessWidget {
  final double size;
  final IconData icon;

  const _FallbackArt({required this.size, required this.icon});

  @override
  Widget build(BuildContext context) {
    final grad = context.sonora.brandGradient;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            grad.first.withOpacity(0.32),
            grad.last.withOpacity(0.24),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          icon,
          size: size * 0.44,
          color: Colors.white.withOpacity(0.85),
        ),
      ),
    );
  }
}