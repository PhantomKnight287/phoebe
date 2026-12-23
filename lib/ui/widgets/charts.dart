import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// 30 rounded daily bars: past days muted, today in accent (plan §8.6).
class DailyBars extends StatelessWidget {
  const DailyBars({
    super.key,
    required this.values,
    this.height = 52,
    this.semanticsLabel,
  });

  /// Spend per day, oldest first. The last entry is today.
  final List<int> values;
  final double height;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final int max = values.fold<int>(1, (int m, int v) => v > m ? v : m);
    return Semantics(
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
