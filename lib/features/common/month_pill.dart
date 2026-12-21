import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/widgets/raised.dart';

/// Month selector: shows the month, opens a list of the last 24 months.
class MonthPill extends ConsumerWidget {
  const MonthPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MonthRange m = ref.watch(selectedMonthProvider);
    return RaisedPill(
      label: m.label,
      onTap: () async {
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
      },
    );
  }
}
