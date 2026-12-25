import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/enums.dart';
import '../../ui/widgets/charts.dart';
import '../../domain/time.dart';
import '../../domain/money.dart';
import '../../providers.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/header.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/widgets/privacy.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../common/month_pill.dart';
import '../privacy/reveal.dart';
import '../common/txn_format.dart';
import 'txn_detail_screen.dart';

/// Tab 2: the month's transactions by day, with search and filters.
class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  static const int _all = -1;
  final TextEditingController _search = TextEditingController();
  int _accountId = _all;
  int _categoryId = _all;
  TxnKind? _kind;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(TxnView v, String q) {
    if (_accountId != _all && v.txn.accountId != _accountId) return false;
    if (_categoryId != _all && v.txn.categoryId != _categoryId) return false;
    if (_kind != null && v.txn.kind != _kind) return false;
    if (q.isEmpty) return true;
    final String hay = '${v.name} ${v.txn.merchantRaw} ${v.txn.note} ${v.category?.name ?? ''} ${v.account.name}'
        .toLowerCase();
    return hay.contains(q) || '${v.txn.amountPaise ~/ 100}'.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<TxnView>> txns = ref.watch(monthTransactionsProvider);
    final MonthRange month = ref.watch(selectedMonthProvider);
    final List<(MonthRange, int)> months = ref.watch(monthlySpendProvider).value ?? const <(MonthRange, int)>[];
    final List<Account> accounts = ref.watch(activeAccountsProvider).value ?? const <Account>[];
    final List<Category> cats = ref.watch(categoriesProvider).value ?? const <Category>[];
    final String q = _search.text.trim().toLowerCase();

    final Account? acc = accounts.where((Account a) => a.id == _accountId).firstOrNull;
    final Category? cat = cats.where((Category c) => c.id == _categoryId).firstOrNull;

    return SafeArea(
      bottom: false,
      child: ListView(
        children: <Widget>[
          ScreenHeader(
            title: 'Activity',
            trailing: <Widget>[
              EyeButton(onRequestReveal: () => requestReveal(context, ref)),
              const MonthPill(),
            ],
          ),
          if (months.isNotEmpty)
            MonthBars(
              bars: <MonthBar>[
                for (final (MonthRange m, int paise) in months)
                  MonthBar(label: m.label.substring(0, 3), value: paise, valueLabel: compactRupees(paise)),
              ],
              selected: months.indexWhere(((MonthRange, int) m) => m.$1 == month),
              onSelected: (int i) => ref.read(selectedMonthProvider.notifier).select(months[i].$1),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 0),
            child: PhoebeTextField(
              controller: _search,
              hint: 'Search merchant, note, amount',
              onChanged: (_) => setState(() {}),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(Dim.screenPad, 12, Dim.screenPad, 4),
            child: Row(
              children: <Widget>[
                RaisedPill(
                  label: acc?.name ?? 'All accounts',
                  accent: acc != null,
                  onTap: () async {
                    final int? v = await showPicker<int>(
                      context,
                      title: 'Account',
                      selected: _accountId,
                      options: <PickerOption<int>>[
                        const PickerOption<int>(value: _all, label: 'All accounts'),
                        for (final Account a in accounts)
                          PickerOption<int>(value: a.id, label: accountLabel(a)),
                      ],
                    );
                    if (v != null) setState(() => _accountId = v);
                  },
                ),
                const SizedBox(width: 8),
                RaisedPill(
                  label: cat?.name ?? 'Category',
                  accent: cat != null,
                  onTap: () async {
                    final int? v = await showPicker<int>(
                      context,
                      title: 'Category',
                      selected: _categoryId,
                      options: <PickerOption<int>>[
                        const PickerOption<int>(value: _all, label: 'All categories'),
                        for (final Category c in cats) PickerOption<int>(value: c.id, label: c.name),
                      ],
                    );
                    if (v != null) setState(() => _categoryId = v);
                  },
                ),
                const SizedBox(width: 8),
                RaisedPill(
                  label: _kind == null ? 'Kind' : kindLabel(_kind!),
                  accent: _kind != null,
                  onTap: () async {
                    final int? v = await showPicker<int>(
                      context,
                      title: 'Kind',
                      selected: _kind?.index ?? _all,
                      options: <PickerOption<int>>[
                        const PickerOption<int>(value: _all, label: 'All kinds'),
                        for (final TxnKind k in TxnKind.values)
                          PickerOption<int>(value: k.index, label: kindLabel(k)),
                      ],
                    );
                    if (v != null) setState(() => _kind = v == _all ? null : TxnKind.values[v]);
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Dim.screenPad, 12, Dim.screenPad, 24),
            child: txns.when(
              // Keep the old list until the new month is ready.
              skipLoadingOnReload: true,
              loading: () => const SizedBox.shrink(),
              error: (Object e, StackTrace s) => const EmptyState(message: 'Could not load transactions.'),
              data: (List<TxnView> all) {
                final List<TxnView> rows = all.where((TxnView v) => _matches(v, q)).toList();
                if (rows.isEmpty) {
                  return EmptyState(
                    message: all.isEmpty
                        ? 'Nothing recorded this month yet. Tap + to add a transaction.'
                        : 'No transactions match.',
                  );
                }
                return RaisedCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      for (int i = 0; i < rows.length; i++) ...<Widget>[
                        if (i > 0) const HairlineDivider(),
                        TxnRowFor(rows[i], dated: true, onTap: () => showTxnDetail(context, rows[i].txn.id)),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
