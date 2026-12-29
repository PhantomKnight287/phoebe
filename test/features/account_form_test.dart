import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/domain/brands.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/features/accounts/account_form_screen.dart';
import 'package:phoebe/features/accounts/add_account_screen.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/fields.dart';
import 'package:phoebe/ui/widgets/privacy.dart';

void main() {
  late PhoebeDatabase db;
  setUp(() => db = PhoebeDatabase(NativeDatabase.memory()));

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> pumpForm(WidgetTester tester, Account? a, {AccountType type = AccountType.bank, Widget? page}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: PrivacyScope(controller: PrivacyController(), child: MaterialApp(
        theme: buildPhoebeTheme(),
        home: Builder(
          builder: (BuildContext c) => Center(
            child: TextButton(
              onPressed: () => Navigator.of(c).push(
                MaterialPageRoute<void>(builder: (_) => page ?? AccountFormScreen(existing: a, type: type)),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      )),
    ));
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('a card can be made the debit card of a bank account', (WidgetTester tester) async {
    final AccountsRepository repo = AccountsRepository(db);
    late int bank;
    late Account card;
    await tester.runAsync(() async {
      bank = await repo.add(AccountsCompanion.insert(name: 'HDFC Savings', type: AccountType.bank, last4: const Value<String?>('1270')));
      final int c = await repo.add(AccountsCompanion.insert(name: 'HDFC Bank Card 9473', type: AccountType.creditCard, last4: const Value<String?>('9473')));
      card = (await repo.byId(c))!;
    });
    await pumpForm(tester, card);

    await tester.scrollUntilVisible(find.text('This is a debit card'), 200, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    await tester.ensureVisible(find.text('This is a debit card'));
    await tester.pump();
    await tester.tap(find.text('This is a debit card'));
    await settle(tester);
    expect(find.text('HDFC Savings'), findsOneWidget);
    await tester.tap(find.text('HDFC Savings'));
    await settle(tester);

    await tester.runAsync(() async {
      expect(await repo.linkedCards(bank), <String>['9473']);
      expect(await repo.byId(card.id), isNull);
    });
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(AccountFormScreen), findsNothing, reason: 'form closes');
    await teardown(tester);
  });

  testWidgets('bank accounts do not offer the debit card action', (WidgetTester tester) async {
    late Account bank;
    await tester.runAsync(() async {
      final AccountsRepository repo = AccountsRepository(db);
      bank = (await repo.byId(await repo.add(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank))))!;
    });
    await pumpForm(tester, bank);
    expect(find.text('This is a debit card'), findsNothing);
    await teardown(tester);
  });

  testWidgets('a card can share a limit with another, edit it once for both, and stop', (WidgetTester tester) async {
    final AccountsRepository repo = AccountsRepository(db);
    late Account a;
    late int b;
    await tester.runAsync(() async {
      Future<int> card(String l, int? limit) => repo.add(AccountsCompanion.insert(
          name: 'Axis $l', type: AccountType.creditCard, last4: Value<String?>(l), creditLimitPaise: Value<int?>(limit)));
      a = (await repo.byId(await card('6478', null)))!;
      b = await card('3101', 10000000);
    });
    final Finder list = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
    Future<void> tapText(String s) async {
      await tester.scrollUntilVisible(find.text(s), 200, scrollable: list);
      await tester.ensureVisible(find.text(s));
      await tester.pump();
      await tester.tap(find.text(s));
      await settle(tester);
    }

    await pumpForm(tester, a);
    await tapText('Shares a limit with…');
    await tester.tap(find.text('Axis ••3101'));
    await settle(tester);
    await tester.drag(list, const Offset(0, 3000));
    await settle(tester);
    expect(find.text('Shared credit limit'), findsOneWidget);
    expect(find.text('1,00,000'), findsOneWidget, reason: 'taken from the other card');
    await tester.enterText(find.widgetWithText(TextField, '1,00,000'), '150000');
    await tapText('Save changes');
    await tester.runAsync(() async {
      final CreditLine l = await db.select(db.creditLines).getSingle();
      expect(l.limitPaise, 15000000);
      expect(((await repo.byId(a.id))!.creditLineId, (await repo.byId(b))!.creditLineId), (l.id, l.id));
      a = (await repo.byId(a.id))!;
    });

    await tester.pump(const Duration(milliseconds: 500));
    await pumpForm(tester, a);
    await tapText('Stop sharing');
    expect(find.text('Shares a limit with…'), findsOneWidget);
    await tester.runAsync(() async => expect(await db.select(db.creditLines).get(), isEmpty));
    await teardown(tester);
  });

  Finder list() => find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
  Future<void> tapOn(WidgetTester tester, String s) async {
    await tester.scrollUntilVisible(find.text(s), 150, scrollable: list());
    await tester.ensureVisible(find.text(s));
    await tester.pump();
    await tester.tap(find.text(s));
    await settle(tester);
  }

  Future<void> type(WidgetTester tester, String label, String text) async {
    final Finder f = find.descendant(
        of: find.byWidgetPredicate((Widget w) => w is PhoebeTextField && w.label == label), matching: find.byType(TextField));
    await tester.scrollUntilVisible(f, 150, scrollable: list());
    await tester.enterText(f, text);
    await tester.pump();
  }

  testWidgets('each kind asks only for its own fields; a card starts with four', (WidgetTester tester) async {
    bool has(String x) => find.text(x).evaluate().isNotEmpty;
    Future<void> choose(String kind) async {
      await pumpForm(tester, null, page: const AddAccountScreen());
      await tester.tap(find.text(kind));
      await settle(tester);
      tester.view.physicalSize = const Size(1080, 6000);
      await tester.pump(const Duration(milliseconds: 400));
    }

    await choose('Bank account');
    expect((has('Bank'), has('HDFC'), has('Debit card last 4 (optional)'), has('Credit limit')), (true, false, false, false));
    await teardown(tester);
    await choose('Credit card');
    expect(tester.widgetList<PhoebeTextField>(find.byType(PhoebeTextField)).map((PhoebeTextField f) => f.label),
        <String>['Bank', 'Last 4 digits', 'Credit limit', 'You owe now (optional)']);
    await tapOn(tester, 'More');
    expect((has('RuPay'), has('Nickname'), has('Bill made on'), has('Shares a limit with…')), (true, true, true, true));
    await teardown(tester);
    await choose('Wallet');
    expect((has('Wallet provider'), has('Credit limit')), (true, false));
    await teardown(tester);
    await choose('Cash');
    expect((has('Wallet provider'), has('Last 4 digits (optional)'), has('Balance today')), (false, false, true));
    await teardown(tester);
  });

  Future<int> put(WidgetTester tester, AccountsCompanion c) async {
    late int id;
    await tester.runAsync(() async => id = await AccountsRepository(db).add(c));
    return id;
  }

  testWidgets('a debit card is a number and a bank account, nothing else', (WidgetTester tester) async {
    final int bank = await put(tester, AccountsCompanion.insert(name: 'Salary', type: AccountType.bank));
    // Phoebe had taken it for a credit card.
    final int card = await put(tester, AccountsCompanion.insert(
        name: 'HDFC Bank Card 9473', type: AccountType.creditCard, last4: const Value<String?>('9473')));
    await pumpForm(tester, null, page: const AddAccountScreen());
    await tester.tap(find.text('Debit card'));
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PhoebeTextField), findsOneWidget);
    await tapOn(tester, 'Add card');
    expect(find.text('Enter the last 4 digits on the card'), findsOneWidget);
    await type(tester, 'Last 4 digits', '9473');
    await tapOn(tester, 'Add card');
    await tester.runAsync(() async {
      expect(await AccountsRepository(db).linkedCards(bank), <String>['9473']);
      expect(await AccountsRepository(db).byId(card), isNull);
    });
    await teardown(tester);
  });

  testWidgets('without a bank account, a debit card says what to do first', (WidgetTester tester) async {
    await pumpForm(tester, null, page: const DebitCardScreen());
    expect(find.text('Add bank account'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('adding a card Phoebe already has updates it', (WidgetTester tester) async {
    final int id = await put(tester, AccountsCompanion.insert(
        name: 'HDFC Bank Card 3453', type: AccountType.creditCard, institution: const Value<String>('HDFC Bank'),
        last4: const Value<String?>('3453'), creditLimitPaise: const Value<int?>(3000000), dueDay: const Value<int?>(5)));
    await tester.runAsync(() => AccountsRepository(db).setOwedNow(id, 694850, at: 5));
    await pumpForm(tester, null, type: AccountType.creditCard);
    await type(tester, 'Last 4 digits', '3453');
    await settle(tester);
    expect(find.text('Phoebe already has this one from your messages. Its payments stay.'), findsOneWidget);
    expect((find.text('30,000').evaluate().length, find.text('HDFC Bank').evaluate().length), (1, 1));
    expect(find.text('6,948.50'), findsNothing, reason: 'owed is private');
    await tapOn(tester, 'Add card');
    await tester.runAsync(() async {
      final Account a = await db.select(db.accounts).getSingle();
      expect((a.id, a.name, a.creditLimitPaise, a.dueDay), (id, 'HDFC Bank Card 3453', 3000000, 5));
      expect(await db.select(db.owedMarks).get(), hasLength(1), reason: 'nothing typed, nothing changed');
    });
    await teardown(tester);
  });

  testWidgets('what the user owes now is kept as of now', (WidgetTester tester) async {
    await pumpForm(tester, null, type: AccountType.creditCard);
    await type(tester, 'Bank', 'HDFC');
    await type(tester, 'Credit limit', '10000');
    await type(tester, 'You owe now (optional)', '1291.45');
    await tapOn(tester, 'Add card');
    await tester.runAsync(() async {
      final AccountsRepository repo = AccountsRepository(db);
      final Account a = await db.select(db.accounts).getSingle();
      final s = (await repo.standingOf(a.id))!;
      expect((s.owed, s.left, s.limit), (129145, 870855, 1000000));
      expect((a.openingBalancePaise, a.limitAt == null), (0, false));
    });
    await teardown(tester);
  });

  testWidgets('a card with no nickname: bank, network and days are chosen by tapping', (WidgetTester tester) async {
    await pumpForm(tester, null, type: AccountType.creditCard);
    await tapOn(tester, 'More');
    // As people type it; stored the way the bank's messages are matched.
    await type(tester, 'Bank', ' hdfc ');
    await type(tester, 'Last 4 digits', '3453');
    await tapOn(tester, 'RuPay');
    await type(tester, 'Credit limit', '300000');
    await tapOn(tester, 'Bill made on');
    await tester.tap(find.text('12'));
    await settle(tester);
    expect(find.text('12th'), findsOneWidget);
    await tapOn(tester, 'Add card');
    await tester.runAsync(() async {
      final Account a = await db.select(db.accounts).getSingle();
      expect((a.name, a.institution, a.last4, a.network, a.creditLimitPaise, a.statementDay, a.dueDay),
          ('HDFC Bank Card 3453', 'HDFC Bank', '3453', CardNetwork.rupay, 30000000, 12, null));
    });
    await teardown(tester);
  });

  testWidgets('any other bank can be typed, and something must name the account', (WidgetTester tester) async {
    await pumpForm(tester, null);
    await tapOn(tester, 'Add account');
    expect(find.text('Enter a bank or give the account a name'), findsOneWidget);
    await type(tester, 'Bank', 'Bank of Baroda');
    await tapOn(tester, 'Add account');
    await tester.runAsync(() async {
      final Account a = await db.select(db.accounts).getSingle();
      expect((a.name, a.institution), ('Bank of Baroda', 'Bank of Baroda'));
    });
    await teardown(tester);
  });

  testWidgets('a new card can join a shared limit and name it', (WidgetTester tester) async {
    final AccountsRepository repo = AccountsRepository(db);
    late int old;
    await tester.runAsync(() async => old = await repo.add(AccountsCompanion.insert(
        name: 'Regalia',
        type: AccountType.creditCard,
        institution: const Value<String>('HDFC Bank'),
        last4: const Value<String?>('2809'),
        creditLimitPaise: const Value<int?>(30000000),
        dueDay: const Value<int?>(2))));
    await pumpForm(tester, null, type: AccountType.creditCard);
    await tapOn(tester, 'More');
    await type(tester, 'Bank', 'HDFC');
    await type(tester, 'Nickname', 'Pixel');
    await tapOn(tester, 'Shares a limit with…');
    await tester.tap(find.text('Regalia ••2809'));
    await settle(tester);
    expect(find.text('3,00,000'), findsOneWidget, reason: 'the limit they share');
    expect(find.text('2nd'), findsOneWidget);
    await type(tester, 'Name of the shared limit', 'My HDFC cards');
    await tapOn(tester, 'Add card');
    await tester.runAsync(() async {
      final CreditLine l = await db.select(db.creditLines).getSingle();
      expect((l.name, l.limitPaise, l.dueDay), ('My HDFC cards', 30000000, 2));
      final List<Account> all = await db.select(db.accounts).get();
      expect(all.map((Account a) => (a.name, a.creditLineId)), <Object>[('Regalia', l.id), ('Pixel', l.id)]);
      expect((await repo.byId(old))!.creditLineId, l.id);
    });
    await teardown(tester);
  });

  testWidgets('a reserve is saved, shown again and cleared', (WidgetTester tester) async {
    final AccountsRepository repo = AccountsRepository(db);
    final Finder field = find.descendant(
      of: find.byWidgetPredicate((Widget w) => w is PhoebeTextField && w.label == 'Reserve (optional)'),
      matching: find.byType(EditableText),
    );
    late Account a;
    Future<void> reload() => tester.runAsync(() async => a = (await repo.byId(a.id))!);
    await tester.runAsync(() async => a = (await repo.byId(await repo.add(AccountsCompanion.insert(
        name: 'Salary', type: AccountType.bank, openingBalancePaise: const Value<int>(5000000)))))!);

    await pumpForm(tester, a);
    await tester.enterText(field, '10000');
    await tapOn(tester, 'Save changes');
    await reload();
    expect((a.reservePaise, a.openingBalancePaise), (1000000, 5000000));
    await teardown(tester);

    await pumpForm(tester, a);
    expect(tester.widget<EditableText>(field).controller.text, '10,000');
    await tester.enterText(field, '');
    await tapOn(tester, 'Save changes');
    await reload();
    expect(a.reservePaise, 0);
    await teardown(tester);
  });

  testWidgets('a new account starts with its reserve; a card has none', (WidgetTester tester) async {
    await pumpForm(tester, null, type: AccountType.creditCard);
    expect(find.text('Reserve (optional)'), findsNothing);
    await teardown(tester);
    await pumpForm(tester, null, type: AccountType.cash);
    Finder field(String label) => find.descendant(
        of: find.byWidgetPredicate((Widget w) => w is PhoebeTextField && w.label == label), matching: find.byType(EditableText));
    await tester.enterText(field('Name'), 'Cash');
    await tester.enterText(field('Reserve (optional)'), '500');
    await tapOn(tester, 'Add account');
    await tester.runAsync(() async => expect((await db.select(db.accounts).getSingle()).reservePaise, 50000));
    await teardown(tester);
  });

  testWidgets('editing keeps what is not touched, and a made-up name is not offered as a nickname',
      (WidgetTester tester) async {
    final AccountsRepository repo = AccountsRepository(db);
    late Account a;
    await tester.runAsync(() async => a = (await repo.byId(await repo.add(AccountsCompanion.insert(
        name: 'HDFC Bank Card 3453',
        type: AccountType.creditCard,
        institution: const Value<String>('HDFC Bank'),
        last4: const Value<String?>('3453'),
        network: const Value<CardNetwork?>(CardNetwork.visa),
        openingBalancePaise: const Value<int>(1245050),
        statementDay: const Value<int?>(31)))))!);
    await pumpForm(tester, a);
    expect(find.text('HDFC Bank Card 3453'), findsNothing);
    await tapOn(tester, 'Save changes');
    await tester.runAsync(() async => expect(await repo.byId(a.id), a));
    await teardown(tester);
  });

  Future<Account> stored(WidgetTester tester, AccountsCompanion c) async {
    late Account a;
    await tester.runAsync(() async {
      final AccountsRepository repo = AccountsRepository(db);
      a = (await repo.byId(await repo.add(c)))!;
    });
    return a;
  }

  testWidgets('saving without a change changes nothing, whatever the name', (WidgetTester tester) async {
    for (final (String name, AccountType type, String inst) in <(String, AccountType, String)>[
      ('Paytm', AccountType.wallet, 'Paytm'),
      ('HDFC', AccountType.bank, 'HDFC Bank'),
    ]) {
      final Account a = await stored(tester,
          AccountsCompanion.insert(name: name, type: type, institution: Value<String>(inst), last4: const Value<String?>('1234')));
      await pumpForm(tester, a);
      await tapOn(tester, 'Save changes');
      await tester.runAsync(() async => expect(await AccountsRepository(db).byId(a.id), a));
      await teardown(tester);
    }
  });

  testWidgets('a wallet without a nickname is called what its top-ups are paid to', (WidgetTester tester) async {
    await pumpForm(tester, null, type: AccountType.wallet);
    await type(tester, 'Wallet provider', 'paytm');
    await type(tester, 'Last 4 digits (optional)', '1234');
    await tapOn(tester, 'Add account');
    await tester.runAsync(() async => expect((await db.select(db.accounts).getSingle()).name, 'Paytm'));
    await teardown(tester);
  });

  testWidgets('sharing while adding never loses the limit and day already given', (WidgetTester tester) async {
    await stored(tester, AccountsCompanion.insert(name: 'Bare', type: AccountType.creditCard));
    await stored(tester, AccountsCompanion.insert(
        name: 'Full', type: AccountType.creditCard, creditLimitPaise: const Value<int?>(50000000), dueDay: const Value<int?>(2)));
    await pumpForm(tester, null, type: AccountType.creditCard);
    await tapOn(tester, 'More');
    await type(tester, 'Nickname', 'New');
    await type(tester, 'Credit limit', '300000');
    await tapOn(tester, 'Shares a limit with…');
    await tester.tap(find.text('Bare'));
    await settle(tester);
    expect(find.text('3,00,000'), findsOneWidget, reason: 'the other card has none');
    await tapOn(tester, 'Stop sharing');
    await tapOn(tester, 'Shares a limit with…');
    await tester.tap(find.text('Full'));
    await settle(tester);
    expect((find.text('5,00,000').evaluate().length, find.text('2nd').evaluate().length), (1, 1));
    await tapOn(tester, 'Stop sharing');
    expect((find.text('3,00,000').evaluate().length, find.text('2nd').evaluate().length), (1, 0));
    await tapOn(tester, 'Add card');
    await tester.runAsync(() async {
      final Account a = (await db.select(db.accounts).get()).last;
      expect((a.name, a.creditLimitPaise, a.dueDay, a.creditLineId), ('New', 30000000, null, null));
    });
    await teardown(tester);
  });
}
