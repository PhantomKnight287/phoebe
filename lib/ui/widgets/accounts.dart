import 'package:material_ui/material_ui.dart';

import '../haptics.dart';
import '../icons.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'amounts.dart';
import 'charts.dart';

/// Axio / CRED style split card for bank, wallet and cash accounts (plan §8.4):
/// tinted left panel with a monogram, light right panel with the balance.
class AccountCard extends StatelessWidget {
  const AccountCard({
    super.key,
    required this.name,
    required this.last4,
    required this.balancePaise,
    required this.spentThisMonthPaise,
    required this.tint,
    this.onTap,
    this.onRefresh,
    this.width,
  });

  final String name;
  final String last4;
  final int balancePaise;
  final int spentThisMonthPaise;
  final Color tint;
  final VoidCallback? onTap;
  final VoidCallback? onRefresh;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final TextStyle ink = TextStyle(
      fontFamily: PhoebeText.family,
      color: t.inkOnLight,
    );
    return GestureDetector(
      onTapDown: onTap == null ? null : (_) => Haptics.light(),
      onTap: onTap,
      child: Container(
        width: width,
        height: 104,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: <BoxShadow>[
            BoxShadow(color: t.edgeDark, offset: const Offset(0, 3)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: <Widget>[
            Expanded(
              flex: 36,
              child: Container(
                color: tint,
                padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: t.inkOnLight.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        name.isEmpty ? '?' : name[0].toUpperCase(),
                        style: ink.copyWith(
                          color: tint,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ink.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          last4,
                          style: ink.copyWith(
                            fontSize: 12,
                            color: t.inkOnLight.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 64,
              child: Container(
                color: t.panelLight,
                padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Flexible(
                          child: AmountText(
                            balancePaise,
                            sensitive: true,
                            style: ink.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: t.inkOnLight.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            LucideIcons.arrowUpRight,
                            size: 14,
                            color: t.inkOnLight,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                AmountText(
                                  spentThisMonthPaise,
                                  style: ink.copyWith(
                                    fontSize: 12,
                                    color: t.inkOnLight.withValues(alpha: 0.7),
                                  ),
                                ),
                                Text(
                                  ' spent this month',
                                  softWrap: false,
                                  style: ink.copyWith(
                                    fontSize: 12,
                                    color: t.inkOnLight.withValues(alpha: 0.7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: onRefresh,
                          child: Icon(
                            LucideIcons.refreshCw,
                            size: 16,
                            color: t.inkOnLight.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One card of a shared limit, as a chip on the shared card.
class CardMember {
  const CardMember({required this.last4, required this.outstandingPaise, this.onTap});
  final String last4;
  final int outstandingPaise;
  final VoidCallback? onTap;
}

/// A credit card drawn as a card: outstanding, limit used, due date.
/// With [members] it stands for several cards sharing one limit.
class CreditCardCard extends StatelessWidget {
  const CreditCardCard({
    super.key,
    required this.name,
    required this.last4,
    required this.outstandingPaise,
    required this.limitUsed,
    required this.dueInDays,
    this.availablePaise,
    this.limitEstimated = false,
    this.members = const <CardMember>[],
    this.onTap,
    this.width,
  });

  final String name;
  final String last4;
  final int outstandingPaise;

  /// 0..1; null when the limit is unknown.
  final double? limitUsed;
  final int? dueInDays;

  /// Shown instead of the percentage when known. Sensitive.
  final int? availablePaise;

  /// The limit behind [limitUsed] was worked out, not set.
  final bool limitEstimated;
  final List<CardMember> members;
  final VoidCallback? onTap;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final Color white = t.onCredit;
    final TextStyle s = TextStyle(fontFamily: PhoebeText.family, color: white);
    final TextStyle small = s.copyWith(fontSize: 12.5, color: white.withValues(alpha: 0.85));
    return GestureDetector(
      onTapDown: onTap == null ? null : (_) => Haptics.light(),
      onTap: onTap,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: t.creditCard,
          borderRadius: BorderRadius.circular(Dim.radiusCard),
          boxShadow: <BoxShadow>[
            BoxShadow(color: t.edgeDark, offset: const Offset(0, 3)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.48,
                  heightFactor: 1,
                  child: ColoredBox(color: t.creditCardAlt),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Row(
                          children: <Widget>[
                            Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                name[0].toUpperCase(),
                                style: s.copyWith(
                                  color: t.creditCard,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            // Long names ("HDFC Bank Card 9473") truncate
                            // rather than push the amount off the card.
                            Flexible(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: s.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ConstrainedBox(
                        // Huge amounts shrink; normal ones keep full size.
                        constraints: const BoxConstraints(maxWidth: 150),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              Text(
                                'OUTSTANDING',
                                style: s.copyWith(
                                  fontSize: 10,
                                  letterSpacing: 2,
                                  color: white.withValues(alpha: 0.8),
                                ),
                              ),
                              AmountText(
                                outstandingPaise,
                                sensitive: true,
                                style: s.copyWith(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          members.length > 1
                              ? '${members.length} cards, one limit'
                              : '•••• •••• •••• ${last4.isEmpty ? '••••' : last4}',
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: s.copyWith(
                            fontSize: 14,
                            letterSpacing: members.length > 1 ? 0 : 3,
                            color: white.withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 38,
                        height: 28,
                        decoration: BoxDecoration(
                          color: white.withValues(alpha: 0.19),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ProgressBar(
                    fraction: limitUsed ?? 0,
                    color: white,
                    trackColor: white.withValues(alpha: 0.17),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Flexible(
                        child: availablePaise == null
                            ? Text(
                                limitUsed == null ? 'Limit not set' : '${(limitUsed! * 100).round()}% of limit used',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: small,
                              )
                            : FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    if (limitEstimated) Text('≈ ', style: small),
                                    AmountText(availablePaise!, sensitive: true, style: small),
                                    Text(' available', style: small),
                                  ],
                                ),
                              ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        dueInDays == null
                            ? 'Due date not set'
                            : (dueInDays == 0
                                  ? 'Due today'
                                  : (dueInDays == 1
                                        ? 'Due in 1 day'
                                        : 'Due in $dueInDays days')),
                        style: s.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: t.cautionOnCredit,
                        ),
                      ),
                    ],
                  ),
                  if (members.length > 1) ...<Widget>[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[for (final CardMember m in members) _MemberChip(m, small)],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberChip extends StatelessWidget {
  const _MemberChip(this.member, this.style);
  final CardMember member;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Semantics(
      button: member.onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: member.onTap == null ? null : (_) => Haptics.selection(),
        onTap: member.onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: t.onCredit.withValues(alpha: 0.17),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text('••${member.last4} ', style: style.copyWith(fontWeight: FontWeight.w700)),
              AmountText(member.outstandingPaise, sensitive: true, style: style),
            ],
          ),
        ),
      ),
    );
  }
}
