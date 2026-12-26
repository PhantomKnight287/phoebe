import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/budgets_repository.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/budget/budget.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/amounts.dart';
import '../../ui/widgets/charts.dart';
import '../../ui/widgets/header.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/rows.dart';
import '../../ui/widgets/sheet.dart';
import '../categories/category_form_screen.dart';
import '../common/category_icon.dart';
import '../common/budget_line.dart';
import '../common/month_pill.dart';
import '../common/spend_months.dart';
import '../groups/groups.dart';
import '../transactions/txn_list_page.dart';

/// Tab 3: spending by month, by category and by group, against budgets.
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  bool _groups = false;

  /// A new category has no spending, so this list would not show it: open it
  /// instead, where it can be given a budget.
  Future<void> _newCategory() async {
    final int? id = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(builder: (_) => const CategoryFormScreen()),
    );
    if (id == null || !mounted) return;
    final Category? c = (await ref.read(categoriesRepositoryProvider).all()).where((Category c) => c.id == id).firstOrNull;
    if (c == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CategoryScreen(categoryId: id, name: c.name)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final List<CategorySpend>? spendOrNull = ref.watch(spendByCategoryProvider).value;
    final List<Category> cats = ref.watch(categoriesProvider).value ?? const <Category>[];
    final MonthlyBudgets budgets = ref.watch(budgetsProvider).value ?? const MonthlyBudgets(null, <int, int>{});
    // A budget with nothing spent yet is still worth seeing.
    final Set<int?> has = <int?>{for (final CategorySpend c in spendOrNull ?? const <CategorySpend>[]) c.categoryId};
    final List<CategorySpend> spend = <CategorySpend>[
      ...?spendOrNull,
      for (final Category c in cats)
        if (budgets.of(c.id) != null && !has.contains(c.id)) CategorySpend(c.id, 0),
    ];
    final int total = spend.fold<int>(0, (int s, CategorySpend c) => s + c.paise);
    Category? cat(int? id) => cats.where((Category c) => c.id == id).firstOrNull;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          const ScreenHeader(title: 'Insights', trailing: <Widget>[MonthPill()]),
          const SpendMonths(),
          if (spendOrNull != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(Dim.screenPad, 12, Dim.screenPad, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Spent', style: PhoebeText.label(t)),
                  HeroAmount(total),
                  BudgetLine(categoryId: null, name: 'everything', spent: total),
                  const SizedBox(height: 8),
                  PhoebeSegmented(
                    labels: const <String>['Categories', 'Groups'],
                    selected: _groups ? 1 : 0,
                    onChanged: (int i) => setState(() => _groups = i == 1),
                  ),
                  const SizedBox(height: 8),
                  if (_groups) const GroupList(),
                  if (!_groups && spend.isEmpty) const EmptyState(message: 'Nothing spent this month.'),
                  for (final CategorySpend s in _groups ? const <CategorySpend>[] : spend)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: _Row(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CategoryScreen(
                              categoryId: s.categoryId,
                              name: cat(s.categoryId)?.name ?? 'Uncategorised',
                            ),
                          ),
                        ),
                        name: cat(s.categoryId)?.name ?? 'Uncategorised',
                        category: cat(s.categoryId),
                        color: s.categoryId == null
                            ? t.textTertiary
                            : t.category(cat(s.categoryId)?.colorToken ?? 'slate'),
                        paise: s.paise,
                        share: total <= 0 || s.paise <= 0 ? 0 : (s.paise / total).clamp(0, 1).toDouble(),
                        budget: budgets.of(s.categoryId) == null
                            ? null
                            : BudgetStatus(
                                budget: budgets.of(s.categoryId)!,
                                spent: s.paise,
                                month: ref.watch(selectedMonthProvider),
                                now: ref.watch(clockProvider)(),
                              ),
                      ),
                    ),
                  if (!_groups) ...<Widget>[
                    const SizedBox(height: 12),
                    GhostKey(label: 'New category', onTap: _newCategory),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.name,
    required this.category,
    required this.color,
    required this.paise,
    required this.share,
    required this.budget,
    required this.onTap,
  });
  final String name;
  final Category? category;
  final Color color;
  final int paise;

  /// Of the month's spending; the bar shows it unless there is a budget.
  final double share;
  final BudgetStatus? budget;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => Haptics.light(),
        onTap: onTap,
        child: Row(
      children: <Widget>[
        category == null
            ? CategoryIconButton(icon: categoryIcon(null), color: color)
            : CategoryIcon(category!, size: 40),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.headline(t))),
                  const SizedBox(width: 8),
                  AmountText(paise, whole: true),
                  const SizedBox(width: 4),
                  Icon(LucideIcons.chevronRight, size: 16, color: t.textTertiary),
                ],
              ),
              const SizedBox(height: 6),
              ProgressBar(
                fraction: budget?.fraction ?? share,
                color: budget?.over ?? false ? t.caution : color,
              ),
              const SizedBox(height: 2),
              Text(
                budget == null ? '${(share * 100).round()}% of spending' : budgetLabel(budget!),
                style: PhoebeText.caption(t).copyWith(color: budget?.over ?? false ? t.caution : null),
              ),
            ],
          ),
        ),
      ],
    ),
      ),
    );
  }
}
