import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/accounts_repository.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../data/repositories/transit_repository.dart';
import '../../domain/enums.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/amounts.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/privacy.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../accounts/account_form_screen.dart';
import '../accounts/accounts_screen.dart' show updatedLabel;
import '../accounts/card_taps.dart';
import '../common/budget_line.dart';
import '../common/month_pill.dart';
import '../common/txn_format.dart';
import '../privacy/reveal.dart';
import 'txn_detail_screen.dart';

/// What Home's Income figure is made of, for the selected month.
class IncomeScreen extends StatelessWidget {
  const IncomeScreen({super.key});

  @override
  Widget build(BuildContext context) => TxnListPage(
        title: 'Income',
        empty: 'No income recorded this month.',
        private: true,
        where: (TxnView v) => v.txn.kind == TxnKind.income && v.txn.direction == TxnDirection.credit,
        amount: (TxnView v) => v.txn.amountPaise,
      );
}

/// What one category's figure in Insights is made of.
class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key, required this.categoryId, required this.name});

  /// Null for uncategorised.
  final int? categoryId;
  final String name;

  static const Set<TxnKind> _kinds = <TxnKind>{TxnKind.expense, TxnKind.fee, TxnKind.refund};

  @override
  Widget build(BuildContext context) => TxnListPage(
        title: name,
        totalLabel: 'Spent',
        empty: 'Nothing here this month.',
        under: categoryId == null
            ? null
            : (int total) => BudgetLine(categoryId: categoryId, name: name, spent: total),
        where: (TxnView v) => v.category?.id == categoryId && _kinds.contains(v.txn.kind),
        amount: (TxnView v) => v.spendHere,
      );
}

/// One account's payments in the selected month.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key, required this.accountId});
  final int accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Account? a =
        ref.watch(activeAccountsProvider).value?.where((Account a) => a.id == accountId).firstOrNull;
    final TransitCard? metro = ref
        .watch(accountSummariesProvider)
        .value
        ?.where((AccountSummary s) => s.account.id == accountId)
        .firstOrNull
        ?.transit;
    return TxnListPage(
      under: metro == null ? null : (_) => _MetroCard(metro),
      title: a == null ? '' : accountName(a),
      subtitle: (a?.last4 ?? '').isEmpty ? null : '••${a!.last4}',
      showAccount: false,
      byPayment: true,
      totalLabel: 'Spent',
      empty: 'Nothing on this account this month.',
      where: (TxnView v) => v.txn.accountId == accountId,
      amount: (TxnView v) => v.spendPaise,
      onEdit: a == null
          ? null
          : () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => AccountFormScreen(existing: a)),
              ),
    );
  }
}

/// What is on a metro card, and what is not yet.
class _MetroCard extends ConsumerWidget {
  const _MetroCard(this.card);
  final TransitCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final TextStyle small = PhoebeText.label(t);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(children: <Widget>[
            AmountText(card.chipPaise, sensitive: true, style: small),
            Text(' on the card · ${updatedLabel(card.readAt, ref.watch(clockProvider)())}', style: small),
          ]),
          if (card.waitingPaise > 0)
            Wrap(children: <Widget>[
              AmountText(card.waitingPaise, sensitive: true, style: small),
              Text(' more once you update the card at a station', style: small),
            ]),
          Text('Hold the card to the phone to add new rides.', style: PhoebeText.caption(t)),
          if (card.unexplainedPaise > 0) ...<Widget>[
            const SizedBox(height: 12),
            Text('The card was recharged, but Phoebe never saw the payment.', style: PhoebeText.body(t)),
            const SizedBox(height: 8),
            GhostKey(label: 'Add the recharge', onTap: () => askRecharge(context, ref, card)),
          ],
        ],
      ),
    );
  }
}

/// The selected month's transactions that pass [where], by day, under their
/// total. Private amounts stay hidden until unlocked (plan §8.11).
class TxnListPage extends ConsumerWidget {
  const TxnListPage({
    super.key,
    required this.title,
    required this.empty,
    required this.where,
    required this.amount,
    this.totalLabel,
    this.subtitle,
    this.showAccount = true,
    this.under,
    this.private = false,
    this.onEdit,
    this.editLabel = 'Edit account',
    this.period,
    this.byPayment = false,
  });

  /// Lists what was paid in the month, in full, wherever it counts: an
  /// account's money left when it left.
  final bool byPayment;
  final String title;
  final String empty;
  final String? totalLabel;

  /// Under the title, where it is never cut off (a card's number).
  final String? subtitle;
  final bool showAccount;

  /// Placed under the total, which it is given.
  final Widget Function(int total)? under;
  final bool private;
  final bool Function(TxnView) where;
  final int Function(TxnView) amount;
  final VoidCallback? onEdit;
  final String editLabel;

  /// Named, it replaces the month: the page then covers all time and [where]
  /// does the limiting (a trip's dates).
  final String? period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final int now = ref.watch(clockProvider)();
    final List<TxnView>? rows = ref
        .watch(period == null ? monthTransactionsProvider : allTransactionsProvider)
        .value
        ?.where(where)
        .where((TxnView v) => !byPayment || v.month == null || v.paidIn(v.month!))
        .map((TxnView v) => byPayment ? v.shownIn(null) : v)
        .toList();
    Widget key(IconData icon, String label, VoidCallback onTap) => Semantics(
          button: true,
          label: label,
          child: RaisedSurface(
            radius: 24,
            width: Dim.minTouch,
            height: Dim.minTouch,
            haptic: HapticKind.selection,
            onTap: onTap,
            child: Center(child: Icon(icon, size: 20, color: t.textPrimary)),
          ),
        );
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                key(LucideIcons.arrowLeft, 'Back', () => Navigator.of(context).pop()),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.title(t)),
                      if (subtitle != null) Text(subtitle!, style: PhoebeText.label(t)),
                    ],
                  ),
                ),
                EyeButton(onRequestReveal: () => requestReveal(context, ref)),
                if (onEdit != null) ...<Widget>[
                  const SizedBox(width: 8),
                  key(LucideIcons.pencil, editLabel, onEdit!),
                ],
              ],
            ),
            const SizedBox(height: 4),
            if (period == null)
              const Align(alignment: Alignment.centerLeft, child: MonthPill(title: true))
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(period!, style: PhoebeText.title(t)),
              ),
            if (rows != null) ...<Widget>[
              if (totalLabel != null) Text(totalLabel!, style: PhoebeText.label(t)),
              HeroAmount(rows.fold<int>(0, (int s, TxnView v) => s + amount(v)), sensitive: private),
              if (under != null) under!(rows.fold<int>(0, (int s, TxnView v) => s + amount(v))),
              if (rows.isEmpty)
                EmptyState(message: empty)
              else
                for (final DayGroup g in groupDays(rows, now))
                  ...dayGroupWidgets(g, (TxnView v) => showTxnDetail(context, v.txn.id), showAccount: showAccount),
            ],
          ],
        ),
      ),
    );
  }
}
