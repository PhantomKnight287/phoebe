import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/widgets/charts.dart';

/// Spending month by month; a tap selects the month everywhere.
class SpendMonths extends ConsumerWidget {
  const SpendMonths({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<(MonthRange, int)> months = ref.watch(monthlySpendProvider).value ?? const <(MonthRange, int)>[];
    if (months.isEmpty) return const SizedBox.shrink();
    final MonthRange month = ref.watch(selectedMonthProvider);
    return MonthBars(
      bars: <MonthBar>[
        for (final (MonthRange m, int paise) in months)
          MonthBar(label: m.label.substring(0, 3), value: paise, valueLabel: compactRupees(paise)),
      ],
      selected: months.indexWhere(((MonthRange, int) m) => m.$1 == month),
      onSelected: (int i) => ref.read(selectedMonthProvider.notifier).select(months[i].$1),
    );
  }
}
