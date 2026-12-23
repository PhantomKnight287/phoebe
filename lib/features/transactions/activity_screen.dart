import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/enums.dart';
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
import 'txn_detail_sheet.dart';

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
    final String hay = '${v.txn.merchantRaw} ${v.txn.note} ${v.category?.name ?? ''} ${v.account.name}'
        .toLowerCase();
    return hay.contains(q) || '${v.txn.amountPaise ~/ 100}'.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<TxnView>> txns = ref.watch(monthTransactionsProvider);
    final List<Account> accounts = ref.watch(activeAccountsProvider).asData?.value ?? const <Account>[];
    final List<Category> cats = ref.watch(categoriesProvider).asData?.value ?? const <Category>[];
    final int now = ref.watch(clockProvider)();
    final String q = _search.text.trim().toLowerCase();

    final Account? acc = accounts.where((Account a) => a.id == _accountId).firstOrNull;
    final Category? cat = cats.where((Category c) => c.id == _categoryId).firstOrNull;

    return SafeArea(
      bottom: false,
      child: Column(
        children: <Widget>[
          ScreenHeader(
            title: 'Activity',
            trailing: <Widget>[
              EyeButton(onRequestReveal: () => requestReveal(context, ref)),
              const MonthPill(),
            ],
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
          Expanded(
            child: txns.when(
              loading: () => const SizedBox.shrink(),
              error: (Object e, StackTrace s) =>
                  const Center(child: EmptyState(message: 'Could not load transactions.')),
              data: (List<TxnView> all) {
                final List<DayGroup> days =
                    groupDays(all.where((TxnView v) => _matches(v, q)).toList(), now);
                if (days.isEmpty) {
                  return Center(
                    child: EmptyState(
                      message: all.isEmpty
                          ? 'Nothing recorded this month yet. Tap + to add a transaction.'
                          : 'No transactions match.',
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 24),
                  itemCount: days.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (BuildContext c, int i) => RaisedCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: dayGroupWidgets(
                        days[i],
                        (TxnView v) => showTxnDetail(context, v.txn.id),
                      ),
                    ),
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
