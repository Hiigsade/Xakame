import 'package:flutter/services.dart';

/// Central sound and haptic feedback service for Xakame.
class AppSoundService {
  /// Plays a subtle click sound and crisp light haptic tap for interactive buttons.
  static void playClick() {
    try {
      SystemSound.play(SystemSoundType.click);
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  /// Plays an alert/completion chime and celebratory haptic pulse for successful actions.
  static void playSuccess() {
    try {
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.heavyImpact();
    } catch (_) {}
  }

  /// Subtle click for chip/toggle/tab selection.
  static void playSelection() {
    try {
      SystemSound.play(SystemSoundType.click);
      HapticFeedback.selectionClick();
    } catch (_) {}
  }
}
