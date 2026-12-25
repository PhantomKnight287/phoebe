import 'package:material_ui/material_ui.dart';

import '../haptics.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';

/// 30 rounded daily bars: past days muted, today in accent (plan §8.6).
class DailyBars extends StatelessWidget {
  const DailyBars({
    super.key,
    required this.values,
    this.height = 52,
    this.semanticsLabel,
    this.onDay,
    this.dayLabel,
  });

  /// Called with the index of the tapped day. The whole column counts, at
  /// least [Dim.minTouch] high, since a bar is far too thin to hit.
  final ValueChanged<int>? onDay;

  /// Names a day for a screen reader.
  final String Function(int)? dayLabel;

  /// Spend per day, oldest first. The last entry is today.
  final List<int> values;
  final double height;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final int max = values.fold<int>(1, (int m, int v) => v > m ? v : m);
    final Widget bars = Semantics(
      label: semanticsLabel ?? 'Daily spend for the last ${values.length} days',
      child: SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            for (int i = 0; i < values.length; i++)
              Container(
                width: 8,
                // Refunds can take a day below zero.
                height: 6 + (height - 6) * (values[i] < 0 ? 0 : values[i] / max),
                decoration: BoxDecoration(
                  color: i == values.length - 1 ? t.accent : t.surfaceRaised,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ),
    );
    if (onDay == null) return bars;
    return SizedBox(
      height: height < Dim.minTouch ? Dim.minTouch : height,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: <Widget>[
          bars,
          Positioned.fill(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < values.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      label: dayLabel?.call(i),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (_) => Haptics.selection(),
                        onTap: () => onDay!(i),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ColourSegment {
  const ColourSegment(this.color, this.weight, [this.label]);
  final Color color;
  final double weight;
  final String? label;
}

/// One 12px stacked colour bar (plan §8.6). Proportions only, no amounts.
class StackedColourBar extends StatelessWidget {
  const StackedColourBar({super.key, required this.segments, this.height = 12});

  final List<ColourSegment> segments;
  final double height;

  @override
  Widget build(BuildContext context) {
    // Refunds can take a category below zero; it has no share to draw.
    final List<ColourSegment> shown = segments.where((ColourSegment s) => s.weight > 0).toList();
    final double total = shown.fold<double>(0, (double a, ColourSegment s) => a + s.weight);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        child: Row(
          // Without this the segments are 0 high.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < shown.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 3),
              Expanded(
                flex: (shown[i].weight / total * 10000).ceil(),
                child: ColoredBox(color: shown[i].color),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Thin progress bar for budgets and fund targets.
class ProgressBar extends StatelessWidget {
  const ProgressBar({
    super.key,
    required this.fraction,
    required this.color,
    this.trackColor,
    this.height = 8,
  });

  final double fraction;
  final Color color;
  final Color? trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: ColoredBox(color: trackColor ?? t.surfaceRaised),
            ),
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: fraction.clamp(0, 1).toDouble(),
                  heightFactor: 1,
                  child: ColoredBox(color: color),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MonthBar {
  const MonthBar({required this.label, required this.value, required this.valueLabel});
  final String label;
  final int value;
  final String valueLabel;
}

/// One column per month, oldest first, scrolled to the newest. The selected
/// month sits on a raised panel; tapping a column selects it.
class MonthBars extends StatelessWidget {
  const MonthBars({super.key, required this.bars, required this.selected, required this.onSelected, this.barHeight = 76});
  final List<MonthBar> bars;
  final int selected;
  final ValueChanged<int> onSelected;
  final double barHeight;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final int max = bars.fold<int>(1, (int m, MonthBar b) => b.value > m ? b.value : m);
    final double text = MediaQuery.textScalerOf(context).scale(16);
    return SizedBox(
      height: barHeight + text * 2 + 28,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        reverse: true,
        padding: const EdgeInsets.symmetric(horizontal: Dim.screenPad - 6),
        itemCount: bars.length,
        itemBuilder: (_, int fromEnd) {
          final int i = bars.length - 1 - fromEnd;
          final MonthBar b = bars[i];
          final bool on = i == selected;
          return Semantics(
            button: true,
            selected: on,
            label: '${b.label}, ${b.valueLabel} spent',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => Haptics.selection(),
              onTap: () => onSelected(i),
              child: Container(
                width: 60,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: on ? t.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(Dim.radiusTile),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        b.valueLabel,
                        style: PhoebeText.caption(t).copyWith(
                          color: on ? t.textPrimary : t.textSecondary,
                          fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 18,
                      height: 6 + (barHeight - 6) * (b.value < 0 ? 0 : b.value / max),
                      decoration: BoxDecoration(
                        color: on ? t.accent : t.surfaceRaised,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(b.label, style: PhoebeText.caption(t).copyWith(color: on ? t.textPrimary : t.textTertiary)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
