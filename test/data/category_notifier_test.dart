import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/notify/category_notifier.dart';
import 'package:phoebe/data/repositories/categorization_repository.dart';
import 'package:phoebe/data/repositories/settings_repository.dart';
import 'package:phoebe/domain/enums.dart';

class FakePoster implements NotePoster {
  bool allowed = true;
  final Map<int, CategoryNote> shown = <int, CategoryNote>{};
  final List<(int, bool)> posts = <(int, bool)>[];
  @override
  Future<bool> enabled() async => allowed;
  @override
  Future<Set<int>> active() async => shown.keys.toSet();
  @override
  Future<void> show(CategoryNote n, {required bool silent}) async {
    shown[n.id] = n;
    posts.add((n.id, silent));
  }
  final List<int> cancelled = <int>[];
  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    shown.remove(id);
  }
}

const int hour = 60 * 60 * 1000;

void main() {
  late PhoebeDatabase db;
  late FakePoster poster;
  late CategorizationRepository repo;
  late CategoryNotifier notifier;
  late int acc;
  int now = 1000 * hour;

  setUp(() async {
    now = 1000 * hour;
    db = PhoebeDatabase(NativeDatabase.memory());
    poster = FakePoster();
    repo = CategorizationRepository(db, now: () => now);
    notifier = CategoryNotifier(repo, poster, SettingsRepository(db), now: () => now);
    acc = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank, last4: const Value<String?>('1270')));
  });
  tearDown(() => db.close());

  Future<int> txn(String merchant, {int ago = 0, TxnKind kind = TxnKind.expense, int paise = 24000}) =>
      db.into(db.transactions).insert(TransactionsCompanion.insert(
          accountId: acc, direction: kind == TxnKind.income ? TxnDirection.credit : TxnDirection.debit, amountPaise: paise,
          occurredAt: now - ago, kind: kind, merchantRaw: Value<String>(merchant), confidence: const Value<int>(0), createdAt: 1, updatedAt: 1));
  Future<int> cat(String n) async => (await (db.select(db.categories)..where((c) => c.name.equals(n))).getSingle()).id;

  test('an unknown expense is asked about with amount, merchant, account and three categories', () async {
    final int id = await txn('XYZ ENTERPRISES');
    await notifier.sync();
    final CategoryNote n = poster.shown.values.single;
    expect(n.txnId, id);
    expect(n.title, '₹240 · XYZ Enterprises');
    expect(n.body, contains('HDFC ••1270'));
    expect(n.actions.map((NoteAction a) => a.label), <String>['Food & Dining', 'Groceries', 'Shopping']);
  });

  test('income, transfers, refunds and cashback are never asked about', () async {
    for (final TxnKind k in <TxnKind>[TxnKind.income, TxnKind.transfer, TxnKind.refund, TxnKind.cashback]) {
      await txn('X', kind: k);
    }
    await notifier.sync();
    expect(poster.shown, isEmpty);
  });

  test('older than 48 hours stays silent (history imports)', () async {
    await txn('OLD', ago: 49 * hour);
    await txn('NEW', ago: 47 * hour);
    await notifier.sync();
    expect(poster.shown.values.single.title, contains('New'));
  });

  test('one that is already up stays after 48 hours, until it is answered', () async {
    final int id = await txn('XYZ');
    await notifier.sync();
    now += 72 * hour;
    await notifier.sync();
    expect(poster.shown, hasLength(1));
    await repo.choose(id, await cat('Rent'));
    await notifier.sync();
    expect(poster.shown, isEmpty);
  });

  test('swiped away, it never comes back; a new payment still asks', () async {
    await txn('XYZ');
    await notifier.sync();
    poster.shown.clear();
    await notifier.sync();
    expect(poster.shown, isEmpty);
    await txn('OTHER');
    await notifier.sync();
    expect(poster.shown.values.single.title, contains('Other'));
  });

  test('switched off, everything goes and nothing new is posted', () async {
    await txn('XYZ');
    await notifier.sync();
    await SettingsRepository(db).setBool(CategoryNotifier.enabledKey, false);
    await txn('OTHER');
    await notifier.sync();
    expect(poster.shown, isEmpty);
  });

  test('at most three, newest first, and answering one does not bring up the next', () async {
    final List<int> ids = <int>[for (int i = 0; i < 5; i++) await txn('SHOP $i', ago: i * hour)];
    await notifier.sync();
    expect(<String>[for (final CategoryNote n in poster.shown.values) n.title], <String>['₹240 · Shop 0', '₹240 · Shop 1', '₹240 · Shop 2']);
    await repo.choose(ids.first, await cat('Rent'));
    await notifier.sync();
    expect(poster.shown.values.map((CategoryNote n) => n.title), <String>['₹240 · Shop 1', '₹240 · Shop 2']);
  });

  test('one merchant is one question', () async {
    await txn('XYZ', ago: hour);
    await txn('XYZ');
    await notifier.sync();
    expect(poster.shown, hasLength(1));
  });

  test('only the first makes a sound', () async {
    await txn('A');
    await txn('B', ago: 1);
    await notifier.sync();
    expect(poster.posts.map(((int, bool) p) => p.$2), <bool>[false, true]);
    poster.posts.clear();
    await notifier.sync();
    expect(poster.posts.every(((int, bool) p) => p.$2), isTrue);
  });

  test("Android's own group header is not ours: never cancelled, and it does not silence us", () async {
    poster.shown[0] = const CategoryNote(id: 0, title: '', body: '');
    await txn('XYZ');
    await notifier.sync();
    expect(poster.cancelled, isEmpty);
    expect(poster.posts.single.$2, isFalse);
  });

  test('nothing is posted without permission', () async {
    poster.allowed = false;
    await txn('XYZ');
    await notifier.sync();
    expect(poster.posts, isEmpty);
  });
}
