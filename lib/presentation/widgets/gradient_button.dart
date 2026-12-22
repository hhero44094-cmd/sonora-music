import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class SonoraGradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool iconAfter;
  final VoidCallback? onPressed;
  final double height;
  final double borderRadius;
  final bool isLoading;

  const SonoraGradientButton({
    super.key,
    required this.label,
    this.icon,
    this.iconAfter = false,
    required this.onPressed,
    this.height = 50,
    this.borderRadius = 26,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final gradient = context.sonora.brandGradient;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isLoading ? null : onPressed,
        borderRadius: BorderRadius.circular(borderRadius),
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: onPressed == null
                  ? [Colors.grey.shade700, Colors.grey.shade800]
                  : gradient,
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(borderRadius),
            boxShadow: onPressed == null
                ? null
                : [
                    BoxShadow(
                      color: gradient.first.withOpacity(0.32),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null && !iconAfter) ...[
                        Icon(icon, color: Colors.white, size: 19),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                      if (icon != null && iconAfter) ...[
                        const SizedBox(width: 8),
                        Icon(icon, color: Colors.white, size: 19),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}