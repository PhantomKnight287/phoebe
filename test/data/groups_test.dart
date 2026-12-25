import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/groups_repository.dart';
import 'package:phoebe/data/repositories/transactions_repository.dart';
import 'package:phoebe/data/repositories/transfers_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/time.dart';

void main() {
  late PhoebeDatabase db;
  late GroupsRepository repo;
  late TransactionsRepository txns;
  late int bank, card;
  final int d1 = fromIst(2027, 3, 1), day = dayMs;

  setUp(() async {
    db = PhoebeDatabase(NativeDatabase.memory());
    repo = GroupsRepository(db);
    txns = TransactionsRepository(db);
    bank = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'B', type: AccountType.bank));
    card = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'C', type: AccountType.creditCard));
  });
  tearDown(() => db.close());

  Future<int> cat(String n) async => (await db.select(db.categories).get()).firstWhere((Category c) => c.name == n).id;
  Future<int> put(int p, int at, {String? c, TxnKind k = TxnKind.expense, String m = 'X', int? acc}) async =>
      db.into(db.transactions).insert(TransactionsCompanion.insert(
          accountId: acc ?? bank,
          direction: k == TxnKind.refund || k == TxnKind.income ? TxnDirection.credit : TxnDirection.debit,
          amountPaise: p, occurredAt: at, kind: k, merchantRaw: Value<String>(m),
          categoryId: Value<int?>(c == null ? null : await cat(c)), createdAt: 1, updatedAt: 1));
  Future<int> total(int group, {int? from, int? to}) async {
    final GroupBook b = await repo.watch().first;
    return b.total(b.byId(group)!, await txns.watch(from: from, to: to).first);
  }

  test('House and Travel are there to start with', () async {
    final GroupBook b = await repo.watch().first;
    expect(b.groups.map((Group g) => g.name), <String>['House', 'Travel']);
    expect(b.categoriesOf(b.groups.first.id), hasLength(5));
  });

  test('acceptance: House is its categories plus one appliance pulled in by hand', () async {
    final int house = (await repo.watch().first).groups.first.id;
    await put(1900000, d1, c: 'Rent');
    await put(200000, d1, c: 'Electricity');
    await put(90000, d1, c: 'Mobile & Internet');
    final int fridge = await put(3200000, d1, c: 'Shopping');
    await put(50000, d1, c: 'Shopping');
    await put(700000, d1 + 40 * day, c: 'Rent');
    await repo.setOverride(house, fridge, GroupOverrideMode.include);
    expect(await total(house, from: d1, to: d1 + 30 * day), 1900000 + 200000 + 90000 + 3200000);
  });

  test('taken out by hand, it stays out; clearing goes back to the category', () async {
    final int house = (await repo.watch().first).groups.first.id;
    final int rent = await put(100, d1, c: 'Rent');
    await repo.setOverride(house, rent, GroupOverrideMode.exclude);
    expect(await total(house), 0);
    await repo.setOverride(house, rent, null);
    expect(await total(house), 100);
  });

  test('one payment can be in several groups; transfers in none; refunds subtract', () async {
    final int house = (await repo.watch().first).groups.first.id;
    final int g2 = await repo.save(name: 'Bills', icon: 'zap', colorToken: 'sky', categoryIds: <int>{await cat('Electricity')});
    await put(1000, d1, c: 'Electricity', m: 'TPDDL SHOP', acc: card);
    await put(300, d1 + day, m: 'TPDDL SHOP', k: TxnKind.refund, acc: card);
    final int moved = await put(5000, d1, k: TxnKind.transfer);
    await repo.setOverride(house, moved, GroupOverrideMode.include);
    await TransfersRepository(db).apply();
    expect((await total(house), await total(g2)), (700, 700));
  });

  group('a trip', () {
    late int trip;
    setUp(() async => trip = await repo.save(
        name: 'Goa', icon: 'plane', colorToken: 'teal', kind: GroupKind.event, startsAt: d1, endsAt: d1 + 5 * day, everything: true));

    test('holds everything spent between its dates and nothing outside', () async {
      await put(1, d1 - 1);
      await put(10, d1);
      await put(100, d1 + 5 * day - 1, c: 'Food & Dining');
      await put(1000, d1 + 5 * day);
      await put(9999, d1 + day, k: TxnKind.income);
      expect(await total(trip), 110);
    });
    test('except what is taken out, plus what is put in (flights booked before)', () async {
      final int rent = await put(1000, d1 + day, c: 'Rent');
      final int flight = await put(8000, d1 - 30 * day, c: 'Travel');
      await repo.setOverride(trip, rent, GroupOverrideMode.exclude);
      await repo.setOverride(trip, flight, GroupOverrideMode.include);
      expect(await total(trip), 8000);
    });
    test('its dates must make sense', () {
      expect(() => repo.save(name: 'X', icon: 'plane', colorToken: 'teal', kind: GroupKind.event, startsAt: d1, endsAt: d1), throwsArgumentError);
    });
  });

  test('editing, name rules, and deleting without losing payments', () async {
    final int house = (await repo.watch().first).groups.first.id;
    final int t = await put(100, d1, c: 'Shopping');
    await repo.setOverride(house, t, GroupOverrideMode.include);
    await repo.save(id: house, name: 'Home', icon: 'house', colorToken: 'sand', categoryIds: <int>{await cat('Rent')});
    expect((await repo.watch().first).byId(house)!.name, 'Home');
    expect(() => repo.save(name: ' ', icon: 'x', colorToken: 'sky'), throwsArgumentError);
    expect(() => repo.save(name: 'travel', icon: 'x', colorToken: 'sky'), throwsArgumentError);
    await repo.delete(house);
    expect((await repo.watch().first).groups.map((Group g) => g.name), <String>['Travel']);
    expect(await db.select(db.transactions).get(), hasLength(1));
  });

  test('a payment in a group can be deleted', () async {
    final int house = (await repo.watch().first).groups.first.id;
    final int t = await put(100, d1);
    await repo.setOverride(house, t, GroupOverrideMode.include);
    await txns.delete(t);
    expect(await db.select(db.groupOverrides).get(), isEmpty);
  });
}
