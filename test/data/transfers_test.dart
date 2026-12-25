import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/db/tables.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/data/repositories/categorization_repository.dart';
import 'package:phoebe/data/repositories/transactions_repository.dart';
import 'package:phoebe/data/repositories/transfers_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/time.dart';

void main() {
  late PhoebeDatabase db;
  late TransfersRepository transfers;
  late TransactionsRepository txns;
  late int bank, bank2, card;
  final int dec = fromIst(2026, 12, 1), jan = fromIst(2027, 1, 1), feb = fromIst(2027, 2, 1);

  setUp(() async {
    db = PhoebeDatabase(NativeDatabase.memory());
    transfers = TransfersRepository(db, now: () => jan);
    txns = TransactionsRepository(db);
    Future<int> acc(String n, AccountType t, String l) =>
        db.into(db.accounts).insert(AccountsCompanion.insert(name: n, type: t, last4: Value<String?>(l)));
    bank = await acc('HDFC', AccountType.bank, '1270');
    bank2 = await acc('Axis', AccountType.bank, '5555');
    card = await acc('Card', AccountType.creditCard, '2809');
  });
  tearDown(() => db.close());

  Future<int> cat(String n) async => (await (db.select(db.categories)..where((Categories c) => c.name.equals(n))).getSingle()).id;
  Future<int> put(int account, TxnDirection d, int paise, int at, {String m = '', TxnKind? kind, int? category}) =>
      db.into(db.transactions).insert(TransactionsCompanion.insert(
          accountId: account, direction: d, amountPaise: paise, occurredAt: at,
          kind: kind ?? (d == TxnDirection.debit ? TxnKind.expense : TxnKind.income),
          merchantRaw: Value<String>(m), categoryId: Value<int?>(category), confidence: Value<int>(category == null ? 0 : 85),
          createdAt: 1, updatedAt: 1));
  Future<Txn> get(int id) => (db.select(db.transactions)..where((Transactions t) => t.id.equals(id))).getSingle();
  Future<List<TransferLink>> links() => db.select(db.transferLinks).get();
  Future<int> spent(int from, int to) async =>
      (await txns.watchSpendByCategory(from: from, to: to).first).fold<int>(0, (int s, CategorySpend c) => s + c.paise);

  test('acceptance: a month of card swipes and one bill payment spends only the swipes', () async {
    final int food = await cat('Food & Dining');
    await put(card, TxnDirection.debit, 30000, dec + dayMs, m: 'ZOMATO', category: food);
    await put(card, TxnDirection.debit, 20000, dec + 2 * dayMs, m: 'SWIGGY', category: food);
    final int pay = await put(bank, TxnDirection.debit, 50000, dec + 10 * dayMs, m: 'HDFC CREDIT CARD');
    final int got = await put(card, TxnDirection.credit, 50000, dec + 11 * dayMs, kind: TxnKind.transfer);
    await transfers.apply();
    expect(await spent(dec, jan), 50000);
    expect((await get(pay)).kind, TxnKind.transfer);
    final TransferLink l = (await links()).single;
    expect((l.outTxnId, l.inTxnId, l.type, l.matchedBy), (pay, got, TransferType.ccBill, MatchedBy.auto));
    final List<AccountSummary> a = await AccountsRepository(db).watchSummaries(monthStart: dec, monthEnd: jan).first;
    expect(a.firstWhere((AccountSummary s) => s.account.id == card).balancePaise, 0);
  });

  test('applying again changes nothing; a card side seen later completes the open link', () async {
    final int pay = await put(bank, TxnDirection.debit, 100, dec, m: 'CREDIT CARD');
    await transfers.apply();
    await transfers.apply();
    expect((await links()).single.inTxnId, isNull);
    final int got = await put(card, TxnDirection.credit, 100, dec + dayMs, kind: TxnKind.transfer);
    await transfers.apply();
    expect((await links()).single.inTxnId, got);
    expect((await links()).single.outTxnId, pay);
  });

  group('undo', () {
    test('a self transfer becomes an expense and income again, and is not matched again', () async {
      final int o = await put(bank, TxnDirection.debit, 500, dec), i = await put(bank2, TxnDirection.credit, 500, dec);
      await transfers.apply();
      expect((await get(i)).kind, TxnKind.transfer);
      await transfers.unlink(i);
      await transfers.apply();
      expect(await links(), isEmpty);
      expect(((await get(o)).kind, (await get(i)).kind), (TxnKind.expense, TxnKind.income));
    });
    test('a bill payment: the bank side is an expense again, the card side stays a payment', () async {
      final int o = await put(bank, TxnDirection.debit, 500, dec, m: 'CREDIT CARD');
      final int i = await put(card, TxnDirection.credit, 500, dec, kind: TxnKind.transfer);
      await transfers.apply();
      await transfers.unlink(o);
      await transfers.apply();
      expect(await links(), isEmpty);
      expect(((await get(o)).kind, (await get(i)).kind), (TxnKind.expense, TxnKind.transfer));
    });
    test('a refund lets go of the purchase, which is untouched', () async {
      final int food = await cat('Food & Dining');
      final int o = await put(bank, TxnDirection.debit, 500, dec, m: 'ZOMATO', category: food);
      final int i = await put(bank, TxnDirection.credit, 500, dec + 1, m: 'ZOMATO');
      await transfers.apply();
      expect(((await get(i)).kind, (await get(i)).categoryId), (TxnKind.refund, food));
      await transfers.unlink(i);
      await transfers.apply();
      expect(((await get(i)).kind, (await get(i)).categoryId), (TxnKind.income, null));
      expect(((await get(o)).kind, (await get(o)).categoryId, (await get(o)).userEdited), (TxnKind.expense, food, false));
    });
    test('a wallet top-up removes the wallet side it made', () async {
      final int w = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'Paytm Wallet', type: AccountType.wallet));
      final int o = await put(bank, TxnDirection.debit, 500, dec, m: 'PAYTM WALLET');
      await transfers.apply();
      final Txn leg = (await db.select(db.transactions).get()).singleWhere((Txn t) => t.accountId == w);
      expect((leg.direction, leg.amountPaise, leg.kind), (TxnDirection.credit, 500, TxnKind.transfer));
      await transfers.unlink(o);
      await transfers.apply();
      expect((await db.select(db.transactions).get()).map((Txn t) => t.id), <int>[o]);
    });
  });

  test('marking one side as a transfer links the other at once', () async {
    final int o = await put(bank, TxnDirection.debit, 500, dec, m: 'SOMEONE'), i = await put(bank2, TxnDirection.credit, 500, dec + 2 * dayMs);
    await transfers.apply();
    expect(await links(), isEmpty);
    await transfers.setKind(i, TxnKind.transfer);
    expect((await get(o)).kind, TxnKind.transfer);
    expect((await links()).single.outTxnId, o);
    await transfers.unlink(o);
    await transfers.apply();
    expect(await links(), isEmpty, reason: 'undo still wins');
    await transfers.setKind(o, TxnKind.transfer);
    expect((await get(i)).kind, TxnKind.transfer, reason: 'changed their mind');
  });

  group('delete', () {
    test('deleting a refund keeps the purchase, and the other way round', () async {
      Future<(int, int)> pair() async {
        final int o = await put(card, TxnDirection.debit, 500, dec, m: 'X SHOP');
        final int i = await put(card, TxnDirection.credit, 500, dec + 1, m: 'X SHOP', kind: TxnKind.refund);
        await transfers.apply();
        expect(await links(), hasLength(1));
        return (o, i);
      }

      final (int o, int i) = await pair();
      await txns.delete(i);
      expect((await db.select(db.transactions).get()).map((Txn t) => t.id), <int>[o]);
      await txns.delete(o);
      final (int o2, int i2) = await pair();
      await txns.delete(o2);
      expect((await db.select(db.transactions).get()).map((Txn t) => t.id), <int>[i2]);
      expect(await links(), isEmpty);
    });
    test('deleting one side of a matched transfer keeps the other captured side', () async {
      final int o = await put(bank, TxnDirection.debit, 500, dec), i = await put(bank2, TxnDirection.credit, 500, dec);
      final int ev = await db.into(db.rawEvents).insert(RawEventsCompanion.insert(source: RawSource.sms, receivedAt: 1, body: 'x', contentHash: 'h'));
      await db.into(db.transactionSources).insert(TransactionSourcesCompanion.insert(transactionId: i, rawEventId: ev));
      await transfers.apply();
      await txns.delete(o);
      expect((await db.select(db.transactions).get()).map((Txn t) => t.id), <int>[i]);
    });
  });

  group('questions', () {
    test('yes links both sides; the answer sticks', () async {
      final int o = await put(bank, TxnDirection.debit, 500, dec, m: 'Money Transfer via HDFC Bank Online Banking');
      final int i = await put(card, TxnDirection.credit, 500, dec + dayMs, kind: TxnKind.transfer);
      await transfers.apply();
      final BillAsk q = (await transfers.watchQuestions().first).single;
      expect((q.debit.txn.id, q.credit?.txn.id), (o, i));
      await transfers.answerBill(q, isBill: true);
      expect(await transfers.watchQuestions().first, isEmpty);
      expect(((await get(o)).kind, (await links()).single.matchedBy), (TxnKind.transfer, MatchedBy.user));
    });
    test('no leaves an expense that is not asked about as a bill again', () async {
      final int o = await put(bank, TxnDirection.debit, 500, dec, m: 'CRED');
      await transfers.apply();
      await transfers.answerBill((await transfers.watchQuestions().first).single, isBill: false);
      await transfers.apply();
      expect(await transfers.watchQuestions().first, isEmpty);
      expect((await get(o)).kind, TxnKind.expense);
      expect((await CategorizationRepository(db).watchNeedsCategory().first).single.txn.id, o);
    });
    test('while asked about as a bill, it is not also asked for a category', () async {
      await put(bank, TxnDirection.debit, 500, dec, m: 'CRED');
      await transfers.apply();
      expect(await CategorizationRepository(db).watchNeedsCategory().first, isEmpty);
    });
    test('an old payment with no card side is not dug up', () async {
      await put(bank, TxnDirection.debit, 500, jan - 91 * dayMs, m: 'CRED');
      await transfers.apply();
      expect(await transfers.watchQuestions().first, isEmpty);
    });
  });

  group('spend with refunds', () {
    test('a refund reduces the month and category of the purchase, not its own', () async {
      final int food = await cat('Food & Dining');
      await put(card, TxnDirection.debit, 1000, jan - dayMs, m: 'ZOMATO', category: food);
      await put(card, TxnDirection.credit, 400, jan + dayMs, m: 'ZOMATO', kind: TxnKind.refund);
      await transfers.apply();
      expect((await txns.watchSpendByCategory(from: dec, to: jan).first).map((CategorySpend c) => (c.categoryId, c.paise)), <(int?, int)>[(food, 600)]);
      expect(await spent(jan, feb), 0);
      expect((await txns.dailySpend(from: jan - 2 * dayMs, days: 3)), <int>[0, 600, 0]);
      final List<AccountSummary> a = await AccountsRepository(db).watchSummaries(monthStart: dec, monthEnd: jan).first;
      expect(a.firstWhere((AccountSummary s) => s.account.id == card).spentThisMonthPaise, 600);
    });
    test('a refund with no known purchase reduces the month it arrived', () async {
      await put(card, TxnDirection.debit, 1000, jan + 1);
      await put(card, TxnDirection.credit, 400, jan + 2, kind: TxnKind.refund);
      expect(await spent(jan, feb), 600);
    });
    test('a refund of something that never counted changes nothing', () async {
      final int inv = await cat('Investments');
      final int o = await put(bank, TxnDirection.debit, 1000, jan + 1, m: 'GROWW', category: inv);
      final int i = await put(bank, TxnDirection.credit, 1000, jan + 2, m: 'GROWW', kind: TxnKind.refund);
      await transfers.apply();
      expect((await links()).single.outTxnId, o);
      expect((await links()).single.inTxnId, i);
      expect(await spent(jan, feb), 0);
    });
    test('the list knows what each row contributes, so day totals add up to the month', () async {
      await put(card, TxnDirection.debit, 1000, jan + 1, m: 'X SHOP');
      await put(card, TxnDirection.credit, 400, jan + 3 * dayMs, m: 'X SHOP', kind: TxnKind.refund);
      await put(card, TxnDirection.credit, 50, jan + 3 * dayMs, kind: TxnKind.refund);
      await transfers.apply();
      final List<TxnView> rows = await txns.watch(from: jan, to: feb).first;
      expect(rows.map((TxnView v) => v.spendPaise).toSet(), <int>{600, 0, -50});
      expect(rows.fold<int>(0, (int s, TxnView v) => s + v.spendPaise), await spent(jan, feb));
    });
  });

  test('a payment to one of my own UPI ids is a transfer', () async {
    await transfers.setOwnVpas('me@ybl, Other@okhdfc ');
    expect(await transfers.ownVpas(), <String>{'me@ybl', 'other@okhdfc'});
    final int o = await put(bank, TxnDirection.debit, 500, dec, m: 'me@ybl');
    await transfers.apply();
    expect((await get(o)).kind, TxnKind.transfer);
  });

  test('a kind the user sets sticks', () async {
    final int o = await put(bank, TxnDirection.debit, 500, dec, m: 'CREDIT CARD');
    await transfers.setKind(o, TxnKind.fee);
    await transfers.apply();
    expect((await get(o)).kind, TxnKind.fee);
  });

  test('an expense counts whatever its category says about transfers; a real transfer never does', () async {
    await put(bank, TxnDirection.debit, 2000000, dec, m: 'SHREE RAJENDRA GAYK', category: await cat('Transfers'));
    await put(bank, TxnDirection.debit, 500, dec, kind: TxnKind.transfer);
    expect(await spent(dec, jan), 2000000);
  });

  test('being filed under Transfers does not stop two own accounts from being matched', () async {
    await put(bank, TxnDirection.debit, 500, dec, m: 'ME', category: await cat('Transfers'));
    await put(bank2, TxnDirection.credit, 500, dec);
    await transfers.apply();
    expect((await links()).single.type, TransferType.selfTransfer);
  });
}
