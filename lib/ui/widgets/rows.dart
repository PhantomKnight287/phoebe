import 'package:material_ui/material_ui.dart';

import '../haptics.dart';
import '../icons.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'amounts.dart';

/// Round dark button with a coloured glyph. Category colour lives here only.
class CategoryIconButton extends StatelessWidget {
  const CategoryIconButton({
    super.key,
    required this.icon,
    required this.color,
    this.size = 40,
    this.square = false,
  });

  final IconData icon;
  final Color color;
  final double size;
  final bool square;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: t.surfaceRaised,
        shape: square ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: square ? BorderRadius.circular(Dim.radiusTile) : null,
      ),
      child: Icon(icon, size: size * 0.5, color: color),
    );
  }
}

/// One transaction (plan §8.4): icon, merchant over caption, amount right.
/// Income is [sensitive]: masked until revealed. A [transfer] only moved
/// money, so it is quiet and has no plus sign.
class TxnRow extends StatelessWidget {
  const TxnRow({
    super.key,
    required this.title,
    required this.caption,
    required this.paise,
    required this.icon,
    required this.iconColor,
    this.credit = false,
    this.sensitive = false,
    this.transfer = false,
    this.date,
    this.leading,
    this.onTap,
  });

  /// In place of the category icon, 36 wide (a shop's logo).
  final Widget? leading;
  final String title;
  final String caption;
  final int paise;
  final IconData icon;
  final Color iconColor;
  final bool credit;
  final bool sensitive;
  final bool transfer;

  /// Shown under the amount.
  final String? date;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final Widget amount = AmountText(
      paise,
      credit: credit && !transfer,
      sensitive: sensitive,
      color: transfer ? t.textSecondary : null,
      whole: true,
      style: PhoebeText.amount(t).copyWith(fontSize: 15),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: onTap == null ? null : (_) => Haptics.light(),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 58),
        child: Row(
          children: <Widget>[
            leading ?? CategoryIconButton(icon: icon, color: iconColor, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PhoebeText.headline(t).copyWith(fontSize: 15),
                  ),
                  Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PhoebeText.caption(t),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (date == null)
              amount
            else ...<Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[amount, Text(date!, style: PhoebeText.caption(t))],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class DayHeader extends StatelessWidget {
  const DayHeader({super.key, required this.label, this.totalPaise});

  final String label;
  final int? totalPaise;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final TextStyle s = PhoebeText.label(t)
        .copyWith(fontWeight: FontWeight.w600);
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(label, style: s),
          if (totalPaise != null) AmountText(totalPaise!, style: s, whole: true),
        ],
      ),
    );
  }
}

class HairlineDivider extends StatelessWidget {
  const HairlineDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: context.tokens.edge);
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.onTrailingTap,
  });

  final String title;
  final String? trailing;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(title, style: PhoebeText.headline(t)),
          if (trailing != null)
            GestureDetector(
              onTap: onTrailingTap,
              child: Text(
                trailing!,
                style: PhoebeText.label(t).copyWith(color: t.accent),
              ),
            ),
        ],
      ),
    );
  }
}

/// A small income / net / spent figure with a label.
class StatChip extends StatelessWidget {
  const StatChip({
    super.key,
    required this.label,
    required this.paise,
    this.sensitive = false,
    this.credit = false,
    this.onTap,
  });

  final String label;
  final int paise;
  final bool sensitive;
  final bool credit;

  /// Opens what the figure is made of; adds a chevron and a full-size
  /// touch target.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    if (onTap == null) return _figure(t);
    return Semantics(
      container: true,
      button: true,
      label: 'See ${label.toLowerCase()}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => Haptics.selection(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Dim.minTouch),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ExcludeSemantics(child: _figure(t)),
              const SizedBox(width: 2),
              Icon(LucideIcons.chevronRight, size: 14, color: t.textTertiary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _figure(PhoebeTokens t) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text('$label ', style: PhoebeText.label(t)),
        AmountText(
          paise,
          sensitive: sensitive,
          credit: credit,
          whole: true,
          style: PhoebeText.label(t)
              .copyWith(color: t.textPrimary, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

/// A due or reminder row; the amount is sensitive.
class DueRow extends StatelessWidget {
  const DueRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.paise,
    this.onPaid,
  });

  final String title;
  final String subtitle;
  final int paise;
  final VoidCallback? onPaid;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Row(
      children: <Widget>[
        CategoryIconButton(icon: LucideIcons.creditCard, color: t.caution),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: PhoebeText.headline(t)),
              Row(
                children: <Widget>[
                  Text('$subtitle · min ', style: PhoebeText.caption(t)),
                  AmountText(
                    paise,
                    sensitive: true,
                    style: PhoebeText.caption(t),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Source health row (plan §9.8): last event received per source.
class SourceStatusRow extends StatelessWidget {
  const SourceStatusRow({
    super.key,
    required this.name,
    required this.lastSeen,
    required this.healthy,
    this.actionLabel,
    this.onAction,
  });

  final String name;
  final String lastSeen;
  final bool healthy;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Row(
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: healthy ? t.accent : t.caution,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(name, style: PhoebeText.headline(t)),
              Text(lastSeen, style: PhoebeText.caption(t)),
            ],
          ),
        ),
        if (!healthy && actionLabel != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              actionLabel!,
              style: PhoebeText.label(t).copyWith(color: t.caution),
            ),
          ),
      ],
    );
  }
}

/// One line of text plus one text button. No illustrations (plan §8.1).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            message,
            textAlign: TextAlign.center,
            style: PhoebeText.body(t).copyWith(color: t.textSecondary),
          ),
          if (actionLabel != null) ...<Widget>[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  actionLabel!,
                  style: PhoebeText.headline(t).copyWith(color: t.accent),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
