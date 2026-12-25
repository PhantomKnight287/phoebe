import 'package:material_ui/material_ui.dart';

import '../../data/account_label.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/enums.dart';
import '../../domain/spend/counts_in.dart';
import '../../domain/time.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/rows.dart';
import 'vendor_logo.dart';
import '../../ui/showcase.dart';

export '../../data/account_label.dart';

String kindLabel(TxnKind k) => switch (k) {
  TxnKind.expense => 'Expense',
  TxnKind.income => 'Income',
  TxnKind.transfer => 'Transfer',
  TxnKind.refund => 'Refund',
  TxnKind.fee => 'Fee',
  TxnKind.cashback => 'Cashback',
};

/// Merchant, else the note, else the category, else the kind.
String txnTitle(TxnView v) {
  if (v.name.isNotEmpty) return v.name;
  if (v.txn.note.trim().isNotEmpty) return showText(v.txn.note.trim());
  return v.category?.name ?? kindLabel(v.txn.kind);
}

IconData txnIcon(TxnView v) => v.category != null
    ? categoryIcon(v.category!.icon)
    : (v.txn.kind == TxnKind.transfer ? LucideIcons.arrowLeftRight : LucideIcons.circleEllipsis);

Color txnColor(PhoebeTokens t, TxnView v) =>
    t.category(v.category?.colorToken ?? 'slate');

/// Private amounts (plan §8.11): income. Refunds, cashback and the user's
/// own transfers say nothing about what they earn.
bool isPrivateAmount(TxnView v) => v.txn.kind == TxnKind.income;

/// A [TxnRow] for [view].
class TxnRowFor extends StatelessWidget {
  const TxnRowFor(this.view, {super.key, this.onTap, this.dated = false, this.showAccount = true});
  final TxnView view;

  /// Shows the date at the right, for lists without day headers.
  final bool dated;

  /// Off where every row is the same account.
  final bool showAccount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final CountsIn? counts = view.countsIn;
    final int? part = view.month == null ? null : counts?.partOf(view.month!);
    // Listed where it was paid, but counted somewhere else.
    final bool elsewhere = counts != null && view.month != null && part == null;
    final String? note = counts == null
        ? null
        : part == null
            ? 'Counts in ${counts.label}'
            : <String>[
                if (!view.paidIn(view.month!)) 'Paid ${dayMonthLabel(view.txn.occurredAt)}',
                if (counts.spread) '${part + 1} of ${counts.months}',
              ].join(' · ');
    return TxnRow(
      title: txnTitle(view),
      caption: '${view.txn.kind == TxnKind.transfer ? 'Transfer · ' : ''}'
          '${<String>[
            if (note != null && note.isNotEmpty) note,
            if (showAccount) accountLabel(view.account),
            if (!dated) timeLabel(view.txn.occurredAt),
          ].join(' · ')}',
      date: dated ? dayMonthLabel(view.txn.occurredAt) : null,
      paise: part == null ? view.txn.amountPaise : counts!.shareOf(view.txn.amountPaise, view.month!),
      icon: txnIcon(view),
      iconColor: txnColor(t, view),
      leading: VendorLogo(
        view,
        fallback: CategoryIconButton(icon: txnIcon(view), color: txnColor(t, view), size: 36),
      ),
      credit: view.txn.direction == TxnDirection.credit,
      sensitive: isPrivateAmount(view),
      transfer: view.txn.kind == TxnKind.transfer || elsewhere,
      onTap: onTap,
    );
  }
}

/// One calendar day (IST) of transactions.
class DayGroup {
  const DayGroup(this.label, this.spentPaise, this.rows);
  final String label;

  /// Spend only, never income, so the header cannot leak a salary.
  final int spentPaise;
  final List<TxnView> rows;
}

/// Newest-first rows grouped by IST day.
List<DayGroup> groupDays(List<TxnView> rows, int nowMs) {
  final List<DayGroup> out = <DayGroup>[];
  int i = 0;
  while (i < rows.length) {
    final int day = istStartOfDay(rows[i].txn.occurredAt);
    final List<TxnView> group = <TxnView>[];
    while (i < rows.length && istStartOfDay(rows[i].txn.occurredAt) == day) {
      group.add(rows[i]);
      i++;
    }
    final int spent = group.fold<int>(0, (int s, TxnView v) => s + v.spendHere);
    out.add(DayGroup(dayLabel(group.first.txn.occurredAt, nowMs), spent, group));
  }
  return out;
}

/// A day's header and rows, as widgets to place inside a card's column.
List<Widget> dayGroupWidgets(DayGroup g, void Function(TxnView) onTap, {bool showAccount = true}) => <Widget>[
      DayHeader(label: g.label, totalPaise: g.spentPaise > 0 ? g.spentPaise : null),
      for (final TxnView v in g.rows) TxnRowFor(v, onTap: () => onTap(v), showAccount: showAccount),
    ];
