import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Geist everywhere, tabular figures for anything numeric (plan §8.3).
class PhoebeText {
  const PhoebeText._();

  static const String family = 'Geist';
  static const List<FontFeature> _tab = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextStyle _s(
    double size,
    double line,
    FontWeight w,
    Color c, {
    double ls = 0,
  }) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      height: line / size,
      fontWeight: w,
      letterSpacing: ls,
      color: c,
      fontFeatures: _tab,
    );
  }

  static TextStyle hero(PhoebeTokens t) =>
      _s(40, 48, FontWeight.w700, t.textPrimary, ls: -1);
  static TextStyle display(PhoebeTokens t) =>
      _s(30, 36, FontWeight.w700, t.textPrimary, ls: -0.5);
  static TextStyle title(PhoebeTokens t) =>
      _s(20, 26, FontWeight.w700, t.textPrimary, ls: -0.2);
  static TextStyle headline(PhoebeTokens t) =>
      _s(16, 22, FontWeight.w600, t.textPrimary);
  static TextStyle body(PhoebeTokens t) =>
      _s(15, 20, FontWeight.w400, t.textPrimary);
  static TextStyle label(PhoebeTokens t) =>
      _s(13, 18, FontWeight.w500, t.textSecondary);
  static TextStyle caption(PhoebeTokens t) =>
      _s(12, 16, FontWeight.w400, t.textSecondary);

  /// Amount in a list row.
  static TextStyle amount(PhoebeTokens t) =>
      _s(16, 22, FontWeight.w700, t.textPrimary, ls: -0.3);

  static TextTheme textTheme(PhoebeTokens t) => TextTheme(
    displayLarge: hero(t),
    displayMedium: display(t),
    titleLarge: title(t),
    titleMedium: headline(t),
    bodyLarge: body(t),
    bodyMedium: body(t),
    labelLarge: label(t),
    labelMedium: label(t),
    bodySmall: caption(t),
  );
}
