import 'package:flutter/services.dart';

/// The single place every haptic goes through (plan §8.9).
class Haptics {
  const Haptics._();

  /// Mirrors the Settings switch and the system touch-feedback setting.
  static bool enabled = true;

  /// Tabs, chips, toggles, pickers.
  static void selection() {
    if (enabled) HapticFeedback.selectionClick();
  }

  /// Keypad digits and row taps.
  static void light() {
    if (enabled) HapticFeedback.lightImpact();
  }

  /// Primary add or confirm key.
  static void medium() {
    if (enabled) HapticFeedback.mediumImpact();
  }

  /// Destructive confirmations and failed authentication.
  static void heavy() {
    if (enabled) HapticFeedback.heavyImpact();
  }

  /// Success: two quick light impacts.
  static Future<void> success() async {
    if (!enabled) return;
    await HapticFeedback.lightImpact();
    await Future<void>.delayed(const Duration(milliseconds: 90));
    await HapticFeedback.lightImpact();
  }
}

enum HapticKind { none, selection, light, medium }

void fireHaptic(HapticKind kind) {
  switch (kind) {
    case HapticKind.none:
      break;
    case HapticKind.selection:
      Haptics.selection();
    case HapticKind.light:
      Haptics.light();
    case HapticKind.medium:
      Haptics.medium();
  }
}
