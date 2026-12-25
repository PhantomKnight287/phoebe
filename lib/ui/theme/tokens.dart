import 'package:material_ui/material_ui.dart';

/// The only file allowed to contain colour literals (plan §8.2).
@immutable
class PhoebeTokens extends ThemeExtension<PhoebeTokens> {
  const PhoebeTokens({
    required this.bg,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceInset,
    required this.edge,
    required this.edgeLight,
    required this.edgeDark,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.accentFill,
    required this.accentEdge,
    required this.onAccentFill,
    required this.positive,
    required this.caution,
    required this.scrim,
    required this.logoTile,
    required this.panelLight,
    required this.inkOnLight,
    required this.creditCard,
    required this.creditCardAlt,
    required this.onCredit,
    required this.cautionOnCredit,
    required this.categories,
    required this.bankTints,
  });

  final Color bg;
  final Color surface;
  final Color surfaceRaised;
  final Color surfaceInset;
  final Color edge;
  final Color edgeLight;
  final Color edgeDark;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accent;
  final Color accentFill;
  final Color accentEdge;
  final Color onAccentFill;
  final Color positive;
  final Color caution;
  final Color scrim;

  /// Light panel on account cards, and the ink used on it.
  final Color panelLight;

  /// Behind brand logos, which are drawn for white.
  final Color logoTile;
  final Color inkOnLight;

  final Color creditCard;
  final Color creditCardAlt;
  final Color onCredit;
  final Color cautionOnCredit;

  /// Category colours by token id. Used on icons and chart marks only.
  final Map<String, Color> categories;

  /// Muted bank tints for the left panel of account cards.
  final List<Color> bankTints;

  static const PhoebeTokens dark = PhoebeTokens(
    bg: Color(0xFF121214),
    surface: Color(0xFF232127),
    surfaceRaised: Color(0xFF2E2B34),
    surfaceInset: Color(0xFF1B1A1F),
    edge: Color(0xFF34313A),
    edgeLight: Color(0xFF3F3B47),
    edgeDark: Color(0xFF0A0A0B),
    textPrimary: Color(0xFFF3F2F5),
    textSecondary: Color(0xFFA9A6B0),
    textTertiary: Color(0xFF7D7A86),
    accent: Color(0xFF8EDB4B),
    accentFill: Color(0xFFC8F59C),
    accentEdge: Color(0xFF6FAE3A),
    onAccentFill: Color(0xFF0F2A0A),
    positive: Color(0xFF17C964),
    caution: Color(0xFFF2837C),
    scrim: Color(0xB3000000),
    logoTile: Color(0xFFFFFFFF),
    panelLight: Color(0xFFECEBEE),
    inkOnLight: Color(0xFF16151A),
    creditCard: Color(0xFF1F3F9E),
    creditCardAlt: Color(0xFF2A50BA),
    onCredit: Color(0xFFFFFFFF),
    cautionOnCredit: Color(0xFFFFC2BC),
    categories: <String, Color>{
      'cyan': Color(0xFF1BB5D8),
      'pink': Color(0xFFEC407F),
      'green': Color(0xFF17C964),
      'purple': Color(0xFFA83FD4),
      'periwinkle': Color(0xFF6F86FF),
      'orange': Color(0xFFFF7A1A),
      'slate': Color(0xFF7F95A6),
      'amber': Color(0xFFF2B632),
      'teal': Color(0xFF2EC4B6),
      'rose': Color(0xFFFF8FA3),
      'sand': Color(0xFFC9B08A),
      'sky': Color(0xFF5BA8FF),
    },
    bankTints: <Color>[
      Color(0xFFAFBCD8),
      Color(0xFFDDB6C6),
      Color(0xFFF0D9A0),
      Color(0xFFB9DDB6),
      Color(0xFFCBBFE3),
    ],
  );

  Color category(String token) => categories[token] ?? categories['slate']!;

  @override
  PhoebeTokens copyWith() => this;

  @override
  PhoebeTokens lerp(ThemeExtension<PhoebeTokens>? other, double t) => this;
}

/// Sizes and radii (plan §8.4). 4pt grid.
class Dim {
  const Dim._();
  static const double screenPad = 16;
  static const double sectionGap = 24;
  static const double radiusCard = 20;
  static const double radiusTile = 14;
  static const double radiusPill = 20;
  static const double radiusKey = 18;
  static const double radiusInput = 14;
  static const double minTouch = 48;
}

extension PhoebeTokensX on BuildContext {
  PhoebeTokens get tokens => Theme.of(this).extension<PhoebeTokens>()!;
}
