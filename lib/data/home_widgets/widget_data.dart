import '../../domain/budget/budget.dart';
import '../../domain/enums.dart';
import '../../domain/money.dart';
import '../../domain/time.dart';
import '../db/database.dart';
import '../repositories/budgets_repository.dart';
import '../repositories/categorization_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/transactions_repository.dart';

/// Everything the home screen widgets draw, ready to print. Spending only:
/// anyone holding the phone can see it, so never income or balances
/// (plan §8.11). [colour] gives a category's ARGB, null for none.
Future<Map<String, Object?>> widgetData(
  PhoebeDatabase db, {
  required int now,
  required int Function(Category?) colour,
}) async {
  final bool showcase = await SettingsRepository(db).getBool(SettingsRepository.showcaseKey);
  String rupees(int paise) => showcase ? maskedAmount : formatRupees((paise / 100).round() * 100);
  final TransactionsRepository txns = TransactionsRepository(db);
  final MonthRange month = MonthRange.containing(now);
  final int spent = (await txns.watchMonthlySpend(<MonthRange>[month]).first).single;

  final int today = istStartOfDay(now);
  final int weekday = istWall(now).weekday - 1;
  final int monday = today - weekday * dayMs;
  final List<int> days = await txns.dailySpend(from: monday, days: 7);

  final List<TxnView> latest = (await txns.watch(limit: 40).first)
      .where((TxnView v) =>
          v.txn.direction == TxnDirection.debit && (v.txn.kind == TxnKind.expense || v.txn.kind == TxnKind.fee))
      .take(3)
      .toList();
  final int waiting = (await CategorizationRepository(db).watchNeedsCategory().first)
      .where((TxnView v) => v.txn.occurredAt >= now - 30 * dayMs)
      .length;
  final int? budget = (await BudgetsRepository(db).watch().first).total;
  final BudgetStatus? b =
      budget == null ? null : BudgetStatus(budget: budget, spent: spent, month: month, now: now);

  return <String, Object?>{
    'month': month.label,
    'spent': rupees(spent),
    'week': rupees(days.fold<int>(0, (int a, int d) => a + d)),
    'days': days,
    'today': weekday,
    'recent': <Map<String, Object>>[
      for (final TxnView v in latest)
        <String, Object>{
          'name': v.name.isEmpty ? (v.category?.name ?? 'Payment') : v.name,
          'amount': rupees(v.txn.amountPaise),
          'colour': colour(v.category),
        },
    ],
    'budget': b == null
        ? null
        : <String, Object>{'used': b.fraction, 'left': rupees(b.left.abs()), 'over': b.over},
    'review': waiting,
  };
}
