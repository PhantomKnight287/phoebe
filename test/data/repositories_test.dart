import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/db/tables.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/data/repositories/categories_repository.dart';
import 'package:phoebe/data/repositories/transactions_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/time.dart';

const int day = 86400000;
// 2026-12-01 00:00 UTC, a fixed "month start" for the tests.
final int monthStart = DateTime.utc(2026, 12, 1).millisecondsSinceEpoch;
final int monthEnd = DateTime.utc(2027, 1, 1).millisecondsSinceEpoch;

void main() {
  categoryAndNoteTests();
  linkedCardTests();
  late PhoebeDatabase db;
  late AccountsRepository accounts;
  late TransactionsRepository txns;
  late CategoriesRepository cats;

  setUp(() {
    db = PhoebeDatabase(NativeDatabase.memory());
    accounts = AccountsRepository(db);
    txns = TransactionsRepository(db, now: () => 1000);
    cats = CategoriesRepository(db);
  });
  tearDown(() => db.close());

  Future<int> bank(String name, {int opening = 0}) => accounts.add(
        AccountsCompanion.insert(
          name: name,
          type: AccountType.bank,
          openingBalancePaise: Value<int>(opening),
        ),
      );

  Future<AccountSummary> summaryOf(int id) async {
    final List<AccountSummary> all =
        await accounts.watchSummaries(monthStart: monthStart, monthEnd: monthEnd).first;
    return all.firstWhere((AccountSummary s) => s.account.id == id);
  }

  group('seed', () {
    test('plan §4 categories exist with spend flags', () async {
      final List<Category> all = await cats.all();
      expect(all.length, 21);
      Category named(String n) => all.firstWhere((Category c) => c.name == n);
      expect(named('Food & Dining').countsAsSpend, isTrue);
      expect(named('Investments').countsAsSpend, isTrue, reason: 'money gone until who knows when');
      expect(named('Transfers').countsAsSpend, isTrue, reason: 'an expense filed here went to someone');
      for (final String n in <String>['Income']) {
        expect(named(n).countsAsSpend, isFalse, reason: n);
      }
    });

    test('seeding twice does not duplicate', () async {
      await db.seedCategoriesIfEmpty();
      expect((await cats.all()).length, 21);
    });
  });

  group('balances', () {
    test('bank: opening + credits - debits', () async {
      final int id = await bank('HDFC', opening: 100000);
      await txns.add(NewTransaction(
          accountId: id, direction: TxnDirection.debit, amountPaise: 25000,
          occurredAt: monthStart + day, kind: TxnKind.expense));
      await txns.add(NewTransaction(
          accountId: id, direction: TxnDirection.credit, amountPaise: 500000,
          occurredAt: monthStart + 2 * day, kind: TxnKind.income));
      final AccountSummary s = await summaryOf(id);
      expect(s.balancePaise, 100000 - 25000 + 500000);
      expect(s.spentThisMonthPaise, 25000);
    });

    test('credit card: outstanding grows with spend, shrinks with payment', () async {
      final int id = await accounts.add(AccountsCompanion.insert(
          name: 'Card', type: AccountType.creditCard,
          creditLimitPaise: const Value<int?>(10000000)));
      await txns.add(NewTransaction(
          accountId: id, direction: TxnDirection.debit, amountPaise: 300000,
          occurredAt: monthStart, kind: TxnKind.expense));
      await txns.add(NewTransaction(
          accountId: id, direction: TxnDirection.credit, amountPaise: 100000,
          occurredAt: monthStart + day, kind: TxnKind.transfer));
      final AccountSummary s = await summaryOf(id);
      expect(s.isCard, isTrue);
      expect(s.balancePaise, 200000);
    });

    test('spend ignores transfers, income, other months, hidden, and non-spend categories', () async {
      final int id = await bank('A');
      final List<Category> all = await cats.all();
      final Category invest = all.firstWhere((Category c) => c.name == 'Income');
      await txns.add(NewTransaction(accountId: id, direction: TxnDirection.debit,
          amountPaise: 1000, occurredAt: monthStart, kind: TxnKind.expense));
      await txns.add(NewTransaction(accountId: id, direction: TxnDirection.debit,
          amountPaise: 2000, occurredAt: monthStart, kind: TxnKind.transfer));
      await txns.add(NewTransaction(accountId: id, direction: TxnDirection.debit,
          amountPaise: 4000, occurredAt: monthStart - day, kind: TxnKind.expense));
      await txns.add(NewTransaction(accountId: id, direction: TxnDirection.debit,
          amountPaise: 8000, occurredAt: monthStart, kind: TxnKind.expense,
          categoryId: invest.id));
      final int hidden = await txns.add(NewTransaction(accountId: id,
          direction: TxnDirection.debit, amountPaise: 16000,
          occurredAt: monthStart, kind: TxnKind.expense));
      await (db.update(db.transactions)..where((t) => t.id.equals(hidden)))
          .write(const TransactionsCompanion(isHidden: Value<bool>(true)));
      expect((await summaryOf(id)).spentThisMonthPaise, 1000);
    });

    test('archived accounts are not listed', () async {
      final int id = await bank('Old');
      await accounts.archive(id);
      expect(await accounts.watchActive().first, isEmpty);
    });
  });

  group('transactions', () {
    test('rejects non-positive amounts', () async {
      final int id = await bank('A');
      expect(
        () => txns.add(NewTransaction(accountId: id, direction: TxnDirection.debit,
            amountPaise: 0, occurredAt: 0, kind: TxnKind.expense)),
        throwsArgumentError,
      );
    });

    test('manual entry is user_edited with full confidence', () async {
      final int id = await bank('A');
      final int t = await txns.add(NewTransaction(accountId: id,
          direction: TxnDirection.debit, amountPaise: 500, occurredAt: 5,
          kind: TxnKind.expense, merchant: 'Chai'));
      final TxnView v = (await txns.watchOne(t).first)!;
      expect(v.txn.userEdited, isTrue);
      expect(v.txn.confidence, 100);
      expect(v.txn.merchantRaw, 'Chai');
      expect(v.account.name, 'A');
    });

    test('list is newest first and filters by window', () async {
      final int id = await bank('A');
      for (final int at in <int>[10, 30, 20]) {
        await txns.add(NewTransaction(accountId: id, direction: TxnDirection.debit,
            amountPaise: at, occurredAt: at, kind: TxnKind.expense));
      }
      final List<TxnView> all = await txns.watch().first;
      expect(all.map((TxnView v) => v.txn.occurredAt), <int>[30, 20, 10]);
      final List<TxnView> some = await txns.watch(from: 15, to: 30).first;
      expect(some.map((TxnView v) => v.txn.occurredAt), <int>[20]);
    });

    test('transfer makes two legs and a link, neither counted as spend', () async {
      final int a = await bank('A', opening: 100000);
      final int b = await bank('B');
      await txns.addTransfer(fromId: a, toId: b, amountPaise: 40000, occurredAt: monthStart);
      expect((await summaryOf(a)).balancePaise, 60000);
      expect((await summaryOf(b)).balancePaise, 40000);
      expect((await summaryOf(a)).spentThisMonthPaise, 0);
      expect(await db.select(db.transferLinks).get(), hasLength(1));
      expect(() => txns.addTransfer(fromId: a, toId: a, amountPaise: 1, occurredAt: 0),
          throwsArgumentError);
    });

    test('update marks user_edited and can clear the category', () async {
      final int id = await bank('A');
      final Category c = (await cats.all()).first;
      final int t = await txns.add(NewTransaction(accountId: id,
          direction: TxnDirection.debit, amountPaise: 500, occurredAt: 5,
          kind: TxnKind.expense, categoryId: c.id));
      await txns.updateFields(t, amountPaise: 900, clearCategory: true, note: 'x');
      final Txn row = (await txns.watchOne(t).first)!.txn;
      expect(row.amountPaise, 900);
      expect(row.categoryId, isNull);
      expect(row.note, 'x');
    });

    test('delete removes the row and its transfer links', () async {
      final int a = await bank('A');
      final int b = await bank('B');
      final int out = await txns.addTransfer(fromId: a, toId: b, amountPaise: 10, occurredAt: 1);
      await txns.delete(out);
      expect(await db.select(db.transferLinks).get(), isEmpty);
      expect(await txns.watchOne(out).first, isNull);
      // Both legs go, never just one.
      expect(await db.select(db.transactions).get(), isEmpty);
    });

    test('spend by category is sorted, with uncategorised as null', () async {
      final int id = await bank('A');
      final List<Category> all = await cats.all();
      final Category food = all.firstWhere((Category c) => c.name == 'Food & Dining');
      await txns.add(NewTransaction(accountId: id, direction: TxnDirection.debit,
          amountPaise: 300, occurredAt: monthStart, kind: TxnKind.expense, categoryId: food.id));
      await txns.add(NewTransaction(accountId: id, direction: TxnDirection.debit,
          amountPaise: 500, occurredAt: monthStart, kind: TxnKind.expense));
      final List<CategorySpend> out =
          await txns.watchSpendByCategory(from: monthStart, to: monthEnd).first;
      expect(out.map((CategorySpend s) => s.paise), <int>[500, 300]);
      expect(out.first.categoryId, isNull);
      expect(out.last.categoryId, food.id);
    });

    test('daily spend buckets by day', () async {
      final int id = await bank('A');
      await txns.add(NewTransaction(accountId: id, direction: TxnDirection.debit,
          amountPaise: 100, occurredAt: monthStart + 1, kind: TxnKind.expense));
      await txns.add(NewTransaction(accountId: id, direction: TxnDirection.debit,
          amountPaise: 50, occurredAt: monthStart + 2 * day + 5, kind: TxnKind.expense));
      final List<int> d = await txns.dailySpend(from: monthStart, days: 3);
      expect(d, <int>[100, 0, 50]);
    });
  });

  test('daily spend honours the category spend flag, like every other figure', () async {
    final int id = await bank('A');
    final Category invest = (await cats.all()).firstWhere((Category c) => c.name == 'Income');
    await txns.add(NewTransaction(accountId: id, direction: TxnDirection.debit,
        amountPaise: 700, occurredAt: monthStart, kind: TxnKind.expense, categoryId: invest.id));
    await txns.add(NewTransaction(accountId: id, direction: TxnDirection.debit,
        amountPaise: 100, occurredAt: monthStart, kind: TxnKind.expense));
    expect(await txns.dailySpend(from: monthStart, days: 2), <int>[100, 0]);
  });

  test('income total only counts income credits in the window', () async {
    final int id = await bank('A');
    await txns.add(NewTransaction(accountId: id, direction: TxnDirection.credit,
        amountPaise: 5000, occurredAt: monthStart, kind: TxnKind.income));
    await txns.add(NewTransaction(accountId: id, direction: TxnDirection.credit,
        amountPaise: 300, occurredAt: monthStart, kind: TxnKind.refund));
    await txns.add(NewTransaction(accountId: id, direction: TxnDirection.credit,
        amountPaise: 900, occurredAt: monthStart - day, kind: TxnKind.income));
    expect(await txns.watchIncome(from: monthStart, to: monthEnd).first, 5000);
  });
}

void linkedCardTests() {
  group('linked cards', () {
    late PhoebeDatabase db;
    late AccountsRepository repo;
    setUp(() {
      db = PhoebeDatabase(NativeDatabase.memory());
      repo = AccountsRepository(db);
    });
    tearDown(() => db.close());

    test('parseLast4List reads comma or space separated groups of four digits', () {
      expect(AccountsRepository.parseLast4List(''), <String>[]);
      expect(AccountsRepository.parseLast4List('9473'), <String>['9473']);
      expect(AccountsRepository.parseLast4List(' 9473, 9977 9473'), <String>['9473', '9977']);
      expect(AccountsRepository.parseLast4List('947'), isNull);
      expect(AccountsRepository.parseLast4List('9473,abcd'), isNull);
    });

    test('a card becomes a debit card of a bank account: link, move transactions, remove the card', () async {
      final int bank = await repo.add(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank, last4: const Value<String?>('1270')));
      final int card = await repo.add(AccountsCompanion.insert(name: 'HDFC Bank Card 9473', type: AccountType.creditCard, last4: const Value<String?>('9473')));
      final TransactionsRepository txns = TransactionsRepository(db, now: () => 1);
      final int t = await txns.add(NewTransaction(
        accountId: card, direction: TxnDirection.debit, amountPaise: 29900, occurredAt: 5, kind: TxnKind.expense));

      await repo.makeDebitCardOf(cardId: card, bankId: bank);

      expect(await repo.linkedCards(bank), <String>['9473']);
      expect((await (db.select(db.transactions)..where((Transactions x) => x.id.equals(t))).getSingle()).accountId, bank);
      expect(await repo.byId(card), isNull);
    });

    test('only a card can become a debit card, and only of a bank account', () async {
      final int bank = await repo.add(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank));
      final int other = await repo.add(AccountsCompanion.insert(name: 'Other', type: AccountType.bank));
      final int card = await repo.add(AccountsCompanion.insert(name: 'Card', type: AccountType.creditCard));
      expect(() => repo.makeDebitCardOf(cardId: other, bankId: bank), throwsArgumentError);
      expect(() => repo.makeDebitCardOf(cardId: card, bankId: card), throwsArgumentError);
    });

    test('setLinkedCards replaces the list', () async {
      final int a = await repo.add(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank));
      await repo.setLinkedCards(a, <String>['9473', '9977']);
      expect(await repo.linkedCards(a), <String>['9473', '9977']);
      await repo.setLinkedCards(a, <String>['1111']);
      expect(await repo.linkedCards(a), <String>['1111']);
    });
  });
}

void categoryAndNoteTests() {
  group('custom categories', () {
    late PhoebeDatabase db;
    late CategoriesRepository cats;
    setUp(() {
      db = PhoebeDatabase(NativeDatabase.memory());
      cats = CategoriesRepository(db);
    });
    tearDown(() => db.close());

    test('add puts a new category last', () async {
      final int id = await cats.add(name: 'Pets', icon: 'dog', colorToken: 'amber');
      final List<Category> all = await cats.all();
      expect(all.last.id, id);
      expect(all.last.countsAsSpend, isTrue);
      expect(all, hasLength(22));
    });

    test('names are unique, ignoring case and spaces', () async {
      expect(() => cats.add(name: ' groceries ', icon: 'dog', colorToken: 'amber'), throwsArgumentError);
      expect(() => cats.add(name: '  ', icon: 'dog', colorToken: 'amber'), throwsArgumentError);
    });

    test('update changes name, icon, colour and spend flag', () async {
      final int id = await cats.add(name: 'Pets', icon: 'dog', colorToken: 'amber');
      await cats.update(id, name: 'Pet care', icon: 'heart', colorToken: 'rose', countsAsSpend: false);
      final Category c = (await cats.all()).firstWhere((Category c) => c.id == id);
      expect(<Object>[c.name, c.icon, c.colorToken, c.countsAsSpend], <Object>['Pet care', 'heart', 'rose', false]);
      final String taken = (await cats.all()).first.name;
      expect(() => cats.update(id, name: taken), throwsArgumentError);
    });

    test('delete leaves its transactions uncategorised', () async {
      final int id = await cats.add(name: 'Pets', icon: 'dog', colorToken: 'amber');
      final int acc = await AccountsRepository(db).add(AccountsCompanion.insert(name: 'Cash', type: AccountType.cash));
      final int t = await TransactionsRepository(db, now: () => 1).add(NewTransaction(
          accountId: acc, direction: TxnDirection.debit, amountPaise: 100, occurredAt: 1, kind: TxnKind.expense, categoryId: id));
      await cats.delete(id);
      expect((await cats.all()).any((Category c) => c.id == id), isFalse);
      expect((await (db.select(db.transactions)..where((Transactions x) => x.id.equals(t))).getSingle()).categoryId, isNull);
    });
  });

  group('notes', () {
    test('setNote saves a note without marking the transaction user-edited', () async {
      final PhoebeDatabase db = PhoebeDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final int acc = await AccountsRepository(db).add(AccountsCompanion.insert(name: 'Cash', type: AccountType.cash));
      final int id = await db.into(db.transactions).insert(TransactionsCompanion.insert(
          accountId: acc, direction: TxnDirection.debit, amountPaise: 100, occurredAt: 1, kind: TxnKind.expense, createdAt: 1, updatedAt: 1));
      final TransactionsRepository txns = TransactionsRepository(db, now: () => 5);
      await txns.setNote(id, '  Dinner with Asha  ');
      final Txn t = await (db.select(db.transactions)..where((Transactions x) => x.id.equals(id))).getSingle();
      expect(t.note, 'Dinner with Asha');
      expect(t.userEdited, isFalse);
      expect(t.updatedAt, 5);
    });
  });

  test('monthly spend is one net figure per month, in the order asked', () async {
    final PhoebeDatabase d = PhoebeDatabase(NativeDatabase.memory());
    addTearDown(d.close);
    final int a = await d.into(d.accounts).insert(AccountsCompanion.insert(name: 'A', type: AccountType.bank));
    final TransactionsRepository r = TransactionsRepository(d);
    const MonthRange nov = MonthRange(2026, 11), dec = MonthRange(2026, 12);
    for (final (int p, int at) in <(int, int)>[(100, nov.start), (50, nov.end - 1), (7, dec.start)]) {
      await r.add(NewTransaction(accountId: a, direction: TxnDirection.debit, amountPaise: p, occurredAt: at, kind: TxnKind.expense));
    }
    expect(await r.watchMonthlySpend(const <MonthRange>[MonthRange(2026, 10), nov, dec]).first, <int>[0, 150, 7]);
  });

  test('a summary knows when the account was last used', () async {
    final PhoebeDatabase d = PhoebeDatabase(NativeDatabase.memory());
    addTearDown(d.close);
    final int a = await d.into(d.accounts).insert(AccountsCompanion.insert(name: 'A', type: AccountType.bank));
    await d.into(d.accounts).insert(AccountsCompanion.insert(name: 'B', type: AccountType.bank));
    for (final int at in <int>[5, 99, 7]) {
      await TransactionsRepository(d).add(NewTransaction(accountId: a, direction: TxnDirection.debit, amountPaise: 1, occurredAt: at, kind: TxnKind.expense));
    }
    final List<AccountSummary> s = await AccountsRepository(d).watchSummaries(monthStart: 0, monthEnd: 1).first;
    expect(s.map((AccountSummary x) => x.lastUsedAt), <int?>[99, null]);
  });
}
