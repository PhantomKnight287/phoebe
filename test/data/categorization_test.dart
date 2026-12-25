import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/db/tables.dart';
import 'package:phoebe/data/inbox/inbox_processor.dart';
import 'package:phoebe/data/repositories/categorization_repository.dart';
import 'package:phoebe/data/repositories/transactions_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/parsing/parsed_txn.dart';
import 'package:phoebe/domain/parsing/parser.dart';
import 'package:phoebe/domain/parsing/raw_message.dart';
import 'package:phoebe/domain/parsing/registry.dart';

/// Synthetic: `tag|paise|merchant|debit or credit|category|ref|Rs 1`.
class _P extends TxnParser {
  _P(this.id, this.tag);
  @override
  final String id;
  final String tag;
  @override
  bool canHandle(RawMessage m) => m.body.startsWith('$tag|');
  @override
  ParsedTxn? parse(RawMessage m) {
    final List<String> f = m.body.split('|');
    return ParsedTxn(
      direction: f[3] == 'credit' ? TxnDirection.credit : TxnDirection.debit,
      amountPaise: int.parse(f[1]),
      occurredAt: m.receivedAt,
      accountLast4: '1234',
      instrument: InstrumentHint.bank,
      merchantRaw: f[2].isEmpty ? null : f[2],
      category: f[4].isEmpty ? null : f[4],
      refNo: f[5].isEmpty ? null : f[5],
    );
  }
}

void main() {
  late PhoebeDatabase db;
  late InboxProcessor proc;
  late CategorizationRepository repo;
  int at = 1000;

  setUp(() {
    db = PhoebeDatabase(NativeDatabase.memory());
    at = 1000;
    proc = InboxProcessor(db, ParserRegistry(<TxnParser>[_P('sms.test.a.v1', 'A'), _P('sms.test.b.v1', 'B')]), now: () => 100000);
    repo = CategorizationRepository(db, now: () => 100000);
  });
  tearDown(() => db.close());

  Future<void> see(String merchant, {String tag = 'A', int paise = 100, bool credit = false, String cat = '', String ref = ''}) =>
      proc.importMessages(<RawMessage>[
        RawMessage(source: RawSource.sms, origin: 'T', receivedAt: at++, body: '$tag|$paise|$merchant|${credit ? 'credit' : 'debit'}|$cat|$ref|Rs 1'),
      ]);
  Future<List<Txn>> txns() => db.select(db.transactions).get();
  Future<int> cat(String n) async =>
      (await (db.select(db.categories)..where((Categories c) => c.name.equals(n))).getSingle()).id;

  test('a known merchant is categorised as it arrives', () async {
    await see('ZOMATO');
    final Txn t = (await txns()).single;
    expect(t.categoryId, await cat('Food & Dining'));
    expect(t.confidence, 85);
    expect(await repo.watchNeedsCategory().first, isEmpty);
  });

  test('renaming a built-in category keeps its automatic matches', () async {
    final int food = await cat('Food & Dining');
    await (db.update(db.categories)..where((Categories c) => c.id.equals(food))).write(const CategoriesCompanion(name: Value<String>('Eating out')));
    await see('ZOMATO');
    expect((await txns()).single.categoryId, food);
  });

  test('an unknown merchant has confidence 0 and needs a category; a credit does not', () async {
    await see('XYZ ENTERPRISES');
    await see('XYZ ENTERPRISES', credit: true);
    final List<TxnView> need = await repo.watchNeedsCategory().first;
    expect(need.single.txn.direction, TxnDirection.debit);
    expect(need.single.txn.confidence, 0);
  });

  test("the source's own category beats the dictionary", () async {
    await see('ZOMATO', cat: 'Travel');
    expect((await txns()).single.categoryId, await cat('Travel'));
    expect((await txns()).single.confidence, 95);
  });

  test('a second sighting that names the merchant categorises the transaction', () async {
    await see('', ref: '777');
    expect((await txns()).single.categoryId, isNull);
    await see('ZOMATO', tag: 'B', ref: '777');
    expect((await txns()).single.categoryId, await cat('Food & Dining'));
  });

  test('a weaker second sighting does not replace a better category', () async {
    await see('ZOMATO', cat: 'Travel', ref: '777');
    await see('ZOMATO', tag: 'B', ref: '777');
    expect((await txns()).single.categoryId, await cat('Travel'));
  });

  group('choose', () {
    test('sets the category, sorts the past ones and teaches the future', () async {
      await see('XYZ ENTERPRISES');
      await see('Xyz Enterprises Pvt Ltd', paise: 200);
      await see('OTHER SHOP', paise: 300);
      final int rent = await cat('Rent');
      final List<int> changed = await repo.choose((await txns()).first.id, rent);
      expect(changed, hasLength(2));
      await see('XYZ ENTERPRISES', paise: 400);
      expect((await txns()).map((Txn t) => t.categoryId), <int?>[rent, rent, null, rent]);
      expect((await txns()).last.confidence, 100);
    });

    test('leaves transactions that already have a category alone', () async {
      await see('ZOMATO');
      await see('ZOMATO', paise: 200);
      await repo.choose((await txns()).first.id, await cat('Travel'));
      expect((await txns()).map((Txn t) => t.categoryId), <int>[await cat('Travel'), await cat('Food & Dining')]);
    });

    test('choosing again replaces the rule', () async {
      await see('XYZ');
      final int id = (await txns()).single.id;
      await repo.choose(id, await cat('Rent'));
      await repo.choose(id, await cat('Travel'));
      expect((await db.select(db.merchantRules).get()).single.categoryId, await cat('Travel'));
    });

    test('choosing again also moves what the first choice sorted, but not what the user set by hand', () async {
      await see('XYZ');
      await see('XYZ', paise: 200);
      await see('XYZ', paise: 300);
      final int rent = await cat('Rent'), travel = await cat('Travel');
      final List<int> ids = (await txns()).map((Txn t) => t.id).toList();
      await repo.choose(ids[0], rent);
      await TransactionsRepository(db).updateFields(ids[2], categoryId: rent);
      await repo.choose(ids[0], travel);
      expect((await txns()).map((Txn t) => t.categoryId), <int>[travel, travel, rent]);
    });

    test('forgetting a merchant stops the automatic category', () async {
      await see('XYZ');
      final int id = (await txns()).single.id;
      await repo.choose(id, await cat('Rent'));
      expect(await repo.watchRuleFor(id).first, await cat('Rent'));
      await repo.forget(id);
      expect(await repo.watchRuleFor(id).first, isNull);
      await see('XYZ', paise: 200);
      expect((await txns()).map((Txn t) => t.categoryId), <int?>[await cat('Rent'), null]);
    });

    test('with no usable merchant only that transaction changes and no rule is made', () async {
      await see('IMPS');
      await see('IMPS', paise: 200);
      expect(await repo.choose((await txns()).first.id, await cat('Rent')), hasLength(1));
      expect(await db.select(db.merchantRules).get(), isEmpty);
    });
  });

  group('topCategories', () {
    test('the most used of the last 30 days first, then defaults, without repeats', () async {
      const int day = 24 * 60 * 60 * 1000;
      final int rent = await cat('Rent'), food = await cat('Food & Dining');
      final int acc = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'C', type: AccountType.cash));
      Future<void> add(int c, int when) => TransactionsRepository(db).add(NewTransaction(
          accountId: acc, direction: TxnDirection.debit, amountPaise: 1, occurredAt: when, kind: TxnKind.expense, categoryId: c));
      await add(rent, 95 * day);
      await add(rent, 96 * day);
      for (int i = 0; i < 5; i++) {
        await add(await cat('Travel'), 10 * day); // too old
      }
      final CategorizationRepository r = CategorizationRepository(db, now: () => 100 * day);
      expect((await r.topCategories()).map((Category c) => c.id), <int>[rent, food, await cat('Groceries')]);
    });
  });

  test('waiting transactions are grouped by merchant, unnamed ones stay apart', () async {
    await see('XYZ');
    await see('IMPS', paise: 2);
    await see('XYZ Pvt Ltd', paise: 3);
    await see('IMPS', paise: 4);
    final List<ReviewItem> items = groupForReview(await repo.watchNeedsCategory().first);
    expect(items.map((ReviewItem i) => (i.newest.txn.amountPaise, i.count)), <(int, int)>[(4, 1), (3, 2), (2, 1)]);
  });

  test('transactions stored before categorisation existed are sorted on the next run; user edits are not', () async {
    await see('PLACEHOLDER');
    await see('PLACEHOLDER', paise: 200);
    await db.update(db.transactions).write(const TransactionsCompanion(merchantRaw: Value<String>('ZOMATO'), confidence: Value<int>(70)));
    final int edited = (await txns()).last.id;
    await (db.update(db.transactions)..where((Transactions t) => t.id.equals(edited)))
        .write(const TransactionsCompanion(userEdited: Value<bool>(true)));
    await (db.delete(db.syncState)..where((SyncState s) => s.key.equals(InboxProcessor.seedRulesKey))).go();
    await see('IMPS', paise: 1);
    final List<Txn> t = await txns();
    expect(t[0].categoryId, await cat('Food & Dining'));
    expect(t[1].categoryId, isNull);
  });

  group('renaming a payee', () {
    Future<List<String>> names() async =>
        <String>[for (final TxnView v in await TransactionsRepository(db).watch().first) v.name];

    test('names every payment to it, past and future, masked or not', () async {
      await see('*5325@hdfcbank');
      await see('5325@HDFCBANK', paise: 200);
      await see('OTHER SHOP', paise: 300);
      await repo.rename((await txns()).first.id, 'Milk man');
      expect(await names(), <String>['Other Shop', 'Milk man', 'Milk man']);
      await see('*5325@hdfcbank', paise: 400);
      expect((await names()).first, 'Milk man');
    });
    test('an empty name goes back to the original; choosing a category keeps the name', () async {
      await see('*5325@hdfcbank');
      final int id = (await txns()).single.id;
      await repo.rename(id, 'Milk man');
      await repo.choose(id, await cat('Groceries'));
      expect(await names(), <String>['Milk man']);
      await repo.rename(id, ' ');
      expect(await names(), <String>['5325@hdfcbank']);
    });
    test('a payment that names no one gets no name of its own', () async {
      await see('NA');
      expect(await repo.rename((await txns()).single.id, 'X'), isFalse);
    });
  });
}
