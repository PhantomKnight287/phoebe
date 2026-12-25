import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repositories/budgets_repository.dart';
import '../../domain/budget/budget.dart';
import '../../domain/money.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/charts.dart';
import '../transactions/note_sheet.dart';

String _whole(int paise) => formatRupees((paise / 100).round() * 100);

/// "₹3,312 left of ₹10,000", or "₹500 over ₹10,000".
String budgetLabel(BudgetStatus b) =>
    b.over ? '${_whole(-b.left)} over ${_whole(b.budget)}' : '${_whole(b.left)} left of ${_whole(b.budget)}';

/// Asks for an amount in rupees. Null if dismissed or not an amount; an
/// empty field is 0.
Future<int?> askAmount(BuildContext context, {required String title, required String save, String hint = 'Amount in rupees', int? now}) async {
  final String? typed = await showNoteEditor(
    context,
    now == null || now == 0 ? '' : '${now ~/ 100}',
    title: title,
    hint: hint,
    saveLabel: save,
    numeric: true,
  );
  if (typed == null) return null;
  final String digits = typed.replaceAll(RegExp(r'[₹,\s]'), '');
  final int? paise = digits.isEmpty ? 0 : parseRupeesToPaise(digits);
  if (paise == null) Haptics.heavy();
  return paise;
}

/// Asks for a monthly budget and stores it; an empty field removes it.
Future<void> editBudget(BuildContext context, WidgetRef ref, {int? categoryId, int? groupId, required String name, int? now}) async {
  final int? paise = await askAmount(
    context,
    title: 'Monthly budget for $name',
    hint: 'Amount in rupees. Empty for no budget',
    save: 'Save budget',
    now: now,
  );
  if (paise == null) return;
  await ref.read(budgetsRepositoryProvider).set(categoryId, paise == 0 ? null : paise, groupId: groupId);
  await Haptics.success();
}

/// A budget's bar and what is left; tap to change it. Without a budget it is
/// a link to set one, or nothing when [prompt] is false.
class BudgetLine extends ConsumerWidget {
  const BudgetLine({
    super.key,
    this.categoryId,
    this.groupId,
    required this.name,
    required this.spent,
    this.color,
    this.prompt = true,
  });

  /// With neither, the whole month.
  final int? categoryId;
  final int? groupId;
  final String name;
  final int spent;
  final Color? color;
  final bool prompt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final MonthlyBudgets? all = ref.watch(budgetsProvider).value;
    final int? budget = groupId != null
        ? all?.ofGroup(groupId!)
        : (categoryId == null ? all?.total : all?.of(categoryId));
    if (budget == null && !prompt) return const SizedBox.shrink();
    void edit() => editBudget(context, ref, categoryId: categoryId, groupId: groupId, name: name, now: budget);
    final Widget child;
    if (budget == null) {
      child = Align(
        alignment: Alignment.centerLeft,
        child: Text('Set a monthly budget', style: PhoebeText.label(t).copyWith(color: t.accent, fontWeight: FontWeight.w600)),
      );
    } else {
      final BudgetStatus b = BudgetStatus(
        budget: budget,
        spent: spent,
        month: ref.watch(selectedMonthProvider),
        now: ref.watch(clockProvider)(),
      );
      child = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ProgressBar(fraction: b.fraction, color: b.over ? t.caution : (color ?? t.accent)),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(budgetLabel(b), style: PhoebeText.label(t).copyWith(color: b.over ? t.caution : t.textPrimary)),
              ),
              if (b.perDay != null) Text('${_whole(b.perDay!)} a day', style: PhoebeText.label(t)),
            ],
          ),
        ],
      );
    }
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => Haptics.selection(),
        onTap: edit,
        child: ConstrainedBox(constraints: const BoxConstraints(minHeight: Dim.minTouch), child: child),
      ),
    );
  }
}
