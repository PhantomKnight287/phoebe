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
}
