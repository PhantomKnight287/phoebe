import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/home_widgets/widget_data.dart';
import 'package:phoebe/data/repositories/budgets_repository.dart';
import 'package:phoebe/data/repositories/transactions_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/time.dart';

void main() {
  late PhoebeDatabase db;
  late int acc;
  // A Friday.
  final int now = fromIst(2026, 12, 25, 10);
  setUp(() async {
    db = PhoebeDatabase(NativeDatabase.memory());
    acc = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank, openingBalancePaise: const Value<int>(77777700)));
  });
  tearDown(() => db.close());
  Future<void> put(String m, int p, int at, {TxnKind k = TxnKind.expense, int? cat}) => TransactionsRepository(db).add(NewTransaction(
      accountId: acc, direction: k == TxnKind.expense ? TxnDirection.debit : TxnDirection.credit, amountPaise: p, occurredAt: at, kind: k, merchant: m, categoryId: cat));

  test('the month, the week from Monday, and the latest three payments', () async {
    await put('RENT', 1900000, fromIst(2026, 12, 20, 9), cat: 1); // Sunday: last week
    await put('BUS', 2000, fromIst(2026, 12, 21, 9)); // Monday
    await put('LUNCH', 7000, fromIst(2026, 12, 24, 9));
    await put('TODAY', 50000, fromIst(2026, 12, 25, 9));
    final Map<String, dynamic> d = await widgetData(db, now: now, colour: (_) => 1);
    expect(d['spent'], '₹19,590');
    expect(d['month'], 'December');
    expect(d['week'], '₹590');
    expect(d['days'], <int>[2000, 0, 0, 7000, 50000, 0, 0]);
    expect(d['today'], 4);
    expect((d['recent'] as List<dynamic>).map((dynamic r) => '${r['name']} ${r['amount']}'), <String>['Today ₹500', 'Lunch ₹70', 'Bus ₹20']);
  });

  test('income and balances never reach a widget', () async {
    await put('SALARY', 9000000, fromIst(2026, 12, 24, 9), k: TxnKind.income);
    final String all = jsonEncode(await widgetData(db, now: now, colour: (_) => 1));
    for (final String s in <String>['Salary', '90,000', '7,77,777']) {
      expect(all, isNot(contains(s)));
    }
  });

  test('budget and review count', () async {
    Map<String, dynamic> d = await widgetData(db, now: now, colour: (_) => 1);
    expect((d['budget'], d['review']), (null, 0));
    await put('X', 2500, now);
    await put('OLD', 2500, now - 40 * dayMs);
    await BudgetsRepository(db).set(null, 10000);
    d = await widgetData(db, now: now, colour: (_) => 1);
    expect(d['budget'], <String, Object>{'used': 0.25, 'left': '₹75', 'over': false});
    expect(d['review'], 1);
  });
}
