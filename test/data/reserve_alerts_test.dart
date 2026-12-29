import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/notify/category_notifier.dart';
import 'package:phoebe/data/notify/reserve_alerts.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/data/repositories/categorization_repository.dart';
import 'package:phoebe/data/repositories/settings_repository.dart';
import 'package:phoebe/domain/enums.dart';

import '../helpers/fake_poster.dart';

void main() {
  late PhoebeDatabase db;
  late FakePoster poster;
  late ReserveAlerts alerts;
  late int bank;

  Future<int> account(int balance, int reserve, {AccountType type = AccountType.bank}) => db.into(db.accounts).insert(
      AccountsCompanion.insert(name: 'Salary', type: type, openingBalancePaise: Value<int>(balance), reservePaise: Value<int>(reserve)));
  Future<void> pay(int paise, {TxnDirection direction = TxnDirection.debit}) => db.into(db.transactions).insert(
      TransactionsCompanion.insert(accountId: bank, direction: direction, amountPaise: paise, occurredAt: 1,
          kind: TxnKind.transfer, createdAt: 1, updatedAt: 1));
  Future<List<int>> asked() async => <int>[for (final AccountSummary s in await alerts.watchQuestions().first) s.account.id];

  setUp(() async {
    db = PhoebeDatabase(NativeDatabase.memory());
    poster = FakePoster();
    alerts = ReserveAlerts(db);
    bank = await account(100000, 40000);
  });
  tearDown(() => db.close());

  test('exactly the reserve is enough; a paisa less is told once, without an amount', () async {
    await pay(60000);
    await alerts.sync(poster);
    expect(poster.shown, isEmpty);
    expect(await asked(), isEmpty);
    await pay(1);
    await alerts.sync(poster);
    final CategoryNote n = poster.shown.values.single;
    expect(n.channel, NoteChannel.reserve);
    expect(n.title, contains('is below its reserve'));
    expect('${n.title}${n.body}', isNot(matches(RegExp(r'[₹\d]'))));
    expect(await asked(), <int>[bank]);
    await pay(1);
    await alerts.sync(poster);
    expect(poster.posts, hasLength(1));
  });

  test('swiped away it stays away, but Review keeps it', () async {
    await pay(70000);
    await alerts.sync(poster);
    poster.shown.clear();
    await alerts.sync(poster);
    expect(poster.shown, isEmpty);
    expect(await asked(), <int>[bank]);
  });

  test('topping up takes it away, and the next time is told again', () async {
    await pay(70000);
    await alerts.sync(poster);
    await alerts.dismiss(bank);
    await pay(70000, direction: TxnDirection.credit);
    await alerts.sync(poster);
    expect(poster.shown, isEmpty);
    await pay(70000);
    expect(await asked(), <int>[bank]);
    await alerts.sync(poster);
    expect((poster.shown.length, poster.posts.length), (1, 2));
  });

  test('answered in Review, the notification goes too', () async {
    await pay(70000);
    await alerts.sync(poster);
    await alerts.dismiss(bank);
    await alerts.sync(poster);
    expect(poster.shown, isEmpty);
    expect(await asked(), isEmpty);
    expect(poster.posts, hasLength(1));
  });

  test('answering reaches a stream that is already open', () async {
    await pay(70000);
    final Future<void> seen = expectLater(
        alerts.watchQuestions().map((List<AccountSummary> l) => l.length), emitsInOrder(<int>[1, 0]));
    await pumpEventQueue();
    await alerts.dismiss(bank);
    await seen;
  });

  test('cards, archived accounts and accounts without a reserve are never below', () async {
    await account(-500, 0);
    await account(0, 500, type: AccountType.creditCard);
    await pay(70000);
    await AccountsRepository(db).archive(bank);
    await alerts.sync(poster);
    expect(poster.shown, isEmpty);
    expect(await asked(), isEmpty);
  });

  test('with notifications off nothing is lost: it is told once they are on', () async {
    poster.allowed = false;
    await pay(70000);
    await alerts.sync(poster);
    poster.allowed = true;
    await alerts.sync(poster);
    expect(poster.shown, hasLength(1));
  });

  test('category and reserve notifications leave each other alone', () async {
    await db.into(db.transactions).insert(TransactionsCompanion.insert(accountId: bank, direction: TxnDirection.debit,
        amountPaise: 70000, occurredAt: 1000, kind: TxnKind.expense, merchantRaw: const Value<String>('XYZ'),
        confidence: const Value<int>(0), createdAt: 1, updatedAt: 1));
    final CategoryNotifier categories =
        CategoryNotifier(CategorizationRepository(db), poster, SettingsRepository(db), now: () => 1000);
    for (int i = 0; i < 2; i++) {
      await alerts.sync(poster);
      await categories.sync();
    }
    expect(poster.shown.values.map((CategoryNote n) => n.channel).toSet(), NoteChannel.values.toSet());
    expect(poster.cancelled, isEmpty);
  });
}
