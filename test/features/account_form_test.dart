import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/features/accounts/account_form_screen.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';

void main() {
  late PhoebeDatabase db;
  setUp(() => db = PhoebeDatabase(NativeDatabase.memory()));

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> pumpForm(WidgetTester tester, Account a) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp(
        theme: buildPhoebeTheme(),
        home: Builder(
          builder: (BuildContext c) => Center(
            child: TextButton(
              onPressed: () => Navigator.of(c).push(
                MaterialPageRoute<void>(builder: (_) => AccountFormScreen(existing: a)),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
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
    await tester.tap(find.text('Axis 3101'));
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
}
