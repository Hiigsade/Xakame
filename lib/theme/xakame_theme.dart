import 'package:flutter/material.dart';

/// Xakame Design System – central theme constants.
class XakameTheme {
  XakameTheme._();

  // ── Colors ──
  static const Color bg = Color(0xFF0A0A0A);
  static const Color surface = Color(0xFF141414);
  static const Color card = Color(0xFF1E1E1E);
  static const Color cardBorder = Color(0xFF2A2A2A);
  static const Color amber = Color(0xFFFFB300);
  static const Color amberDark = Color(0xFFE6A100);
  static const Color amberLight = Color(0xFFFFCC4D);
  static const Color red = Color(0xFFFF5252);
  static const Color green = Color(0xFF4CAF50);
  static const Color teal = Color(0xFF009688);

  // ── Gradients ──
  static const LinearGradient amberGradient = LinearGradient(
    colors: [Color(0xFFFFB300), Color(0xFFFF8F00)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF1A1A2E), Color(0xFF0A0A0A)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // ── ThemeData ──
  static ThemeData get theme => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bg,
    primaryColor: amber,
    fontFamily: 'Roboto',
    colorScheme: const ColorScheme.dark(
      primary: amber,
      secondary: amber,
      surface: surface,
      error: red,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      iconTheme: IconThemeData(color: Colors.white),
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.bold,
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
