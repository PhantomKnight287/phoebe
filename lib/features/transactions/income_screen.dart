import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repositories/transactions_repository.dart';
import '../../domain/enums.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/amounts.dart';
import '../../ui/widgets/privacy.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../common/month_pill.dart';
import '../common/txn_format.dart';
import '../privacy/reveal.dart';
import 'txn_detail_screen.dart';

/// What Home's Income figure is made of, for the selected month. Amounts
/// stay hidden until unlocked, like everywhere else (plan §8.11).
class IncomeScreen extends ConsumerWidget {
  const IncomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final int now = ref.watch(clockProvider)();
    final List<TxnView>? rows = ref
        .watch(monthTransactionsProvider)
        .asData
        ?.value
        .where((TxnView v) => v.txn.kind == TxnKind.income && v.txn.direction == TxnDirection.credit)
        .toList();
    final List<DayGroup> days = groupDays(rows ?? const <TxnView>[], now);
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 8),
              child: Row(
                children: <Widget>[
                  Semantics(
                    button: true,
                    label: 'Back',
                    child: RaisedSurface(
                      radius: 24,
                      width: Dim.minTouch,
                      height: Dim.minTouch,
                      haptic: HapticKind.selection,
                      onTap: () => Navigator.of(context).pop(),
                      child: Center(child: Icon(LucideIcons.arrowLeft, size: 20, color: t.textPrimary)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Income', maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.title(t)),
                  ),
                  EyeButton(onRequestReveal: () => requestReveal(context, ref)),
                  const SizedBox(width: 10),
                  const MonthPill(),
                ],
              ),
            ),
            Expanded(
              child: rows == null
                  ? const SizedBox.shrink()
                  : rows.isEmpty
                      ? const Center(child: EmptyState(message: 'No income recorded this month.'))
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(Dim.screenPad, 4, Dim.screenPad, 24),
                          itemCount: days.length + 1,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (_, int i) => i == 0
                              ? Center(
                                  child: HeroAmount(
                                    rows.fold<int>(0, (int s, TxnView v) => s + v.txn.amountPaise),
                                    sensitive: true,
                                  ),
                                )
                              : RaisedCard(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: dayGroupWidgets(
                                      days[i - 1],
                                      (TxnView v) => showTxnDetail(context, v.txn.id),
                                    ),
                                  ),
                                ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
