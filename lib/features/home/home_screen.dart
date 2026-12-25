import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/accounts_repository.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/accounts.dart';
import '../../ui/widgets/amounts.dart';
import '../../ui/widgets/charts.dart';
import '../../ui/widgets/privacy.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../common/credit_entry_card.dart';
import '../common/month_pill.dart';
import '../common/txn_format.dart';
import '../privacy/reveal.dart';
import '../review/review_screen.dart';
import '../settings/settings_screen.dart';
import '../transactions/income_screen.dart';
import '../transactions/txn_detail_screen.dart';

/// Tab 1 (plan §9.2, mock home.html): spent this month, 30-day bars,
/// category bar, recent transactions and the accounts strip.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.onOpenTab});

  /// Switches the shell to another tab (1 Activity, 3 Accounts).
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final int now = ref.watch(clockProvider)();
    // Null until the first answer: a blank moment, never a false "₹0".
    final List<CategorySpend>? spendOrNull = ref.watch(spendByCategoryProvider).value;
    final List<CategorySpend> spend = spendOrNull ?? const <CategorySpend>[];
    final List<Category> cats = ref.watch(categoriesProvider).value ?? const <Category>[];
    final int spent = spend.fold<int>(0, (int s, CategorySpend c) => s + c.paise);
    final int? incomeOrNull = ref.watch(monthIncomeProvider).value;
    final int income = incomeOrNull ?? 0;
    final bool ready = spendOrNull != null && incomeOrNull != null;
    final List<int> daily = ref.watch(last30DaysProvider).value ?? List<int>.filled(30, 0);
    final List<TxnView>? recentOrNull = ref.watch(recentTransactionsProvider).value;
    final List<TxnView> recent = recentOrNull ?? const <TxnView>[];
    final List<AccountEntry> accounts =
        groupEntries(ref.watch(accountSummariesProvider).value ?? const <AccountSummary>[]);
    final int waiting = ref.watch(needsCategoryProvider).value?.where((TxnView v) => v.txn.occurredAt >= reviewSince(now)).length ?? 0;
    final int others = (ref.watch(billQuestionsProvider).value?.length ?? 0) +
        (ref.watch(shareSuggestionsProvider).value?.length ?? 0);
    final int today = istStartOfDay(now);

    String? nameOf(int? id) => cats.where((Category c) => c.id == id).firstOrNull?.name;
    // No category is not a category: quieter than any of them.
    Color colorOf(int? id) => id == null
        ? t.textTertiary
        : t.category(cats.where((Category c) => c.id == id).firstOrNull?.colorToken ?? 'slate');

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(Dim.screenPad, 12, Dim.screenPad, 0),
            child: Row(
              children: <Widget>[
                Semantics(
                  button: true,
                  label: 'Settings',
                  child: RaisedSurface(
                    radius: 24,
                    width: Dim.minTouch,
                    height: Dim.minTouch,
                    haptic: HapticKind.selection,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
                    ),
                    child: Center(child: Icon(LucideIcons.settings, size: 20, color: t.textPrimary)),
                  ),
                ),
                const Spacer(),
                EyeButton(onRequestReveal: () => requestReveal(context, ref)),
                const SizedBox(width: 10),
                const MonthPill(),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Center(child: Text('Spent this month', style: PhoebeText.label(t))),
          Center(child: _held(ready, HeroAmount(spent))),
          const SizedBox(height: 4),
          _held(
            ready,
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              StatChip(
                label: 'Income',
                paise: income,
                sensitive: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const IncomeScreen()),
                ),
              ),
              const SizedBox(width: 14),
              StatChip(label: 'Net', paise: income - spent, sensitive: true),
            ],
          ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dim.screenPad),
            child: DailyBars(values: daily),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Dim.screenPad, 4, Dim.screenPad, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(dayMonthLabel(today - 29 * dayMs), style: PhoebeText.caption(t)),
                Text('Today', style: PhoebeText.caption(t)),
              ],
            ),
          ),
          if (spend.isNotEmpty) ...<Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dim.screenPad),
              child: StackedColourBar(
                segments: <ColourSegment>[
                  for (final CategorySpend c in spend)
                    ColourSegment(colorOf(c.categoryId), c.paise.toDouble(), nameOf(c.categoryId) ?? 'Uncategorised'),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Dim.screenPad, 10, Dim.screenPad, 0),
              child: Wrap(
                spacing: 14,
                runSpacing: 6,
                children: <Widget>[
                  for (final CategorySpend c in spend.where((CategorySpend c) => c.paise > 0).take(4))
                    _Legend(color: colorOf(c.categoryId), label: nameOf(c.categoryId) ?? 'Uncategorised'),
                ],
              ),
            ),
          ],
          if (waiting + others > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(Dim.screenPad, 16, Dim.screenPad, 0),
              child: _ReviewRow(categories: waiting, others: others),
            ),
          const SizedBox(height: Dim.sectionGap),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dim.screenPad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SectionHeader(
                  title: 'Recent',
                  trailing: recent.isEmpty ? null : 'See all',
                  onTrailingTap: () => onOpenTab(1),
                ),
                if (recentOrNull == null)
                  const SizedBox.shrink()
                else if (recent.isEmpty)
                  const RaisedCard(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: EmptyState(message: 'Tap + to add your first transaction.'),
                    ),
                  )
                else
                  RaisedCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        for (final DayGroup g in groupDays(recent, now))
                          ...dayGroupWidgets(g, (TxnView v) => showTxnDetail(context, v.txn.id)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (accounts.isNotEmpty) ...<Widget>[
            const SizedBox(height: Dim.sectionGap),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dim.screenPad),
              child: SectionHeader(title: 'Accounts', trailing: 'See all', onTrailingTap: () => onOpenTab(3)),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Dim.screenPad),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (int i = 0; i < accounts.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 12),
                    _stripCard(t, accounts[i], i, now),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Holds a figure's place without showing it until it is known.
  static Widget _held(bool ready, Widget child) => Visibility(
        visible: ready,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: child,
      );

  Widget _stripCard(PhoebeTokens t, AccountEntry e, int i, int now) {
    if (e.isCard) return CreditEntryCard(e, now: now, width: 290, onOpen: (_) => onOpenTab(3));
    final AccountSummary s = e.first;
    final Account a = s.account;
    return AccountCard(
      width: 290,
      name: accountName(a),
      last4: a.last4 == null || a.last4!.isEmpty ? '' : '••${a.last4}',
      balancePaise: s.balancePaise,
      spentThisMonthPaise: s.spentThisMonthPaise,
      tint: t.bankTints[i % t.bankTints.length],
      onTap: () => onOpenTab(3),
    );
  }
}

/// Pinned while anything needs a category (plan §7.4). It cannot be
/// dismissed, only emptied.
class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.categories, required this.others});
  final int categories;
  final int others;

  String get _label {
    if (others > 0) {
      final int n = categories + others;
      return n == 1 ? '1 thing to review' : '$n things to review';
    }
    return categories == 1 ? '1 transaction needs a category' : '$categories transactions need a category';
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Semantics(
      button: true,
      child: RaisedCard(
        accentEdge: true,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const ReviewScreen()),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                _label,
                style: PhoebeText.headline(t),
              ),
            ),
            const SizedBox(width: 12),
            Text('Review', style: PhoebeText.label(t).copyWith(color: t.accent, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: PhoebeText.caption(t)),
      ],
    );
  }
}
