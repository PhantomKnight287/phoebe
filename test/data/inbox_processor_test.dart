import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/db/tables.dart';
import 'package:phoebe/data/inbox/inbox_processor.dart';
import 'package:phoebe/data/inbox/raw_inbox_source.dart';
import 'package:phoebe/data/repositories/raw_events_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/import/axio.dart';
import 'package:phoebe/domain/parsing/parsers/all.dart';
import 'package:phoebe/domain/parsing/parsers/axio_csv/csv_row.dart';
import 'package:phoebe/domain/parsing/parsers/payzapp/card_payment_received.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/domain/parsing/extract.dart';
import 'package:phoebe/domain/parsing/parsed_txn.dart';
import 'package:phoebe/domain/parsing/parser.dart';
import 'package:phoebe/domain/parsing/raw_message.dart';
import 'package:phoebe/domain/parsing/registry.dart';

// A synthetic test-only format:
// "<TEST|OTHER> <debit|credit> <amount> [card|acct NNNN] [ref N] [m=MERCHANT] [refund|bill] [throw]".
// It exists to drive the framework; it is not any bank's message.
class TestParser extends TxnParser {
  TestParser([this.prefix = 'TEST', this.id = 'sms.test.synthetic.v1']);
  final String prefix;
  @override
  final String id;
  late final RegExp _re = RegExp(
      '^$prefix (debit|credit) (Rs\\.\\S+)(?: (card|acct|debit) (\\d{4}))?(?: ref (\\d+))?(?: m=(\\S+))?( refund| bill)?( throw)?\$');
  @override
  bool canHandle(RawMessage m) => m.body.startsWith('$prefix ');
  @override
  ParsedTxn? parse(RawMessage m) {
    final RegExpMatch? x = _re.firstMatch(m.body);
    if (x == null) return null;
    if (x.group(8) != null) throw StateError('parser bug');
    return ParsedTxn(
      direction: x.group(1) == 'debit' ? TxnDirection.debit : TxnDirection.credit,
      amountPaise: amountsInPaise(x.group(2)!).first,
      occurredAt: m.receivedAt,
      accountLast4: x.group(4),
      instrument: switch (x.group(3)) {
        'card' => InstrumentHint.creditCard,
        'acct' => InstrumentHint.bank,
        'debit' => InstrumentHint.debitCard,
        _ => InstrumentHint.unknown,
      },
      merchantRaw: x.group(6),
      refNo: x.group(5),
      looksLikeRefund: x.group(7) == ' refund',
      looksLikeCardBillPayment: x.group(7) == ' bill',
    );
  }
}

class FakeInbox implements RawInboxSource {
  final List<InboxRow> rows = <InboxRow>[];
  int _next = 1;
  void add(String body, {String origin = 'AB-TESTER', int at = 5000}) =>
      rows.add(InboxRow(id: _next++, source: RawSource.sms, origin: origin, receivedAt: at, body: body));
  @override
  Future<List<InboxRow>> read({int limit = 200}) async => rows.take(limit).toList();
  @override
  Future<void> delete(List<int> ids) async => rows.removeWhere((InboxRow r) => ids.contains(r.id));
  @override
  Future<void> clearAll() async => rows.clear();
}

void main() {
  late PhoebeDatabase db;
  late RawEventsRepository raw;
  late InboxProcessor proc;
  late FakeInbox inbox;
  int now = 100000;

  setUp(() {
    db = PhoebeDatabase(NativeDatabase.memory());
    raw = RawEventsRepository(db);
    inbox = FakeInbox();
    now = 100000;
    proc = InboxProcessor(db, ParserRegistry(<TxnParser>[TestParser(), TestParser('OTHER', 'sms.test.other.v1')]), now: () => now);
  });
  tearDown(() => db.close());

  Future<int> account(String name, AccountType type, String? last4, {bool archived = false}) =>
      db.into(db.accounts).insert(AccountsCompanion.insert(
            name: name,
            type: type,
            last4: Value<String?>(last4),
            isArchived: Value<bool>(archived),
          ));

  Future<List<Txn>> txns() => db.select(db.transactions).get();
  Future<List<RawEvent>> events() => db.select(db.rawEvents).get();

  group('raw events repository', () {
    test('inserting the same message twice keeps one row and returns its id', () async {
      const RawMessage m = RawMessage(source: RawSource.sms, origin: 'AB-X', receivedAt: 1, body: 'hello');
      final (int a, bool fresh) = await raw.insertIfNew(m);
      await raw.insertIfNew(const RawMessage(source: RawSource.sms, origin: 'AB-Y', receivedAt: 1, body: 'other'));
      final (int b, bool again) = await raw.insertIfNew(m);
      expect(fresh, isTrue);
      expect(again, isFalse);
      expect(b, a);
      expect((await events()).length, 2);
    });
  });

  group('drain', () {
    test('moves inbox rows into raw events and deletes them from the inbox', () async {
      inbox.add('one');
      inbox.add('two');
      expect(await proc.drain(inbox), 2);
      expect(inbox.rows, isEmpty);
      final List<RawEvent> e = await events();
      expect(e.map((RawEvent r) => r.body), <String>['one', 'two']);
      expect(e.every((RawEvent r) => r.status == RawStatus.pending), isTrue);
    });

    test('a row drained twice (crash before delete) stays one event', () async {
      inbox.add('one');
      await proc.drain(inbox);
      inbox.add('one'); // same body, sender and time
      expect(await proc.drain(inbox), 0);
      expect((await events()).length, 1);
    });
  });

  group('process', () {
    test('a parsed message on a known card becomes a transaction linked to its event', () async {
      final int card = await account('Card', AccountType.creditCard, '1234');
      inbox.add('TEST debit Rs.250.50 card 1234 ref 123456789012 m=SHOP');
      await proc.run(inbox);

      final List<Txn> t = await txns();
      expect(t, hasLength(1));
      expect(t.single.accountId, card);
      expect(t.single.amountPaise, 25050);
      expect(t.single.direction, TxnDirection.debit);
      expect(t.single.kind, TxnKind.expense);
      expect(t.single.userEdited, isFalse);
      expect(t.single.confidence, 0, reason: 'SHOP is not a known merchant');
      expect(t.single.merchantRaw, 'SHOP');
      expect(t.single.refNo, '123456789012');

      final RawEvent e = (await events()).single;
      expect(e.status, RawStatus.parsed);
      expect(e.parserId, 'sms.test.synthetic.v1');
      expect(e.processedAt, now);
      final List<TransactionSource> s = await db.select(db.transactionSources).get();
      expect(s.single.transactionId, t.single.id);
      expect(s.single.rawEventId, e.id);
    });

    test('ignored messages are marked with the rule id and make no transaction', () async {
      inbox.add('Your OTP is 1234');
      await proc.run(inbox);
      final RawEvent e = (await events()).single;
      expect(e.status, RawStatus.ignored);
      expect(e.parserId, 'ignore.otp.v1');
      expect(await txns(), isEmpty);
    });

    test('unknown formats fail with a reason', () async {
      inbox.add('Rs.5 some unknown message');
      await proc.run(inbox);
      final RawEvent e = (await events()).single;
      expect(e.status, RawStatus.failed);
      expect(e.error, 'No parser matched');
    });

    test('looking a card up by product searches the messages once per pass, not once per event', () async {
      final _SearchCounter counter = _SearchCounter();
      final PhoebeDatabase counted = PhoebeDatabase(NativeDatabase.memory().interceptWith(counter));
      addTearDown(counted.close);
      for (int i = 0; i < 20; i++) {
        inbox.add('Dear Customer,\nPayment of Rs ${i + 1} received towards HDFC Bank Pixel Play Credit Card on 19/11/26 16:12.\nClick https://x.y/z to view limit.',
            origin: 'AX-PAYZAP-S', at: fromIst(2026, 11, 19) + i);
      }
      await InboxProcessor(counted, ParserRegistry(allParsers), now: () => fromIst(2026, 12, 1)).run(inbox);
      expect(counter.searches, 2, reason: 'one per pass: the first, and the retry at the end');
    });

    group('UPI Lite top-up, which names no account', () {
      const String lite = 'UPI LITE Top-up amounting to Rs.4995.50 has been successful.\nRef No 887496451800\n- HDFC Bank';
      Future<void> bank(String name, String last4, String inst) => db.into(db.accounts).insert(AccountsCompanion.insert(
          name: name, type: AccountType.bank, last4: Value<String?>(last4), institution: Value<String>(inst)));
      InboxProcessor real() => InboxProcessor(db, ParserRegistry(allParsers), now: () => fromIst(2026, 12, 1));

      test("counts once, on the bank's only account, because spending from Lite sends no message", () async {
        await bank('HDFC', '1270', 'HDFC Bank');
        await bank('Axis', '5943', 'Axis Bank');
        inbox.add(lite, origin: 'VM-HDFCBK-S', at: fromIst(2026, 7, 6));
        await real().run(inbox);
        final Txn t = (await txns()).single;
        expect((t.amountPaise, t.kind), (499550, TxnKind.expense));
        expect((await db.select(db.accounts).get()).firstWhere((Account a) => a.id == t.accountId).last4, '1270');
      });
      test('with a UPI Lite wallet it only moves money there', () async {
        await bank('HDFC', '1270', 'HDFC Bank');
        await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'UPI Lite', type: AccountType.wallet));
        inbox.add(lite, origin: 'VM-HDFCBK-S', at: fromIst(2026, 7, 6));
        await real().run(inbox);
        expect((await txns()).map((Txn t) => t.kind), <TxnKind>[TxnKind.transfer, TxnKind.transfer]);
      });
      test('two accounts at that bank: it does not guess', () async {
        await bank('HDFC', '1270', 'HDFC Bank');
        await bank('HDFC 2', '1111', 'HDFC Bank');
        inbox.add(lite, origin: 'VM-HDFCBK-S', at: fromIst(2026, 7, 6));
        await real().run(inbox);
        expect((await events()).single.status, RawStatus.failed);
      });
    });

    test('in one import, a product-only message before the card is known is still placed', () async {
      final InboxProcessor p = InboxProcessor(db, ParserRegistry(allParsers), now: () => fromIst(2026, 12, 1));
      final int at = fromIst(2026, 8, 20, 10, 38);
      inbox.add('Dear Customer,\nPayment of Rs 8969.83 received towards HDFC Bank Pixel Play Credit Card on 20/08/26 10:38.\nClick https://x.y/z to view limit.', origin: 'AX-PAYZAP-S', at: at);
      inbox.add('Refund Successful!Rs 2.00 from  is credited to HDFC Bank Pixel Play credit card xx2809 on 21/08/26 18:58. Click https://x.y/z to view limit.', origin: 'AX-PAYZAP-S', at: at + 86400000);
      await p.run(inbox);
      expect((await events()).map((RawEvent e) => e.status), <RawStatus>[RawStatus.parsed, RawStatus.parsed]);
      expect(await txns(), hasLength(2));
    });

    test('a card named only by product is found through its other messages', () async {
      final InboxProcessor p = InboxProcessor(db, ParserRegistry(allParsers), now: () => fromIst(2026, 12, 1));
      final int at = fromIst(2026, 11, 19, 16, 12);
      const String bill = 'Dear Customer,\nPayment of Rs 3488.71 received towards HDFC Bank Pixel Play Credit Card on 19/11/26 16:12.\nClick https://x.y/z to view limit.';
      inbox.add(bill, origin: 'AX-PAYZAP-S', at: at);
      await p.run(inbox);
      expect((await events()).single.status, RawStatus.failed, reason: 'no card is known by that name yet');
      inbox.add('Refund Successful!Rs 473.10 from  is credited to HDFC Bank Pixel Play credit card xx2809 on 16/11/26 18:58. Click https://x.y/z to view limit.',
          origin: 'AX-PAYZAP-S', at: at - 1000);
      await p.run(inbox);
      await p.reprocess(from: 0);
      final Account card = (await db.select(db.accounts).get()).single;
      expect(card.last4, '2809');
      expect((await txns()).map((Txn t) => (t.accountId, t.amountPaise)).toSet(), <(int, int)>{(card.id, 47310), (card.id, 348871)});
    });

    test('a throwing parser fails the event, not the run', () async {
      inbox.add('TEST debit Rs.1 card 1234 throw');
      inbox.add('Rs.5 another unknown');
      await proc.run(inbox);
      final List<RawEvent> e = await events();
      expect(e.map((RawEvent r) => r.status), <RawStatus>[RawStatus.failed, RawStatus.failed]);
      expect(e.first.error, contains('parser bug'));
    });

    test('an unknown card number creates a card account', () async {
      inbox.add('TEST debit Rs.10 card 9999');
      await proc.run(inbox);
      final RawEvent e = (await events()).single;
      expect(e.status, RawStatus.parsed);
      final Account a = (await db.select(db.accounts).get()).single;
      expect(a.type, AccountType.creditCard);
      expect(a.last4, '9999');
      expect(a.name, 'TEST Card 9999');
      expect(a.institution, 'TEST');
      expect((await txns()).single.accountId, a.id);
    });

    test('an unknown debit card also becomes a card account, reused next time', () async {
      inbox.add('TEST debit Rs.10 debit 4444', at: 1);
      inbox.add('TEST debit Rs.20 debit 4444', at: 2);
      await proc.run(inbox);
      final List<Account> a = await db.select(db.accounts).get();
      expect(a.single.type, AccountType.creditCard);
      expect(await txns(), hasLength(2));
    });

    test('an unknown account number creates a bank account', () async {
      inbox.add('TEST credit Rs.10 acct 5943');
      await proc.run(inbox);
      final Account a = (await db.select(db.accounts).get()).single;
      expect(a.type, AccountType.bank);
      expect(a.name, 'TEST A/c 5943');
    });

    test('a debit card linked to a bank account resolves there, not to a new card', () async {
      final int bank = await account('Bank', AccountType.bank, '1111');
      await db.into(db.accountCards).insert(AccountCardsCompanion.insert(accountId: bank, last4: '4444'));
      inbox.add('TEST debit Rs.10 debit 4444');
      await proc.run(inbox);
      expect((await txns()).single.accountId, bank);
      expect(await db.select(db.accounts).get(), hasLength(1));
    });

    test('a linked bank account wins over a standalone card with the same number', () async {
      final int bank = await account('Bank', AccountType.bank, '1111');
      await account('Old auto card', AccountType.creditCard, '4444');
      await db.into(db.accountCards).insert(AccountCardsCompanion.insert(accountId: bank, last4: '4444'));
      inbox.add('TEST debit Rs.10 debit 4444');
      await proc.run(inbox);
      expect((await txns()).single.accountId, bank);
    });

    test('missing last4 stays failed', () async {
      await account('Card', AccountType.creditCard, '1234');
      inbox.add('TEST debit Rs.10');
      await proc.run(inbox);
      expect((await events()).single.status, RawStatus.failed);
      expect(await db.select(db.accounts).get(), hasLength(1));
    });

    test('ambiguous last4 stays failed; the instrument hint can settle it', () async {
      await account('Bank', AccountType.bank, '1234');
      final int card = await account('Card', AccountType.creditCard, '1234');
      await account('Other bank', AccountType.bank, '1234');
      inbox.add('TEST debit Rs.10 acct 1234', at: 1);
      inbox.add('TEST debit Rs.20 card 1234', at: 2);
      await proc.run(inbox);
      final List<RawEvent> e = await events();
      expect(e[0].status, RawStatus.failed);
      expect(e[0].error, contains('more than one'));
      expect(e[1].status, RawStatus.parsed);
      expect((await txns()).single.accountId, card);
    });

    test('archived accounts are not matched; a fresh one is created', () async {
      final int old = await account('Old card', AccountType.creditCard, '1234', archived: true);
      inbox.add('TEST debit Rs.10 card 1234');
      await proc.run(inbox);
      expect((await txns()).single.accountId, isNot(old));
    });

    test('credit kinds: bank credit is income, refund is refund, card bill credit is transfer', () async {
      await account('Bank', AccountType.bank, '1111');
      await account('Card', AccountType.creditCard, '2222');
      inbox.add('TEST credit Rs.100 acct 1111', at: 1);
      inbox.add('TEST credit Rs.100 acct 1111 refund', at: 2);
      inbox.add('TEST credit Rs.100 card 2222 bill', at: 3);
      inbox.add('TEST credit Rs.100 card 2222', at: 4);
      await proc.run(inbox);
      expect((await txns()).map((Txn t) => t.kind),
          <TxnKind>[TxnKind.income, TxnKind.refund, TxnKind.transfer, TxnKind.refund]);
    });

    test('running twice changes nothing', () async {
      await account('Card', AccountType.creditCard, '1234');
      inbox.add('TEST debit Rs.10 card 1234');
      inbox.add('Rs.1 nope');
      await proc.run(inbox);
      await proc.run(inbox);
      await proc.processPending();
      expect(await txns(), hasLength(1));
      expect(await db.select(db.transactionSources).get(), hasLength(1));
    });
  });

  group('reprocess', () {
    test('retries failed events once they can be resolved, and is idempotent', () async {
      // Two accounts share 1234, so the card message is ambiguous at first.
      final int a1 = await account('Card A', AccountType.creditCard, '1234');
      await account('Card B', AccountType.creditCard, '1234');
      inbox.add('TEST debit Rs.10 card 1234', at: 5000);
      await proc.run(inbox);
      expect((await events()).single.status, RawStatus.failed);

      await (db.update(db.accounts)..where((Accounts a) => a.id.equals(a1)))
          .write(const AccountsCompanion(isArchived: Value<bool>(true)));
      await proc.reprocess(from: 0);
      expect((await events()).single.status, RawStatus.parsed);
      expect(await txns(), hasLength(1));

      await proc.reprocess(from: 0);
      expect(await txns(), hasLength(1));
      expect(await db.select(db.transactionSources).get(), hasLength(1));
    });

    test('retrying after an account change leaves ignored messages alone', () async {
      inbox.add('Your OTP is 1234', at: 1);
      inbox.add('Rs.1 unknown', at: 2);
      await proc.run(inbox);
      now = 200000;
      await proc.retryFailed();
      final List<RawEvent> e = await events();
      expect((e[0].status, e[0].processedAt), (RawStatus.ignored, 100000));
      expect((e[1].status, e[1].processedAt), (RawStatus.failed, 200000));
    });

    test('a failure inside a batch undoes only its own message', () async {
      await db.customStatement(
          "CREATE TRIGGER boom BEFORE INSERT ON transactions WHEN NEW.amount_paise = 300 BEGIN SELECT RAISE(ABORT, 'boom'); END");
      for (int i = 1; i <= 120; i++) {
        inbox.add('TEST debit Rs.$i card 1234', at: i);
      }
      await proc.run(inbox);
      expect(await txns(), hasLength(119));
      expect((await events()).where((RawEvent e) => e.status == RawStatus.failed).single.body, contains('Rs.3 '));
    });

    test('only touches events received on or after the date', () async {
      inbox.add('Rs.1 old unknown', at: 1000);
      inbox.add('Rs.1 new unknown', at: 9000);
      await proc.run(inbox);
      now = 200000;
      await proc.reprocess(from: 5000);
      final List<RawEvent> e = await events();
      expect(e[0].processedAt, 100000);
      expect(e[1].processedAt, 200000);
    });
  });

  group('linked cards', () {
    test('a debit card linked to a bank account resolves to that account', () async {
      final int bank = await account('Bank', AccountType.bank, '1111');
      await db.into(db.accountCards).insert(AccountCardsCompanion.insert(accountId: bank, last4: '2222'));
      inbox.add('TEST debit Rs.10 acct 2222');
      await proc.run(inbox);
      expect((await txns()).single.accountId, bank);
    });
  });

  group('dedup', () {
    test('the same payment in two formats becomes one transaction with two sources, enriched', () async {
      await account('Card', AccountType.creditCard, '1234');
      inbox.add('TEST debit Rs.10 card 1234', at: 5000);
      inbox.add('OTHER debit Rs.10 card 1234 ref 999 m=SHOP', at: 5000 + 60000);
      await proc.run(inbox);
      final Txn t = (await txns()).single;
      expect(t.merchantRaw, 'SHOP');
      expect(t.refNo, '999');
      expect(await db.select(db.transactionSources).get(), hasLength(2));
      expect((await events()).every((RawEvent e) => e.status == RawStatus.parsed), isTrue);
    });

    test('two payments in the same format stay separate even a minute apart', () async {
      await account('Card', AccountType.creditCard, '1234');
      inbox.add('TEST debit Rs.20 card 1234', at: 5000);
      inbox.add('TEST debit Rs.20 card 1234', at: 5000 + 60000);
      await proc.run(inbox);
      expect(await txns(), hasLength(2));
    });

    test('other formats 11 minutes apart stay separate', () async {
      await account('Card', AccountType.creditCard, '1234');
      inbox.add('TEST debit Rs.20 card 1234', at: 0);
      inbox.add('OTHER debit Rs.20 card 1234', at: 11 * 60000);
      await proc.run(inbox);
      expect(await txns(), hasLength(2));
    });

    test('a user-edited transaction is linked but never overwritten', () async {
      await account('Card', AccountType.creditCard, '1234');
      inbox.add('TEST debit Rs.10 card 1234', at: 5000);
      await proc.run(inbox);
      final Txn first = (await txns()).single;
      await (db.update(db.transactions)..where((Transactions t) => t.id.equals(first.id)))
          .write(const TransactionsCompanion(userEdited: Value<bool>(true)));
      inbox.add('OTHER debit Rs.10 card 1234 m=SHOP', at: 6000);
      await proc.run(inbox);
      final Txn t = (await txns()).single;
      expect(t.merchantRaw, '');
      expect(await db.select(db.transactionSources).get(), hasLength(2));
    });

    test('card bill credits two days apart merge', () async {
      await account('Card', AccountType.creditCard, '1234');
      inbox.add('TEST credit Rs.500 card 1234 bill', at: 0);
      inbox.add('OTHER credit Rs.500 card 1234 bill', at: 2 * 86400000);
      await proc.run(inbox);
      expect(await txns(), hasLength(1));
    });
  });

  group('parser updates', () {
    test('a new parser set re-reads failed events on the next run', () async {
      final InboxProcessor old = InboxProcessor(db, ParserRegistry(const <TxnParser>[]), now: () => now);
      inbox.add('TEST debit Rs.10 card 1234');
      await old.run(inbox);
      expect((await events()).single.status, RawStatus.failed);
      await proc.run(inbox); // proc has the TEST parser
      expect((await events()).single.status, RawStatus.parsed);
      expect(await txns(), hasLength(1));
    });
  });

  group('import (Axio rows)', () {
    late InboxProcessor withAxio;
    setUp(() => withAxio = InboxProcessor(
          db,
          ParserRegistry(<TxnParser>[TestParser(), AxioCsvRow()]),
          now: () => now,
        ));

    RawMessage row(List<String> f, int at) =>
        RawMessage(source: RawSource.statement, origin: axioOrigin, receivedAt: at, body: jsonEncode(f));

    Future<int> catId(String name) async =>
        (await (db.select(db.categories)..where((Categories c) => c.name.equals(name))).getSingle()).id;

    test('a new row becomes a transaction with its kind, category, note and a created account', () async {
      final ImportResult r = await withAxio.importMessages(<RawMessage>[
        row(<String>['2026-12-13', '01:14 PM', 'DISTRICT MO', '1,598', 'DR', 'Axis credit 3101', 'Yes', "'-", 'ENTERTAINMENT', '', 'Movie'], 5000),
        row(<String>['2023-10-01', '05:44 AM', 'RAVI', '24,000', 'DR', 'Axis credit 3101', 'No', "'-", 'TRANSFER', '', ''], 9000),
      ]);
      expect(r.added, 2);
      expect(r.newTransactions, 2);
      final List<Txn> t = await txns();
      expect(t[0].categoryId, await catId('Entertainment'));
      expect(t[0].note, 'Movie');
      expect(t[1].kind, TxnKind.transfer);
      final Account a = (await db.select(db.accounts).get()).single;
      expect(a.name, 'Axis Bank Card 3101');
      expect(a.institution, 'Axis Bank');
    });

    test('a row for a payment already captured by SMS merges and fills the category and kind', () async {
      await account('Card', AccountType.creditCard, '1234');
      inbox.add('TEST debit Rs.250 card 1234', at: 60000);
      await withAxio.run(inbox);
      final ImportResult r = await withAxio.importMessages(<RawMessage>[
        row(<String>['2026-12-13', '01:14 PM', 'SHOP', '250', 'DR', 'HDFC credit 1234', 'No', "'-", 'TRANSFER', '', ''], 120000),
      ]);
      expect(r.newTransactions, 0);
      expect(r.merged, 1);
      final Txn t = (await txns()).single;
      expect(t.categoryId, await catId('Transfers'));
      expect(t.kind, TxnKind.transfer);
      expect(t.merchantRaw, 'SHOP');
    });

    test('a row never overwrites what the user edited', () async {
      final int other = await catId('Health');
      await account('Card', AccountType.creditCard, '1234');
      inbox.add('TEST debit Rs.250 card 1234', at: 60000);
      await withAxio.run(inbox);
      await (db.update(db.transactions)).write(TransactionsCompanion(userEdited: const Value<bool>(true), categoryId: Value<int?>(other)));
      await withAxio.importMessages(<RawMessage>[
        row(<String>['2026-12-13', '01:14 PM', 'SHOP', '250', 'DR', 'HDFC credit 1234', 'No', "'-", 'TRANSFER', '', ''], 120000),
      ]);
      final Txn t = (await txns()).single;
      expect(t.categoryId, other);
      expect(t.kind, TxnKind.expense);
    });

    test('importing the same rows twice adds nothing', () async {
      final List<RawMessage> rows = <RawMessage>[
        row(<String>['2026-12-13', '01:14 PM', 'X', '10', 'DR', 'HDFC  1270', 'Yes', "'-", '', '', ''], 5000),
      ];
      await withAxio.importMessages(rows);
      final ImportResult again = await withAxio.importMessages(rows);
      expect(again.added, 0);
      expect(again.alreadyImported, 1);
      expect(await txns(), hasLength(1));
    });

    test('rows without an account number are counted as needing attention', () async {
      final ImportResult r = await withAxio.importMessages(<RawMessage>[
        row(<String>['2024-09-09', '07:10 AM', 'REV-UPI', '300', 'CR', 'HDFC  XXXX', "'-", 'No', 'REFUND', '', ''], 5000),
      ]);
      expect(r.unresolved, 1);
      expect(await txns(), isEmpty);
    });
  });

  group('card product names (no number in the message)', () {
    late InboxProcessor pz;
    setUp(() => pz = InboxProcessor(db, ParserRegistry(<TxnParser>[PayzappCardPaymentReceived()]), now: () => now));

    // Shape of a PayZapp card-payment SMS (values made up).
    void payment(String product) => inbox.add(
          'Dear Customer,\nPayment of Rs 100.00 received towards HDFC Bank $product Credit Card on 19/11/26 16:12.\nClick https://x.y/z to view limit.',
          origin: 'AX-PAYZAP-S',
          at: fromIst(2026, 11, 19, 16, 13),
        );

    test('resolves to the one card whose name contains the product', () async {
      final int play = await account('HDFC Pixel Play 2809', AccountType.creditCard, '2809');
      await account('HDFC Regalia', AccountType.creditCard, '9751');
      payment('Pixel Play');
      await pz.run(inbox);
      final Txn t = (await txns()).single;
      expect(t.accountId, play);
      expect(t.kind, TxnKind.transfer);
    });

    test('"Pixel" does not match a "Pixel Play" card', () async {
      await account('HDFC Pixel Play 2809', AccountType.creditCard, '2809');
      final int pixel = await account('My Pixel card', AccountType.creditCard, '1111');
      payment('Pixel');
      await pz.run(inbox);
      expect((await txns()).single.accountId, pixel);
    });

    test('no match or two matches stays failed and creates nothing', () async {
      payment('Pixel Play');
      await pz.run(inbox);
      expect((await events()).single.status, RawStatus.failed);
      expect((await events()).single.error, contains('Pixel Play'));
      expect(await db.select(db.accounts).get(), isEmpty);
    });
  });

  group('lock', () {
    test('a lock refreshed within the stale window makes the run skip', () async {
      await db.into(db.syncState).insert(SyncStateCompanion.insert(key: InboxProcessor.lockKey, value: 'other|${now - 1000}'));
      inbox.add('Rs.1 nope');
      expect(await proc.run(inbox), isFalse);
      expect(inbox.rows, hasLength(1));
    });

    test('a lock not refreshed for the stale window (a killed run) is taken over and released', () async {
      await db.into(db.syncState).insert(
          SyncStateCompanion.insert(key: InboxProcessor.lockKey, value: 'other|${now - InboxProcessor.lockStaleMs - 1}'));
      inbox.add('Rs.1 nope');
      expect(await proc.run(inbox), isTrue);
      expect((await db.select(db.syncState).get()).map((SyncStateData d) => d.key), isNot(contains(InboxProcessor.lockKey)));
    });

    test('a lock in the old format (timestamp only) still works', () async {
      await db.into(db.syncState).insert(
          SyncStateCompanion.insert(key: InboxProcessor.lockKey, value: '${now - InboxProcessor.lockStaleMs - 1}'));
      expect(await proc.run(inbox), isTrue);
    });

    group('whenFree', () {
      Future<void> hold() =>
          db.into(db.syncState).insert(SyncStateCompanion.insert(key: InboxProcessor.lockKey, value: 'other|${now - 1000}'));
      Future<void> release() =>
          (db.delete(db.syncState)..where((SyncState s) => s.key.equals(InboxProcessor.lockKey))).go();
      InboxProcessor patient(Duration patience) => InboxProcessor(db, ParserRegistry(<TxnParser>[TestParser()]),
          now: () => now, lockPatience: patience, lockPoll: const Duration(milliseconds: 5));

      test('waits for a busy run to finish, then runs', () async {
        await hold();
        inbox.add('Rs.1 nope');
        Future<void>.delayed(const Duration(milliseconds: 30), release).ignore();
        expect(await patient(const Duration(seconds: 5)).whenFree((InboxProcessor p) => p.run(inbox)), isTrue);
        expect(inbox.rows, isEmpty);
      });

      test('gives up, saying so, when the run stays busy', () async {
        await hold();
        inbox.add('Rs.1 nope');
        expect(await patient(const Duration(milliseconds: 30)).whenFree((InboxProcessor p) => p.run(inbox)), isFalse);
        expect(inbox.rows, hasLength(1));
      });
    });

    test('an account change while a run is busy is retried by the next run', () async {
      // Two cards share 1234, so the message is ambiguous until one is archived.
      final int a1 = await account('Card A', AccountType.creditCard, '1234');
      await account('Card B', AccountType.creditCard, '1234');
      inbox.add('TEST debit Rs.10 card 1234', at: 5000);
      await proc.run(inbox);
      expect((await events()).single.status, RawStatus.failed);

      await (db.update(db.accounts)..where((Accounts a) => a.id.equals(a1)))
          .write(const AccountsCompanion(isArchived: Value<bool>(true)));
      await db.into(db.syncState).insert(SyncStateCompanion.insert(key: InboxProcessor.lockKey, value: 'other|${now - 1000}'));
      expect(await proc.retryFailed(), isFalse);

      await (db.delete(db.syncState)..where((SyncState s) => s.key.equals(InboxProcessor.lockKey))).go();
      expect(await proc.run(inbox), isTrue);
      expect((await events()).single.status, RawStatus.parsed);
    });

    test('the run that held the lock picks up an account change as it finishes', () async {
      final int a1 = await account('Card A', AccountType.creditCard, '1234');
      await account('Card B', AccountType.creditCard, '1234');
      inbox.add('TEST debit Rs.10 card 1234', at: 5000);
      inbox.add('Rs.5 some unknown message', at: 6000);
      await proc.run(inbox);
      final List<RawEvent> before = await events();
      expect(before.map((RawEvent e) => e.status), <RawStatus>[RawStatus.failed, RawStatus.failed]);

      // The change lands while another operation holds the lock: only its mark gets through.
      await (db.update(db.accounts)..where((Accounts a) => a.id.equals(a1)))
          .write(const AccountsCompanion(isArchived: Value<bool>(true)));
      await db.into(db.syncState).insert(SyncStateCompanion.insert(key: InboxProcessor.accountsChangedKey, value: '1'));

      // Any locked operation ends by looking at the mark: here, retrying the other message.
      expect(await proc.reprocessOne(before[1].id), isTrue);
      expect((await events()).first.status, RawStatus.parsed);
      expect((await db.select(db.syncState).get()).map((SyncStateData d) => d.key),
          isNot(contains(InboxProcessor.accountsChangedKey)));
    });
  });

  group('robustness', () {
    test('an error on one event marks it failed and the run carries on', () async {
      // Storing a Rs.1 transaction fails inside the database.
      await db.customStatement(
          "CREATE TRIGGER boom BEFORE INSERT ON transactions WHEN NEW.amount_paise = 100 BEGIN SELECT RAISE(ABORT, 'boom'); END");
      await account('Card', AccountType.creditCard, '1234');
      inbox.add('TEST debit Rs.1 card 1234', at: 1);
      inbox.add('TEST debit Rs.10 card 1234', at: 2);
      expect(await proc.run(inbox), isTrue);
      final List<RawEvent> e = await events();
      expect(e[0].status, RawStatus.failed);
      expect(e[0].error, startsWith('Internal error'));
      expect(e[1].status, RawStatus.parsed);
    });

    test('each run records a summary', () async {
      inbox.add('Rs.1 nope');
      await proc.run(inbox);
      final RunSummary? s = await InboxProcessor.lastRun(db);
      expect(s, isNotNull);
      expect(s!.at, now);
      expect(s.processed, 1);
    });
  });
}

class _SearchCounter extends QueryInterceptor {
  int searches = 0;
  @override
  Future<List<Map<String, Object?>>> runSelect(QueryExecutor executor, String statement, List<Object?> args) {
    if (statement.contains('r.body LIKE')) searches++;
    return executor.runSelect(statement, args);
  }
}
