import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../showcase.dart';
import 'privacy.dart';

/// An amount in rupees. When [sensitive] and the app is masked it shows
/// `₹•••••` in the same style so layouts do not jump (plan §8.11).
class AmountText extends StatelessWidget {
  const AmountText(
    this.paise, {
    super.key,
    this.style,
    this.sensitive = false,
    this.credit = false,
    this.forcePaise = false,
    this.whole = false,
    this.color,
  });

  final int paise;
  final TextStyle? style;
  final bool sensitive;

  /// Credits get a `+` prefix and the positive colour.
  final bool credit;
  final bool forcePaise;

  /// Rounded to rupees, for lists and totals. Details show the paise.
  final bool whole;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final bool revealed = PrivacyScope.of(context).revealed;
    final bool hide = Showcase.on.value || (sensitive && !revealed);
    final TextStyle base = (style ?? PhoebeText.amount(t));
    final String text = hide
        ? (credit ? '+$maskedAmount' : maskedAmount)
        : '${credit ? '+' : ''}${showRupees(whole ? (paise / 100).round() * 100 : paise, forcePaise: forcePaise)}';
    return Text(
      text,
      style: base.copyWith(
        color: color ?? (credit && !hide ? t.positive : base.color),
        letterSpacing: hide ? 1.5 : base.letterSpacing,
      ),
      maxLines: 1,
      overflow: TextOverflow.fade,
      softWrap: false,
    );
  }
}

/// The big light number at the top of a screen.
class HeroAmount extends StatelessWidget {
  const HeroAmount(this.paise, {super.key, this.sensitive = false, this.style});


  final int paise;
  final bool sensitive;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return AmountText(
      paise,
      sensitive: sensitive,
      whole: true,
      style: style ?? PhoebeText.hero(t),
    );
  }
}
