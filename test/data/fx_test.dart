import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/fx/fx_rates.dart';
import 'package:phoebe/data/fx/reprice.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/time.dart';

void main() {
  test('reads the rate out of the answer', () {
    expect(paisePerUnit('{"amount":1.0,"base":"USD","date":"2026-12-01","rates":{"INR":92.5}}'), 9250);
    expect(paisePerUnit('{"message":"not found"}'), isNull);
    expect(paisePerUnit('<html>'), isNull);
  });
  test('asks only for a currency and a day', () {
    expect(rateUrl('USD', fromIst(2026, 12, 1, 22)).toString(),
        'https://api.frankfurter.dev/v1/2026-12-01?base=USD&symbols=INR');
  });

  group('repriceEstimates', () {
    late PhoebeDatabase db;
    late int acc;
    final List<String> asked = <String>[];
    setUp(() async {
      asked.clear();
      db = PhoebeDatabase(NativeDatabase.memory());
      acc = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'C', type: AccountType.creditCard));
    });
    tearDown(() => db.close());
    Future<void> put(String note, {bool edited = false}) => db.into(db.transactions).insert(TransactionsCompanion.insert(
        accountId: acc, direction: TxnDirection.debit, amountPaise: 219480, occurredAt: fromIst(2026, 12, 1, 22), kind: TxnKind.expense,
        note: Value<String>(note), userEdited: Value<bool>(edited), createdAt: 1, updatedAt: 1));
    Future<int?> rate(String c, int at) async {
      asked.add(c);
      return 9250;
    }

    test("an estimate takes that day's market rate, and says so", () async {
      await put('USD 23.60, rupees estimated');
      await repriceEstimates(db, rate);
      final Txn t = await db.select(db.transactions).getSingle();
      expect((t.amountPaise, t.note), (218300, 'USD 23.60 at ₹92.50, market rate'));
    });
    test('nothing is asked of the internet when there is nothing to price', () async {
      await put('USD 23.60');
      await put('USD 23.60, rupees estimated', edited: true);
      await repriceEstimates(db, rate);
      expect(asked, isEmpty);
    });
    test('offline, the estimate stays for next time', () async {
      await put('USD 23.60, rupees estimated');
      await repriceEstimates(db, (_, _) async => null);
      expect((await db.select(db.transactions).getSingle()).note, endsWith('estimated'));
    });
  });
}
