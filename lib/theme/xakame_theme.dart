import 'package:flutter/material.dart';

/// Xakame Design System – central theme constants.
class XakameTheme {
  XakameTheme._();

  // ── Core Palette – Midnight Navy ──
  static const Color bg = Color(0xFF0D1117); // Deep midnight navy
  static const Color surface = Color(0xFF161B27); // Lifted surface
  static const Color card = Color(0xFF1C2333); // Warm navy card
  static const Color cardBorder = Color(0xFF2A3347);

  // ── Accent Colors ──
  static const Color amber = Color(0xFFFFB300);
  static const Color amberDark = Color(0xFFE6A100);
  static const Color amberLight = Color(0xFFFFCC4D);
  static const Color red = Color(0xFFFF5252);
  static const Color green = Color(0xFF4CAF50);
  static const Color teal = Color(0xFF00B4A0);

  // ── Text Colors ──
  static const Color textPrimary = Color(0xFFF0F4FF);
  static const Color textSecondary = Color(0xFF8B9AB5);
  static const Color textMuted = Color(0xFF4A5568);

  // ── Semantic zone colors for usage bars ──
  static const Color zoneGood = Color(0xFF4ADE80); // < 20% of total
  static const Color zoneFair = Color(0xFFFFB300); // 20–40%
  static const Color zoneHeavy = Color(0xFFFF5252); // > 40%

  // ── Glow Shadows ──
  static List<BoxShadow> amberGlow({
    double intensity = 0.35,
    double blur = 18,
  }) => [
    BoxShadow(
      color: amber.withValues(alpha: intensity),
      blurRadius: blur,
      spreadRadius: -4,
    ),
  ];
  static List<BoxShadow> levelGlow(Color c) => [
    BoxShadow(
      color: c.withValues(alpha: 0.45),
      blurRadius: 20,
      spreadRadius: -6,
    ),
  ];

  // ── Gradients ──
  static const LinearGradient amberGradient = LinearGradient(
    colors: [Color(0xFFFFCC4D), Color(0xFFFF8F00)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF141B2D), Color(0xFF0D1117)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF1F2A3D), Color(0xFF1A2235)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── ThemeData ──
  static ThemeData get theme {
    final base = ThemeData.dark();
    return base.copyWith(
      scaffoldBackgroundColor: bg,
      primaryColor: amber,
      colorScheme: const ColorScheme.dark(
        primary: amber,
        secondary: amber,
        surface: surface,
        error: red,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textPrimary),
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: amber,
        inactiveTrackColor: Colors.white24,
        thumbColor: amber,
        overlayColor: amber.withValues(alpha: 0.12),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: card,
        selectedColor: amber.withValues(alpha: 0.2),
        checkmarkColor: amber,
        side: const BorderSide(color: Colors.transparent),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return amber;
          return Colors.white38;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return amber.withValues(alpha: 0.4);
          }
          return Colors.white12;
        }),
      ),
    );
  }

  // ── Typography Scale ──
  static const TextStyle displayLg = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    color: textPrimary,
    height: 1.1,
  );
  static const TextStyle titleLg = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: textPrimary,
  );
  static const TextStyle titleMd = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: textPrimary,
  );
  static const TextStyle titleSm = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );
  static const TextStyle bodyMd = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.normal,
    color: textSecondary,
  );
  static const TextStyle bodySm = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.normal,
    color: textSecondary,
  );
  static const TextStyle labelMd = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: textSecondary,
  );
}
