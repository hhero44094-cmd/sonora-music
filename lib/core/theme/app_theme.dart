import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum SonoraThemePreset {
  amoledBlack,
  midnightPurple,
  oceanBlue,
  sunset,
  forest,
  graphite,
}

enum SonoraAccentOption {
  purpleBlue,
  pinkMagenta,
  sunsetOrange,
  emeraldMint,
  electricCyan,
  goldAmber,
}

class SonoraThemeConfig {
  final SonoraThemePreset preset;
  final SonoraAccentOption accent;
  final bool isDarkMode;
  final bool albumArtBlur;

  const SonoraThemeConfig({
    this.preset = SonoraThemePreset.amoledBlack,
    this.accent = SonoraAccentOption.purpleBlue,
    this.isDarkMode = true,
    this.albumArtBlur = true,
  });

  SonoraThemeConfig copyWith({
    SonoraThemePreset? preset,
    SonoraAccentOption? accent,
    bool? isDarkMode,
    bool? albumArtBlur,
  }) {
    return SonoraThemeConfig(
      preset: preset ?? this.preset,
      accent: accent ?? this.accent,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      albumArtBlur: albumArtBlur ?? this.albumArtBlur,
    );
  }
}

class SonoraColors {
  SonoraColors._();

  // Base Design System Palette from UI Specs
  static const Color amoledBlack = Color(0xFF050508);
  static const Color surfaceDark = Color(0xFF12121A);
  static const Color cardDark = Color(0xFF171722);
  static const Color borderDark = Color(0xFF232333);

  static const Color primaryPurple = Color(0xFF8B5CF6);
  static const Color accentBlue = Color(0xFF2D9CFF);

  static const Color textPrimaryDark = Color(0xFFFFFFFF);
  static const Color textSecondaryDark = Color(0xFF9CA3AF);
  static const Color textMutedDark = Color(0xFF6B7280);

  // Light Mode Palette
  static const Color backgroundLight = Color(0xFFF4F5FA);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFE5E7EB);
  static const Color textPrimaryLight = Color(0xFF111827);
  static const Color textSecondaryLight = Color(0xFF6B7280);

  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);

  static Color backgroundForPreset(SonoraThemePreset preset, bool isDark) {
    if (!isDark) return backgroundLight;
    switch (preset) {
      case SonoraThemePreset.amoledBlack:
        return const Color(0xFF050508);
      case SonoraThemePreset.midnightPurple:
        return const Color(0xFF0C0716);
      case SonoraThemePreset.oceanBlue:
        return const Color(0xFF060C18);
      case SonoraThemePreset.sunset:
        return const Color(0xFF14080C);
      case SonoraThemePreset.forest:
        return const Color(0xFF06110C);
      case SonoraThemePreset.graphite:
        return const Color(0xFF101116);
    }
  }

  static Color surfaceForPreset(SonoraThemePreset preset, bool isDark) {
    if (!isDark) return surfaceLight;
    switch (preset) {
      case SonoraThemePreset.amoledBlack:
        return const Color(0xFF12121A);
      case SonoraThemePreset.midnightPurple:
        return const Color(0xFF161024);
      case SonoraThemePreset.oceanBlue:
        return const Color(0xFF0E1729);
      case SonoraThemePreset.sunset:
        return const Color(0xFF1F1016);
      case SonoraThemePreset.forest:
        return const Color(0xFF0E1C15);
      case SonoraThemePreset.graphite:
        return const Color(0xFF1A1B23);
    }
  }

  static List<Color> accentGradient(SonoraAccentOption accent) {
    switch (accent) {
      case SonoraAccentOption.purpleBlue:
        return const [Color(0xFF8B5CF6), Color(0xFF2D9CFF)];
      case SonoraAccentOption.pinkMagenta:
        return const [Color(0xFFEC4899), Color(0xFF8B5CF6)];
      case SonoraAccentOption.sunsetOrange:
        return const [Color(0xFFF97316), Color(0xFFEF4444)];
      case SonoraAccentOption.emeraldMint:
        return const [Color(0xFF10B981), Color(0xFF06B6D4)];
      case SonoraAccentOption.electricCyan:
        return const [Color(0xFF06B6D4), Color(0xFF3B82F6)];
      case SonoraAccentOption.goldAmber:
        return const [Color(0xFFF59E0B), Color(0xFFF97316)];
    }
  }

  static Color primaryForAccent(SonoraAccentOption accent) =>
      accentGradient(accent).first;

  static Color secondaryForAccent(SonoraAccentOption accent) =>
      accentGradient(accent).last;
}

class SonoraThemeExtension extends ThemeExtension<SonoraThemeExtension> {
  final List<Color> brandGradient;
  final Color cardColor;
  final Color surfaceColor;
  final Color borderColor;
  final Color textSecondary;
  final bool albumArtBlur;

  const SonoraThemeExtension({
    required this.brandGradient,
    required this.cardColor,
    required this.surfaceColor,
    required this.borderColor,
    required this.textSecondary,
    required this.albumArtBlur,
  });

  LinearGradient get linearGradient => LinearGradient(
        colors: brandGradient,
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      );

  @override
  SonoraThemeExtension copyWith({
    List<Color>? brandGradient,
    Color? cardColor,
    Color? surfaceColor,
    Color? borderColor,
    Color? textSecondary,
    bool? albumArtBlur,
  }) {
    return SonoraThemeExtension(
      brandGradient: brandGradient ?? this.brandGradient,
      cardColor: cardColor ?? this.cardColor,
      surfaceColor: surfaceColor ?? this.surfaceColor,
      borderColor: borderColor ?? this.borderColor,
      textSecondary: textSecondary ?? this.textSecondary,
      albumArtBlur: albumArtBlur ?? this.albumArtBlur,
    );
  }

  @override
  SonoraThemeExtension lerp(
    covariant ThemeExtension<SonoraThemeExtension>? other,
    double t,
  ) {
    if (other is! SonoraThemeExtension) return this;
    return SonoraThemeExtension(
      brandGradient: [
        Color.lerp(brandGradient.first, other.brandGradient.first, t)!,
        Color.lerp(brandGradient.last, other.brandGradient.last, t)!,
      ],
      cardColor: Color.lerp(cardColor, other.cardColor, t)!,
      surfaceColor: Color.lerp(surfaceColor, other.surfaceColor, t)!,
      borderColor: Color.lerp(borderColor, other.borderColor, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      albumArtBlur: t < 0.5 ? albumArtBlur : other.albumArtBlur,
    );
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData build(SonoraThemeConfig config) {
    final isDark = config.isDarkMode;
    final bg = SonoraColors.backgroundForPreset(config.preset, isDark);
    final surface = SonoraColors.surfaceForPreset(config.preset, isDark);
    final gradient = SonoraColors.accentGradient(config.accent);
    final primary = gradient.first;
    final secondary = gradient.last;

    final textPrimary =
        isDark ? SonoraColors.textPrimaryDark : SonoraColors.textPrimaryLight;
    final textSecondary = isDark
        ? SonoraColors.textSecondaryDark
        : SonoraColors.textSecondaryLight;
    final border = isDark ? SonoraColors.borderDark : SonoraColors.borderLight;

    final colorScheme = ColorScheme(
      brightness: isDark ? Brightness.dark : Brightness.light,
      primary: primary,
      onPrimary: Colors.white,
      secondary: secondary,
      onSecondary: Colors.white,
      error: SonoraColors.error,
      onError: Colors.white,
      surface: surface,
      onSurface: textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      cardColor: surface,
      dividerColor: border,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: textPrimary),
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: bg,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: bg,
              ),
      ),
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          color: textPrimary,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
        headlineMedium: TextStyle(
          color: textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleLarge: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        bodyMedium: TextStyle(
          color: textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        bodySmall: TextStyle(
          color: textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w400,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border.withOpacity(0.7), width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: textSecondary, fontSize: 14),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primary,
        inactiveTrackColor: border,
        thumbColor: Colors.white,
        overlayColor: primary.withOpacity(0.2),
        trackHeight: 4,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return border;
        }),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      extensions: [
        SonoraThemeExtension(
          brandGradient: gradient,
          cardColor: surface,
          surfaceColor: surface,
          borderColor: border,
          textSecondary: textSecondary,
          albumArtBlur: config.albumArtBlur,
        ),
      ],
    );
  }
}

extension SonoraThemeContext on BuildContext {
  SonoraThemeExtension get sonora =>
      Theme.of(this).extension<SonoraThemeExtension>()!;
}