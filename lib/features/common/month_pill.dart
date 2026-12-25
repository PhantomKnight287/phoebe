import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/widgets/raised.dart';

/// Month selector: shows the month, opens a list of the last 24 months.
class MonthPill extends ConsumerWidget {
  const MonthPill({super.key, this.title = false});

  /// Drawn as the screen's title instead of a pill.
  final bool title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MonthRange m = ref.watch(selectedMonthProvider);
    Future<void> pick() async {
        final MonthRange now = MonthRange.containing(ref.read(clockProvider)());
        final List<MonthRange> months = <MonthRange>[];
        MonthRange c = now;
        for (int i = 0; i < 24; i++) {
          months.add(c);
          c = c.previous;
        }
        final MonthRange? picked = await showPicker<MonthRange>(
          context,
          title: 'Month',
          selected: m,
          options: <PickerOption<MonthRange>>[
            for (final MonthRange x in months)
              PickerOption<MonthRange>(value: x, label: '${x.label} ${x.year}'),
          ],
        );
        if (picked != null) ref.read(selectedMonthProvider.notifier).select(picked);
    }

    if (!title) return RaisedPill(label: m.label, onTap: pick);
    final PhoebeTokens t = context.tokens;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => Haptics.selection(),
        onTap: pick,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Dim.minTouch),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(m.label, style: PhoebeText.title(t).copyWith(fontSize: 22)),
              const SizedBox(width: 4),
              Icon(LucideIcons.chevronDown, size: 18, color: t.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
