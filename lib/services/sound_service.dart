import 'package:flutter/services.dart';

/// Central sound and haptic feedback service for Xakame.
class AppSoundService {
  static const MethodChannel _channel = MethodChannel('com.casood.blocker');

  /// Plays a crisp, audible tactile click sound and light haptic tap for interactive buttons.
  static void playClick() {
    try {
      HapticFeedback.lightImpact();
      _channel.invokeMethod('playClickSound');
    } catch (_) {}
  }

  /// Plays an alert/completion chime and celebratory haptic pulse for successful actions.
  static void playSuccess() {
    try {
      HapticFeedback.heavyImpact();
      _channel.invokeMethod('playSuccessSound');
    } catch (_) {}
  }

  /// Subtle click for chip/toggle/tab selection.
  static void playSelection() {
    try {
      HapticFeedback.selectionClick();
      _channel.invokeMethod('playClickSound');
    } catch (_) {}
  }
}
