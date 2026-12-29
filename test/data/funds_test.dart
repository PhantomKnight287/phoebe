import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/data/repositories/funds_repository.dart';
import 'package:phoebe/data/repositories/groups_repository.dart';
import 'package:phoebe/data/repositories/transactions_repository.dart';
import 'package:phoebe/domain/enums.dart';

void main() {
  late PhoebeDatabase db;
  late FundsRepository repo;
  late int bank, travelGroup, travelCat;
  int now = 1000;

  setUp(() async {
    now = 1000;
    db = PhoebeDatabase(NativeDatabase.memory());
    repo = FundsRepository(db, now: () => now);
    bank = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'B', type: AccountType.bank, openingBalancePaise: const Value<int>(10000)));
    travelGroup = (await GroupsRepository(db).watch().first).groups.firstWhere((Group g) => g.name == 'Travel').id;
    travelCat = (await db.select(db.categories).get()).firstWhere((Category c) => c.name == 'Travel').id;
  });
  tearDown(() => db.close());

  Future<int> fund(String n, {int? group, SpendMode mode = SpendMode.ask}) =>
      repo.save(name: n, icon: 'plane', colorToken: 'teal', linkedGroupId: group, spendMode: mode);
  Future<int> spend(int p, {int? at, int? cat}) => db.into(db.transactions).insert(TransactionsCompanion.insert(
      accountId: bank, direction: TxnDirection.debit, amountPaise: p, occurredAt: at ?? now, kind: TxnKind.expense,
      categoryId: Value<int?>(cat), createdAt: 1, updatedAt: 1));
  Future<FundBook> book() => repo.watch().first;
  Future<int> bal(int f) async => (await book()).balanceOf(f);

  test('add, take out, move: move is both sides or neither', () async {
    final int a = await fund('Travel'), b = await fund('Medical');
    await repo.add(a, 1000);
    await repo.takeOut(a, 100);
    await repo.move(from: a, to: b, paise: 300);
    expect((await bal(a), await bal(b)), (600, 300));
    await expectLater(repo.move(from: a, to: 999, paise: 50), throwsA(anything));
    expect(await bal(a), 600);
    expect(() => repo.takeOut(a, 601), throwsArgumentError);
    expect(() => repo.move(from: a, to: b, paise: 601), throwsArgumentError);
    expect(() => repo.add(a, 0), throwsArgumentError);
  });

  test('paying from a fund lowers it, and the expense still counts as spending', () async {
    final int f = await fund('Travel');
    await repo.add(f, 10000);
    final int t = await spend(8000, cat: travelCat);
    await repo.pay(f, t);
    expect(await bal(f), 2000);
    expect((await TransactionsRepository(db).watchSpendByCategory(from: 0, to: 9999).first).single.paise, 8000);
    expect((await book()).paidFor(t)!.fundId, f);
    // Paying again from another fund moves it, never doubles.
    final int g = await fund('Medical');
    await repo.add(g, 9000);
    await repo.pay(g, t);
    expect((await bal(f), await bal(g)), (10000, 1000));
  });

  test('a fund pays at most what it has', () async {
    final int f = await fund('Travel');
    await repo.add(f, 3000);
    final int t = await spend(8000);
    await repo.pay(f, t);
    expect((await bal(f), (await book()).paidFor(t)!.amountPaise), (0, 3000));
  });

  test('deleting the expense, or undoing it, gives the money back', () async {
    final int f = await fund('Travel');
    await repo.add(f, 5000);
    final int t = await spend(2000);
    await repo.pay(f, t);
    await TransactionsRepository(db).delete(t);
    expect(await bal(f), 5000);
    final int u = await spend(1000);
    await repo.pay(f, u);
    await repo.unpay(u);
    expect(await bal(f), 5000);
  });

  group('linked to a group', () {
    test('ask: only new payments, once each, and "no" is remembered', () async {
      await spend(100, at: 500, cat: travelCat); // before the link
      final int f = await fund('Travel', group: travelGroup);
      await repo.add(f, 10000);
      final int t = await spend(8000, at: 2000, cat: travelCat), u = await spend(50, at: 2001, cat: travelCat);
      await spend(70, at: 2002);
      expect((await repo.watchQuestions().first).map((FundAsk q) => q.payment.txn.id), <int>[u, t]);
      await repo.decline(u);
      await repo.pay(f, t);
      expect(await repo.watchQuestions().first, isEmpty);
      expect(await bal(f), 2000);
    });
    test('auto: pays by itself, as far as the money goes', () async {
      final int f = await fund('Travel', group: travelGroup, mode: SpendMode.auto);
      await repo.add(f, 1000);
      final int t = await spend(800, at: 2000, cat: travelCat), u = await spend(500, at: 2001, cat: travelCat);
      await repo.applyAutomatic();
      await repo.applyAutomatic();
      final FundBook b = await book();
      expect((b.balanceOf(f), b.paidFor(t)!.amountPaise, b.paidFor(u)!.amountPaise), (0, 800, 200));
    });
    test('auto: undoing a payment is not undone by the next run', () async {
      final int f = await fund('Travel', group: travelGroup, mode: SpendMode.auto);
      await repo.add(f, 1000);
      final int t = await spend(800, at: 2000, cat: travelCat);
      await repo.applyAutomatic();
      await repo.unpay(t);
      await repo.applyAutomatic();
      expect(await bal(f), 1000);
    });
    test('never: nothing happens', () async {
      await repo.add(await fund('Travel', group: travelGroup, mode: SpendMode.never), 1000);
      await spend(800, at: 2000, cat: travelCat);
      await repo.applyAutomatic();
      expect(await repo.watchQuestions().first, isEmpty);
      expect((await book()).setAside, 1000);
    });
  });

  test('free money is bank, wallet and cash less funds; cards do not count, and it can go negative', () async {
    final int c = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'C', type: AccountType.creditCard, openingBalancePaise: const Value<int>(777)));
    expect(c, greaterThan(0));
    final int f = await fund('Travel');
    await repo.add(f, 4000);
    final List<AccountSummary> a = await AccountsRepository(db).watchSummaries(monthStart: 0, monthEnd: 1).first;
    expect(moneyYouHave(a), 10000);
    expect(moneyYouHave(a) - (await book()).setAside, 6000);
    await repo.add(f, 7000);
    expect(moneyYouHave(a) - (await book()).setAside, -1000);
  });

  test('a reserve stays in its account: never usable, and never made up for by another account', () async {
    Future<void> put(AccountType type, int balance, int reserve) => db.into(db.accounts).insert(AccountsCompanion.insert(
        name: '$balance', type: type, openingBalancePaise: Value<int>(balance), reservePaise: Value<int>(reserve)));
    await put(AccountType.bank, 5000, 2000);
    await put(AccountType.wallet, 300, 1000); // Has less than it should keep.
    await put(AccountType.cash, 700, 700);
    await put(AccountType.bank, -400, 1000); // Overdrawn: nothing to hold back.
    await put(AccountType.creditCard, 900, 900);
    final List<AccountSummary> a = await AccountsRepository(db).watchSummaries(monthStart: 0, monthEnd: 1).first;
    expect(a.map((AccountSummary s) => (s.reservedPaise, s.usablePaise)).take(5),
        <Object>[(0, 10000), (2000, 3000), (300, 0), (700, 0), (0, -400)]);
    expect(a.last.reservedPaise, 0, reason: 'cards have no reserve');
    expect((moneyYouHave(a), moneyReserved(a), moneyYouCanUse(a)), (15600, 3000, 12600));
  });

  test('allocating is all or nothing, and deleting a fund frees its money', () async {
    final int a = await fund('Travel'), b = await fund('Medical');
    await repo.allocate(<int, int>{a: 600, b: 0});
    expect((await bal(a), await bal(b)), (600, 0));
    await repo.move(from: a, to: b, paise: 100);
    await repo.delete(a);
    final FundBook k = await book();
    expect((k.funds.length, k.setAside), (1, 100));
    expect(() => fund('medical'), throwsArgumentError);
  });
}
