import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/db/tables.dart';
import 'package:phoebe/data/inbox/inbox_processor.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/data/repositories/credit_lines_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/parsing/parsers/all.dart';
import 'package:phoebe/domain/parsing/raw_message.dart';
import 'package:phoebe/domain/parsing/registry.dart';
import 'package:phoebe/domain/time.dart';

void main() {
  late PhoebeDatabase db;
  late CreditLinesRepository lines;
  late AccountsRepository accounts;
  late InboxProcessor proc;
  int at = fromIst(2026, 12, 20, 10);
  final int from = fromIst(2026, 12, 1), to = fromIst(2027, 1, 1);

  setUp(() {
    db = PhoebeDatabase(NativeDatabase.memory());
    lines = CreditLinesRepository(db, now: () => 1);
    accounts = AccountsRepository(db);
    proc = InboxProcessor(db, ParserRegistry(allParsers), now: () => to);
    at = fromIst(2026, 12, 20, 10);
  });
  tearDown(() => db.close());

  RawMessage sms(String body) => RawMessage(source: RawSource.sms, origin: 'AX-AXISBK-S', receivedAt: at += 60000, body: body);
  // The shapes of the committed Axis fixtures.
  Future<void> spend(String card, String rs, String left, {String m = 'District Mo'}) async {
    final DateTime w = istWall(at + 60000);
    String two(int n) => n.toString().padLeft(2, '0');
    await proc.importMessages(<RawMessage>[
      sms('Spent INR $rs \nusing Axis Bank Credit Card no. XX$card on ${two(w.day)}-${two(w.month)}-26 ${two(w.hour)}:${two(w.minute)}:00 IST at \n$m. \n'
          'Avl limit: INR $left. Not you? SMS BLOCK $card to +919951860002.'),
    ]);
  }
  Future<void> pay(String card, String rs) async => proc.importMessages(<RawMessage>[
        sms('Payment of INR $rs has been received towards your Axis Bank Credit Card XX$card on 20-12-26 - Axis Bank'),
      ]);
  Future<int> id(String last4) async =>
      (await (db.select(db.accounts)..where((Accounts a) => a.last4.equals(last4))).getSingle()).id;
  Future<List<AccountEntry>> entries() async =>
      groupEntries(await accounts.watchSummaries(monthStart: from, monthEnd: to).first);

  test('acceptance: Axis 6478 and add-on 3101 on one line', () async {
    await spend('6478', '1000.00', '99000.00');
    await spend('3101', '2500.50', '96499.50');
    await lines.share(await id('6478'), await id('3101'));
    await lines.update((await db.select(db.creditLines).getSingle()).copyWith(limitPaise: const Value<int?>(10000000), dueDay: const Value<int?>(5)));

    AccountEntry e = (await entries()).single;
    expect(e.members, hasLength(2));
    expect((e.standing.owed, e.standing.left, e.dueDay), (350050, 9649950, 5));

    await spend('6478', '499.50', '96000.00');
    e = (await entries()).single;
    expect(e.standing.left, 9600000);

    await pay('6478', '4000.00');
    e = (await entries()).single;
    expect((e.standing.owed, e.standing.left), (0, 10000000));
  });

  test('a card on its own uses its own limit and due day', () async {
    await db.into(db.accounts).insert(AccountsCompanion.insert(
        name: 'C', type: AccountType.creditCard, creditLimitPaise: const Value<int?>(1000), openingBalancePaise: const Value<int>(250), dueDay: const Value<int?>(9)));
    final AccountEntry e = (await entries()).single;
    expect((e.line, e.standing.left, e.standing.used, e.dueDay), (null, 750, 0.25, 9));
  });

  test('messages stored before limits were read are read again, once', () async {
    await spend('6478', '1000.00', '99000.00');
    await db.update(db.transactions).write(const TransactionsCompanion(availableLimitPaise: Value<int?>(null)));
    await (db.delete(db.syncState)..where((SyncState s) => s.key.equals(InboxProcessor.limitsReadKey))).go();
    await proc.processPending();
    expect((await db.select(db.transactions).getSingle()).availableLimitPaise, 9900000);
  });

  group('bills', () {
    RawMessage bill(String total) => sms('Your statement for Axis Bank Credit Card no. XX6478 is generated.\n'
        'Due on: 05-01-27\nTotal amt: INR  Dr. $total\nMin amt due: INR  Dr. 297.00\nPay at axis.bank.in/ccpaynow');
    Future<void> settle() async => proc.processPending();

    test('a bill is no transaction; with the available limit it proves the limit and fills in the days', () async {
      await spend('6478', '1598.00', '53690.35');
      await proc.importMessages(<RawMessage>[bill('32309.65')]);
      expect(await db.select(db.transactions).get(), hasLength(1));
      final AccountEntry e = (await entries()).single;
      expect((e.standing.owed, e.standing.left, e.standing.limit), (3230965, 5369035, 8600000));
      final Account a = (await accounts.byId(await id('6478')))!;
      expect((a.creditLimitPaise, a.statementDay, a.dueDay), (8600000, 20, 5));
    });

    test('one bill by SMS and email, and again a day later, never undoes a payment', () async {
      RawMessage px(RawSource s, String from, int when, String body) => RawMessage(source: s, origin: from, receivedAt: when, body: body);
      final int day = fromIst(2026, 12, 18, 9);
      const String mail = 'Your Pixel Play Credit Card E-Statement generated\nDear Customer,\nTotal Amount Due\n₹4501.45\n'
          'Minimum Amount Due\n₹394.69\nPayment Due Date\n06-01-2027\nKindly be informed';
      await db.into(db.accounts).insert(AccountsCompanion.insert(
          name: 'Pixel Play', type: AccountType.creditCard, last4: const Value<String?>('2809'), creditLimitPaise: const Value<int?>(1000000)));
      await proc.importMessages(<RawMessage>[
        px(RawSource.sms, 'JM-PAYZAP-S', day, 'HDFC Bank Pixel Credit Card xx2809 \nStatement Total Amount Due Rs 4501.45.\n'
            'Min Amount Due Rs 394.69\nDue By: 06-01-2027\nNet CashPoints Earned: 42\nView statement: https://x'),
        px(RawSource.email, 'alerts@hdfcbank.net', day + 60000, mail),
        px(RawSource.email, 'alerts@hdfcbank.net', day + 7200000,
            'Dear Customer,\nWe have received payment of INR 4501.45 on your Pixel Play credit card on 18/12/26 11:00.\nSincerely,'),
        px(RawSource.email, 'alerts@hdfcbank.net', day + dayMs, mail),
      ]);
      expect(await db.select(db.owedMarks).get(), hasLength(1));
      final AccountEntry e = (await entries()).single;
      expect((e.standing.owed, e.standing.left), (0, 1000000));
    });

    group('paid', () {
      final int now = fromIst(2027, 1, 2, 12);
      Future<bool> paid([int? when]) async => (await entries()).singleWhere((AccountEntry e) => e.isCard).billPaid(when ?? now);

      test('only once the whole bill is paid, and only for that bill', () async {
        await proc.importMessages(<RawMessage>[bill('5000.50')]);
        expect(await paid(), isFalse);
        await pay('6478', '3000.00');
        expect(await paid(), isFalse, reason: 'part of it');
        await pay('6478', '2000.00');
        expect(await paid(), isTrue, reason: 'people leave out the paise');
        expect(await paid(fromIst(2027, 1, 5, 23)), isTrue, reason: 'on the due day');
        expect(await paid(fromIst(2027, 1, 6)), isFalse, reason: 'the next bill');
      });

      test('spending after the bill does not make it unpaid', () async {
        await proc.importMessages(<RawMessage>[bill('5000.00')]);
        await pay('6478', '5000.00');
        await spend('6478', '900.00', '50000.00');
        expect(await paid(), isTrue);
      });

      test('a payment before the bill, and a refund after it, do not pay it', () async {
        await pay('6478', '5000.00');
        await proc.importMessages(<RawMessage>[bill('5000.00')]);
        await db.into(db.transactions).insert(TransactionsCompanion.insert(
            accountId: await id('6478'), direction: TxnDirection.credit, amountPaise: 500000, occurredAt: at + 60000, kind: TxnKind.refund, createdAt: 1, updatedAt: 1));
        expect(await paid(), isFalse);
      });

      test('the bank debit is enough while the card has not confirmed it, if it is exactly the bill', () async {
        await proc.importMessages(<RawMessage>[bill('5000.00')]);
        final int bank = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'B', type: AccountType.bank));
        Future<void> debit(int paise) async {
          final int t = await db.into(db.transactions).insert(TransactionsCompanion.insert(
              accountId: bank, direction: TxnDirection.debit, amountPaise: paise, occurredAt: at + 60000, kind: TxnKind.transfer, createdAt: 1, updatedAt: 1));
          await db.into(db.transferLinks).insert(TransferLinksCompanion.insert(outTxnId: t, type: TransferType.ccBill, matchedBy: MatchedBy.auto, createdAt: 1));
        }

        await debit(700000);
        expect(await paid(), isFalse, reason: 'some other card');
        await debit(500000);
        expect(await paid(), isTrue);
      });

      test('without a bill message, from what is owed and the statement day', () async {
        final int c = await db.into(db.accounts).insert(AccountsCompanion.insert(
            name: 'C', type: AccountType.creditCard, openingBalancePaise: const Value<int>(300000), statementDay: const Value<int?>(20), dueDay: const Value<int?>(5)));
        Future<void> put(int paise, TxnDirection d, TxnKind k, int when) => db.into(db.transactions).insert(
            TransactionsCompanion.insert(accountId: c, direction: d, amountPaise: paise, occurredAt: when, kind: k, createdAt: 1, updatedAt: 1));
        await put(50000, TxnDirection.debit, TxnKind.expense, fromIst(2026, 12, 25));
        expect(await paid(), isFalse);
        await put(100000, TxnDirection.credit, TxnKind.transfer, fromIst(2026, 12, 30));
        expect(await paid(), isFalse);
        await put(200000, TxnDirection.credit, TxnKind.transfer, fromIst(2027, 1, 1));
        expect(await paid(), isTrue);
      });
    });

    test('a limit the user types later is theirs until newer proof', () async {
      await spend('6478', '1598.00', '53690.35');
      await proc.importMessages(<RawMessage>[bill('32309.65')]);
      final Account a = (await accounts.byId(await id('6478')))!;
      await accounts.update(a.copyWith(creditLimitPaise: const Value<int?>(9000000), limitAt: Value<int?>(to)));
      await settle();
      expect((await accounts.byId(a.id))!.creditLimitPaise, 9000000);
    });

    test('messages alone, with no bill or limit, give no number', () async {
      await pay('6478', '4000.00');
      final AccountEntry e = (await entries()).single;
      expect((e.standing.owed, e.standing.left), (null, null));
    });

    test('a bill for a card the user archived stays out', () async {
      await pay('6478', '4000.00');
      await accounts.archive(await id('6478'));
      await proc.importMessages(<RawMessage>[bill('100.00')]);
      expect(await db.select(db.accounts).get(), hasLength(1));
      expect(await db.select(db.owedMarks).get(), isEmpty);
    });

    test('a card with bills can become a debit card', () async {
      await proc.importMessages(<RawMessage>[bill('100.00')]);
      final int bank = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'B', type: AccountType.bank));
      await accounts.addDebitCard(last4: '6478', bankId: bank);
      expect(await accounts.linkedCards(bank), <String>['6478']);
      expect(await db.select(db.owedMarks).get(), isEmpty);
    });
  });

  group('sharing', () {
    Future<int> card(String l, {int? limit, int? due}) => db.into(db.accounts).insert(AccountsCompanion.insert(
        name: 'Card $l', type: AccountType.creditCard, last4: Value<String?>(l), creditLimitPaise: Value<int?>(limit), dueDay: Value<int?>(due)));

    test('the line starts from what the cards had; a third card joins it', () async {
      final int a = await card('1111'), b = await card('2222', limit: 500, due: 7), c = await card('3333', limit: 9);
      await lines.share(a, b);
      final CreditLine l = await db.select(db.creditLines).getSingle();
      expect((l.limitPaise, l.dueDay), (500, 7));
      await lines.share(c, a);
      expect(await db.select(db.creditLines).get(), hasLength(1));
      expect((await db.select(db.accounts).get()).every((Account x) => x.creditLineId == l.id), isTrue);
    });
    test('when one card is left the line goes and that card keeps the limit', () async {
      final int a = await card('1111'), b = await card('2222', limit: 500, due: 7);
      await lines.share(a, b);
      await lines.leave(b);
      expect(await db.select(db.creditLines).get(), isEmpty);
      final Account left = (await accounts.byId(a))!;
      expect((left.creditLineId, left.creditLimitPaise, left.dueDay), (null, 500, 7));
    });
    test('a member turned into a debit card leaves no broken line behind', () async {
      final int bank = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'B', type: AccountType.bank));
      final int a = await card('1111'), b = await card('2222', limit: 500);
      await lines.share(a, b);
      await accounts.makeDebitCardOf(cardId: b, bankId: bank);
      expect(await db.select(db.creditLines).get(), isEmpty);
      expect((await accounts.byId(a))!.creditLineId, isNull);
    });
    test('only cards can share', () async {
      final int bank = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'B', type: AccountType.bank));
      expect(() async => lines.share(await card('1111'), bank), throwsArgumentError);
    });
  });

  group('suggestion', () {
    test('two cards of one bank with one falling limit are offered, never joined by themselves', () async {
      await spend('6478', '1000.00', '99000.00');
      await spend('3101', '2500.00', '96500.00');
      final ShareSuggestion s = (await lines.watchSuggestions().first).single;
      expect(<String?>{s.a.last4, s.b.last4}, <String>{'6478', '3101'});
      expect(await db.select(db.creditLines).get(), isEmpty);
      await lines.share(s.a.id, s.b.id);
      expect(await lines.watchSuggestions().first, isEmpty);
    });
    test('"not shared" is remembered', () async {
      await spend('6478', '1000.00', '99000.00');
      await spend('3101', '2500.00', '96500.00');
      await lines.dismiss((await lines.watchSuggestions().first).single);
      expect(await lines.watchSuggestions().first, isEmpty);
    });
    test('separate limits are not offered', () async {
      await spend('6478', '1000.00', '99000.00');
      await spend('3101', '2500.00', '40000.00');
      expect(await lines.watchSuggestions().first, isEmpty);
    });
  });

  group('foreign currency', () {
    Future<void> spendUsd(String usd, String left, {String m = 'ANTHROPIC*'}) async {
      final DateTime w = istWall(at + 60000);
      String two(int n) => n.toString().padLeft(2, '0');
      await proc.importMessages(<RawMessage>[
        sms('Spent USD $usd \nusing Axis Bank Credit Card no. XX6478 on ${two(w.day)}-${two(w.month)}-26 ${two(w.hour)}:${two(w.minute)}:00 IST at \n$m. \n'
            'Avl limit: INR $left. Not you? SMS BLOCK 6478 to +919951860002.'),
      ]);
    }
    Future<Txn> last() async => (await db.select(db.transactions).get()).last;

    test('the rupee amount is what the available limit fell by (the real December payment)', () async {
      await spend('6478', '500.00', '57867.10');
      await spendUsd('23.6', '55688.35');
      expect((await last()).amountPaise, 217875);
      expect((await last()).note, 'USD 23.60');
    });
    test('payments in between are taken into account', () async {
      await spend('6478', '500.00', '57867.10');
      await pay('6478', '1000.00');
      await spendUsd('23.6', '56688.35');
      expect((await last()).amountPaise, 217875);
    });
    test('when the limit cannot tell, it is an estimate that says so, never lost', () async {
      await spendUsd('10', '55688.35');
      expect((await last()).amountPaise, inInclusiveRange(80000, 105000));
      expect((await last()).note, 'USD 10.00, rupees estimated');
      await spend('6478', '1.00', '60000.00');
      await spendUsd('10', '20000.00'); // something else took most of the drop
      expect((await last()).amountPaise, inInclusiveRange(80000, 105000));
    });
    test('an estimate uses the last rate the limit gave', () async {
      await spend('6478', '500.00', '50000.00');
      await spendUsd('10', '49100.00');
      await spendUsd('20', '10.00');
      expect((await last()).amountPaise, 180000);
    });
    test("Axio's row for the same payment is the same payment, corrected", () async {
      await spend('6478', '500.00', '57867.10');
      final int acc = await id('6478');
      final int ev = await db.into(db.rawEvents).insert(RawEventsCompanion.insert(source: RawSource.statement, receivedAt: at, body: '[]', contentHash: 'ax', status: const Value<RawStatus>(RawStatus.parsed), parserId: const Value<String?>('statement.axio.csv_row.v1')));
      final int t = await db.into(db.transactions).insert(TransactionsCompanion.insert(accountId: acc, direction: TxnDirection.debit, amountPaise: 222177, occurredAt: at + 60000, kind: TxnKind.expense, merchantRaw: const Value<String>('ANTHROPIC'), createdAt: 1, updatedAt: 1));
      await db.into(db.transactionSources).insert(TransactionSourcesCompanion.insert(transactionId: t, rawEventId: ev));
      await spendUsd('23.6', '55688.35');
      expect(await db.select(db.transactions).get(), hasLength(2));
      expect((await last()).amountPaise, 217875);
    });
  });

  test("a bank's stated balance is the balance, moved on by what came after", () async {
    final int a = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank, last4: const Value<String?>('1270')));
    Future<void> put(int p, int when, TxnDirection d, {int? bal}) => db.into(db.transactions).insert(TransactionsCompanion.insert(
        accountId: a, direction: d, amountPaise: p, occurredAt: when, kind: TxnKind.expense, availableBalancePaise: Value<int?>(bal), createdAt: 1, updatedAt: 1));
    await put(999999, 1, TxnDirection.debit); // history before Phoebe knew the balance
    await put(3800000, 2, TxnDirection.credit, bal: 12345678);
    await put(20000, 3, TxnDirection.debit);
    await put(5000, 4, TxnDirection.credit);
    expect((await entries()).single.first.balancePaise, 12345678 - 20000 + 5000);
  });
}
