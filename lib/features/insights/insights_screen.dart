import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../providers.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/amounts.dart';
import '../../ui/widgets/charts.dart';
import '../../ui/widgets/header.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../common/month_pill.dart';

/// Tab 3. M1 shows the month's spend by category. Groups, budgets, trends
/// and the Categories | Groups switch arrive with M7.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final List<CategorySpend> spend =
        ref.watch(spendByCategoryProvider).asData?.value ?? const <CategorySpend>[];
    final List<Category> cats = ref.watch(categoriesProvider).asData?.value ?? const <Category>[];
    final int total = spend.fold<int>(0, (int s, CategorySpend c) => s + c.paise);

    Category? cat(int? id) => cats.where((Category c) => c.id == id).firstOrNull;

    return SafeArea(
      bottom: false,
      child: Column(
        children: <Widget>[
          const ScreenHeader(title: 'Insights', trailing: <Widget>[MonthPill()]),
          Expanded(
            child: spend.isEmpty
                ? const Center(
                    child: EmptyState(message: 'Spending by category appears here once you add expenses.'),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(Dim.screenPad, 12, Dim.screenPad, 24),
                    children: <Widget>[
                      Text('Spent', style: PhoebeText.label(t)),
                      HeroAmount(total),
                      const SizedBox(height: 16),
                      RaisedCard(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            for (final CategorySpend s in spend)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: _Row(
                                  name: cat(s.categoryId)?.name ?? 'Uncategorised',
                                  icon: categoryIcon(cat(s.categoryId)?.icon),
                                  color: t.category(cat(s.categoryId)?.colorToken ?? 'slate'),
                                  paise: s.paise,
                                  fraction: total <= 0 || s.paise <= 0 ? 0 : (s.paise / total).clamp(0, 1).toDouble(),
                                ),
                              ),
                          ],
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

class _Row extends StatelessWidget {
  const _Row({
    required this.name,
    required this.icon,
    required this.color,
    required this.paise,
    required this.fraction,
  });
  final String name;
  final IconData icon;
  final Color color;
  final int paise;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Row(
      children: <Widget>[
        CategoryIconButton(icon: icon, color: color),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.headline(t))),
                  const SizedBox(width: 8),
                  AmountText(paise),
                ],
              ),
              const SizedBox(height: 6),
              ProgressBar(fraction: fraction, color: color),
              const SizedBox(height: 2),
              Text('${(fraction * 100).round()}%', style: PhoebeText.caption(t)),
            ],
          ),
        ),
      ],
    );
  }
}
