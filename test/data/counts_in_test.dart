import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/data/repositories/transactions_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/spend/counts_in.dart';
import 'package:phoebe/domain/time.dart';

void main() {
  late PhoebeDatabase db;
  late TransactionsRepository repo;
  late int acc, travel;
  const MonthRange nov = MonthRange(2026, 11), dec = MonthRange(2026, 12), jan = MonthRange(2027, 1);
  final int paidAt = fromIst(2026, 11, 28, 9);

  setUp(() async {
    db = PhoebeDatabase(NativeDatabase.memory());
    repo = TransactionsRepository(db);
    acc = await AccountsRepository(db).add(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank));
    travel = (await db.select(db.categories).get()).firstWhere((Category c) => c.name == 'Travel').id;
  });
  tearDown(() => db.close());

  Future<int> pay(int paise, {int? at, CountsIn? counts}) => repo.add(NewTransaction(
      accountId: acc, direction: TxnDirection.debit, amountPaise: paise, occurredAt: at ?? paidAt,
      kind: TxnKind.expense, categoryId: travel, countsIn: counts));

  /// Total, category and list must tell one story.
  Future<List<int>> months() async {
    final List<int> totals = await repo.watchMonthlySpend(const <MonthRange>[nov, dec, jan]).first;
    for (final (int i, MonthRange m) in <MonthRange>[nov, dec, jan].indexed) {
      final List<CategorySpend> cats = await repo.watchSpendByCategory(from: m.start, to: m.end).first;
      expect(cats.fold<int>(0, (int s, CategorySpend c) => s + c.paise), totals[i], reason: 'categories of ${m.label}');
      final List<TxnView> rows = await repo.watchMonth(m).first;
      expect(rows.fold<int>(0, (int s, TxnView v) => s + v.spendIn(m)), totals[i], reason: 'list of ${m.label}');
    }
    return totals;
  }

  test('moved to December: gone from November, there in December, paid when it was', () async {
    final int id = await pay(100000);
    await pay(5000, at: fromIst(2026, 12, 3));
    expect(await months(), <int>[100000, 5000, 0]);
    await repo.setCountsIn(id, const CountsIn(dec));
    expect(await months(), <int>[0, 105000, 0]);
    // The payment itself: the day, the balance, the account's own month.
    expect(await repo.dailySpend(from: fromIst(2026, 11, 28), days: 1), <int>[100000]);
    final AccountSummary s = (await AccountsRepository(db).watchSummaries(monthStart: nov.start, monthEnd: nov.end).first).single;
    expect((s.balancePaise, s.spentThisMonthPaise), (-105000, 100000));
    // Listed in both months.
    expect((await repo.watchMonth(nov).first).map((TxnView v) => v.txn.id), <int>[id]);
    expect(await repo.watchMonth(dec).first, hasLength(2));
    await repo.setCountsIn(id, null);
    expect(await months(), <int>[100000, 5000, 0]);
  });

  test('spread over three months, less a refund that came later', () async {
    final int id = await pay(100001, counts: const CountsIn(nov, months: 3));
    expect((await months()).fold<int>(0, (int a, int b) => a + b), 100001);
    final int back = await db.into(db.transactions).insert(TransactionsCompanion.insert(
        accountId: acc, direction: TxnDirection.credit, amountPaise: 10000, occurredAt: fromIst(2026, 12, 20),
        kind: TxnKind.refund, categoryId: Value<int?>(travel), createdAt: 1, updatedAt: 1));
    await db.into(db.transferLinks).insert(TransferLinksCompanion.insert(
        outTxnId: id, inTxnId: Value<int?>(back), type: TransferType.refund, matchedBy: MatchedBy.auto, createdAt: 1));
    final List<int> m = await months();
    expect(m.fold<int>(0, (int a, int b) => a + b), 90001);
    expect(m, everyElement(inInclusiveRange(30000, 30001)));
  });

  test('a list notices the change by itself, and setting it does not count as editing', () async {
    final int id = await pay(100);
    await db.customStatement('UPDATE transactions SET user_edited = 0');
    final Future<void> seen = expectLater(
        repo.watchMonth(dec).map((List<TxnView> r) => r.length), emitsInOrder(<Object>[0, 1]));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await repo.setCountsIn(id, const CountsIn(dec));
    await seen;
    expect((await db.select(db.transactions).getSingle()).userEdited, isFalse);
  });
}
