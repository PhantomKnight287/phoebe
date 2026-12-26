import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';
import '../../domain/spend/counts_in.dart';
import '../../domain/time.dart';
import '../../ui/icons.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/showcase.dart';

String monthYear(MonthRange m) => '${m.label} ${m.year}';

/// What was chosen; a null [value] is the month it was paid in.
class CountsInChoice {
  const CountsInChoice(this.value);
  final CountsIn? value;
}

enum _More { month, spread }

/// Asks which month a payment counts in, or which months to spread it over.
/// Null when dismissed.
Future<CountsInChoice?> pickCountsIn(
  BuildContext context, {
  required MonthRange paid,
  required CountsIn? now,
  required int paise,
}) async {
  CountsInChoice whole(MonthRange m) => CountsInChoice(m == paid ? null : CountsIn(m));
  final MonthRange? current = now == null ? paid : (now.spread ? null : now.from);
  final Object? first = await showPicker<Object>(
    context,
    title: 'Counts in',
    selected: current ?? _More.spread,
    options: <PickerOption<Object>>[
      PickerOption<Object>(value: paid, label: monthYear(paid), subtitle: 'When it was paid'),
      PickerOption<Object>(value: paid.next, label: monthYear(paid.next)),
      if (current != null && current != paid && current != paid.next)
        PickerOption<Object>(value: current, label: monthYear(current)),
      const PickerOption<Object>(value: _More.month, label: 'Another month', leading: Icon(LucideIcons.calendar, size: 20)),
      PickerOption<Object>(
        value: _More.spread,
        label: 'Spread over several months',
        subtitle: now != null && now.spread ? now.label : 'For something that lasts, like a yearly plan',
        leading: const Icon(LucideIcons.calendarRange, size: 20),
      ),
    ],
  );
  if (first == null || !context.mounted) return null;
  if (first is MonthRange) return whole(first);

  if (first == _More.month) {
    final List<MonthRange> months = <MonthRange>[paid];
    for (int i = 0; i < 12; i++) {
      months
        ..insert(0, months.first.previous)
        ..add(months.last.next);
    }
    final MonthRange? m = await showPicker<MonthRange>(
      context,
      title: 'Counts in',
      selected: current,
      options: <PickerOption<MonthRange>>[
        for (final MonthRange m in months)
          PickerOption<MonthRange>(value: m, label: monthYear(m), subtitle: m == paid ? 'When it was paid' : null),
      ],
    );
    return m == null ? null : whole(m);
  }

  final int? n = await showPicker<int>(
    context,
    title: 'Spread over',
    selected: now != null && now.spread ? now.months : null,
    options: <PickerOption<int>>[
      for (final int n in const <int>[2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 24, 36])
        PickerOption<int>(value: n, label: '$n months', subtitle: paise == 0 ? null : perMonth(paise, n)),
    ],
  );
  if (n == null || !context.mounted) return null;
  final List<MonthRange> starts = <MonthRange>[paid.previous, paid, paid.next, paid.next.next, paid.next.next.next];
  final MonthRange? from = await showPicker<MonthRange>(
    context,
    title: 'Starting in',
    selected: now != null && now.spread ? now.from : paid,
    options: <PickerOption<MonthRange>>[
      for (final MonthRange m in starts)
        PickerOption<MonthRange>(value: m, label: monthYear(m), subtitle: m == paid ? 'When it was paid' : null),
    ],
  );
  return from == null ? null : CountsInChoice(CountsIn(from, months: n));
}

/// "₹1,000 a month", to the nearest rupee.
String perMonth(int paise, int months) => '${showRupees(withoutNoise((paise / months).round()))} a month';
