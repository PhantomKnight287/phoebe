import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/data/repositories/transfers_repository.dart';
import 'package:phoebe/data/repositories/transactions_repository.dart';
import 'package:phoebe/data/repositories/transit_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/domain/transit/one_pune.dart';
import 'package:phoebe/domain/transit/recharge_fee.dart';

import '../helpers/one_pune.dart';

void main() {
  late PhoebeDatabase db;
  late TransitRepository transit;
  late int bank;
  int now = fromIst(2026, 12, 26, 11);

  setUp(() async {
    now = fromIst(2026, 12, 26, 11);
    db = PhoebeDatabase(NativeDatabase.memory());
    transit = TransitRepository(db, now: () => now);
    bank = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank));
  });
  tearDown(() => db.close());

  Future<int> pay(int paise, int at, String who) => db.into(db.transactions).insert(TransactionsCompanion.insert(
      accountId: bank, direction: TxnDirection.debit, amountPaise: paise, occurredAt: at, kind: TxnKind.expense,
      merchantRaw: Value<String>(who), createdAt: 1, updatedAt: 1));
  Future<List<Txn>> all() => (db.select(db.transactions)..orderBy(<OrderClauseGenerator<$TransactionsTable>>[(t) => OrderingTerm.asc(t.occurredAt)])).get();
  Future<int> spent(int from, int to) async => (await TransactionsRepository(db).watchSpendByCategory(from: from, to: to).first)
      .fold<int>(0, (int s, CategorySpend c) => s + c.paise);
  final int nov = fromIst(2026, 11, 1), dec = fromIst(2026, 12, 1), jan = fromIst(2027, 1, 1), feb = fromIst(2027, 2, 1);
  Future<AccountSummary> wallet() async => (await AccountsRepository(db).watchSummaries(monthStart: dec, monthEnd: jan).first)
      .firstWhere((AccountSummary s) => s.account.type == AccountType.wallet);
  int minute(int at) => (at - fromIst(2026, 8, 1)) ~/ 60000;
  List<Ride> card(List<(int at, int left)> rides) =>
      readOnePune(logOf(<(int, int, int)>[for (final (int at, int left) in rides) (minute(at), 2250, left)], realDate2))!;

  test('the real card: a wallet, nine rides, and November\'s recharge explained', () async {
    final int price = await pay(5900, fromIst(2026, 11, 28, 10), 'ONE PUNE NCMC CARD TVM');
    final int load = await pay(100000, fromIst(2026, 11, 28, 10, 5), 'ONE PUNE NCMC CARD TVM');
    final TapResult r = (await transit.tap('9583', readOnePune(realLog())!))!;
    expect((r.rides, r.spentPaise, r.unexplainedPaise), (9, 9 * 2250 + 100000 - 36580, 0));
    final AccountSummary w = await wallet();
    expect((w.account.last4, w.balancePaise, w.transit!.waitingPaise), ('9583', 16330, 0));
    expect((await all()).firstWhere((Txn t) => t.id == price).kind, TxnKind.expense, reason: 'the card itself was bought');
    expect((await all()).firstWhere((Txn t) => t.id == load).kind, TxnKind.transfer);
    expect(await spent(nov, jan), 5900 + 100000 - 16330, reason: 'all that left the bank, less what is on the card');
  });

  test('tapping again adds nothing, and new rides only once', () async {
    await transit.tap('9583', readOnePune(realLog())!);
    final int n = (await all()).length;
    expect((await transit.tap('9583', readOnePune(realLog())!))!.rides, 0);
    final List<Ride> more = card(<(int, int)>[
      (fromIst(2026, 12, 24, 9, 44), 18580), (fromIst(2026, 12, 24, 23, 24), 16330), (fromIst(2026, 12, 28, 9, 44), 14080),
    ]);
    expect((await transit.tap('9583', more))!.rides, 1);
    expect(await all(), hasLength(n + 1));
    expect((await wallet()).balancePaise, 14080);
  });

  test('the real card after a recharge: only its new rides, and what is on it', () async {
    await transit.tap('9583', readOnePune(realLog())!);
    now = fromIst(2026, 12, 30, 22);
    final TapResult r = (await transit.tap('9583', readOnePune(rechargedLog())!))!;
    expect((r.rides, r.spentPaise, r.unexplainedPaise), (6, 6 * 2250, 98580));
    expect((await wallet()).balancePaise, 101410);
  });

  for (final (String how, String payee) in <(String, String)>[
    ('paid to the card', 'ONE PUNE NCMC CARD TVM'),
    ('paid to an unknown name', 'PREPAID PORTAL'),
  ]) {
    test('1,000 paid, 985.80 on the card: the rest is the fee ($how)', () async {
      await transit.tap('9583', readOnePune(realLog())!);
      now = fromIst(2026, 12, 29, 20);
      final int p = await pay(100000, fromIst(2026, 12, 29, 19), payee);
      await transit.matchRecharges(); // The message comes before the tap.
      now = fromIst(2026, 12, 30, 22);
      expect((await transit.tap('9583', readOnePune(rechargedLog())!))!.unexplainedPaise, 0);
      await transit.matchRecharges();
      final AccountSummary w = await wallet();
      expect((w.balancePaise, w.transit!.waitingPaise, w.transit!.unexplainedPaise), (101410, 0, 0));
      final List<Txn> fees = (await all()).where((Txn t) => t.kind == TxnKind.fee).toList();
      expect(fees.map((Txn t) => (t.amountPaise, t.refNo)), <Object>[(1420, rechargeFeeRef(p))]);
    });
  }

  test('a fee taken out goes with the newest recharge, and an older one is left alone', () async {
    final int old = await pay(100000, fromIst(2026, 11, 28), 'ONE PUNE NCMC CARD TVM');
    await transit.tap('9583', readOnePune(realLog())!);
    final int p = await pay(100000, fromIst(2026, 12, 29, 19), 'ONE PUNE NCMC CARD TVM');
    now = fromIst(2026, 12, 30, 22);
    await transit.tap('9583', readOnePune(rechargedLog())!);
    final List<String?> refs = (await all()).where((Txn t) => t.kind == TxnKind.fee).map((Txn t) => t.refNo).toList();
    expect(refs, <String>[rechargeFeeRef(p)]);
    expect(refs, isNot(contains(rechargeFeeRef(old))));
    expect((await wallet()).balancePaise, 101410);
  });

  test('985.80 the user adds by hand is a payment of 1,000', () async {
    await transit.tap('9583', readOnePune(realLog())!);
    now = fromIst(2026, 12, 30, 22);
    final TapResult r = (await transit.tap('9583', readOnePune(rechargedLog())!))!;
    await transit.addRecharge(r.accountId, loadPaise: 98580, bankId: bank);
    expect((await all()).where((Txn t) => t.accountId == bank).single.amountPaise, 100000);
    expect((await wallet()).transit!.unexplainedPaise, 0);
  });

  test('a ride the user deleted stays deleted', () async {
    await transit.tap('9583', readOnePune(realLog())!);
    await TransactionsRepository(db).delete((await all()).last.id);
    final int n = (await all()).length;
    await transit.tap('9583', readOnePune(realLog())!);
    expect(await all(), hasLength(n));
  });

  test('weeks later: older rides are one line a month, the total from the balance', () async {
    await transit.tap('9583', readOnePune(realLog())!);
    now = fromIst(2027, 1, 8, 12);
    final TapResult r = (await transit.tap('9583', card(<(int, int)>[(fromIst(2027, 1, 8, 9, 44), 16330 - 5 * 2250)])))!;
    expect((r.rides, r.spentPaise), (1, 5 * 2250));
    final List<Txn> lines = (await all()).where((Txn t) => t.note.contains('earlier') || t.note.contains('Earlier')).toList();
    expect(lines.map((Txn t) => MonthRange.containing(t.occurredAt).month), <int>[12, 1]);
    expect(lines.fold<int>(0, (int s, Txn t) => s + t.amountPaise), 4 * 2250);
  });

  test('an online recharge waits for the station, then is on the card; only its fee is spending', () async {
    await pay(100000, fromIst(2026, 11, 28), 'ONE PUNE NCMC CARD TVM');
    await transit.tap('9583', readOnePune(realLog())!);
    now = fromIst(2027, 1, 2);
    await pay(51062, fromIst(2027, 1, 1, 12), 'ONE PUNE NCMC');
    await transit.matchRecharges();
    AccountSummary w = await wallet();
    expect((w.transit!.chipPaise, w.transit!.waitingPaise, w.balancePaise), (16330, 50000, 66330));
    expect(await spent(jan, feb), 1062);
    now = fromIst(2027, 1, 5);
    await transit.tap('9583', card(<(int, int)>[(fromIst(2026, 12, 24, 23, 24), 16330), (fromIst(2027, 1, 4, 9), 16330 + 50000 - 2250)]));
    w = await wallet();
    expect((w.transit!.waitingPaise, w.transit!.unexplainedPaise, w.balancePaise), (0, 0, 64080));
  });

  test('a recharge paid to an unknown name is found by its exact amount, and the name is learned', () async {
    await transit.tap('9583', readOnePune(realLog())!);
    now = fromIst(2027, 1, 5);
    await pay(51062, fromIst(2027, 1, 1, 12), 'PREPAID PORTAL');
    await pay(51000, fromIst(2027, 1, 1, 13), 'SOME SHOP');
    final TapResult r = (await transit.tap('9583', card(<(int, int)>[(fromIst(2026, 12, 24, 23, 24), 16330), (fromIst(2027, 1, 4, 9), 64080)])))!;
    expect(r.unexplainedPaise, 0);
    await pay(101416, fromIst(2027, 1, 4, 12), 'PREPAID PORTAL');
    await transit.matchRecharges();
    expect((await wallet()).transit!.waitingPaise, 100000);
  });

  test('a recharge nobody saw is asked about, and the answer settles it', () async {
    await transit.tap('9583', readOnePune(realLog())!);
    now = fromIst(2027, 1, 5);
    final TapResult r = (await transit.tap('9583', card(<(int, int)>[(fromIst(2026, 12, 24, 23, 24), 16330), (fromIst(2027, 1, 4, 9), 64080)])))!;
    expect(r.unexplainedPaise, 50000);
    await transit.addRecharge(r.accountId, loadPaise: 50000, bankId: bank);
    expect((await wallet()).transit!.unexplainedPaise, 0);
    expect(await spent(jan, feb), 1062 + 2250);
  });

  test('undoing a recharge takes its fee along, and it is not found again', () async {
    await transit.tap('9583', readOnePune(realLog())!);
    final int p = await pay(51062, fromIst(2026, 12, 25), 'ONE PUNE NCMC');
    await transit.matchRecharges();
    await TransfersRepository(db).unlink(p);
    await transit.matchRecharges();
    expect((await all()).where((Txn t) => t.refNo == rechargeFeeRef(p) || t.merchantRaw == 'Recharge'), isEmpty);
    expect((await all()).firstWhere((Txn t) => t.id == p).kind, TxnKind.expense);
  });

  test('another fee rule is used from then on', () async {
    final TapResult r = (await transit.tap('9583', readOnePune(realLog())!))!;
    await transit.setFee(r.accountId, const RechargeFee(basisPoints: 100, capPaise: 500, gstPercent: 0));
    await pay(20200, fromIst(2026, 12, 25), 'ONE PUNE NCMC');
    await transit.matchRecharges();
    expect((await wallet()).transit!.waitingPaise, 20000);
  });
}

String realDate2(int minute) {
  final DateTime d = DateTime.utc(2026, 8).add(Duration(minutes: minute));
  return '${d.year % 100}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
}
