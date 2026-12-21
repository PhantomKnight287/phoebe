import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/transactions_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/main.dart';
import 'package:phoebe/platform/auth.dart';
import 'package:phoebe/providers.dart';

class FakeAuth implements Authenticator {
  bool result = true;
  int calls = 0;
  @override
  Future<bool> authenticate(String reason) async {
    calls++;
    return result;
  }
}

void main() {
  late PhoebeDatabase db;
  late FakeAuth auth;

  setUp(() {
    db = PhoebeDatabase(NativeDatabase.memory());
    auth = FakeAuth();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          authenticatorProvider.overrideWithValue(auth),
        ],
        child: const PhoebeApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> settle(WidgetTester tester) async {
    // Drift streams deliver through real async work.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    // Let Drift's stream-cleanup timers fire. The in-memory DB is dropped
    // with the test; awaiting close() here can hang on pending queries.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('empty app shows the prompt and the nav bar', (WidgetTester tester) async {
    await pumpApp(tester);
    await settle(tester);
    expect(find.text('Spent this month'), findsOneWidget);
    expect(find.text('Tap + to add your first transaction.'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('adding with no account sends you to add one', (WidgetTester tester) async {
    await pumpApp(tester);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Add transaction'));
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    expect(find.text('Add an account first, then you can record money in and out.'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('keypad adds an expense that shows on Home and Activity', (WidgetTester tester) async {
    await tester.runAsync(() => db.into(db.accounts).insert(
          AccountsCompanion.insert(name: 'HDFC Savings', type: AccountType.bank),
        ));
    await pumpApp(tester);
    await settle(tester);

    await tester.tap(find.bySemanticsLabel('Add transaction'));
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);

    for (final String k in <String>['2', '4', '0']) {
      await tester.tap(find.bySemanticsLabel(k));
      await tester.pump();
    }
    expect(find.text('240'), findsOneWidget);
    await tester.tap(find.text('Add expense'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(milliseconds: 500));
    await settle(tester);

    // Back on Home: spend is visible (never masked).
    expect(find.text('₹240'), findsWidgets);

    await tester.tap(find.text('Activity'));
    await tester.pump(const Duration(milliseconds: 300));
    await settle(tester);
    expect(find.text('Expense'), findsWidgets);
    expect(find.text('Today'), findsWidgets);
    await teardown(tester);
  });

  testWidgets('income is masked until authentication succeeds', (WidgetTester tester) async {
    await tester.runAsync(() async {
      final int id = await db.into(db.accounts).insert(
            AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank),
          );
      await TransactionsRepository(db).add(NewTransaction(
        accountId: id,
        direction: TxnDirection.credit,
        amountPaise: 5000000,
        occurredAt: DateTime.now().millisecondsSinceEpoch,
        kind: TxnKind.income,
      ));
    });
    await pumpApp(tester);
    await settle(tester);
    expect(find.text('₹50,000'), findsNothing);
    expect(find.text('₹•••••'), findsWidgets);

    // Failed authentication keeps everything masked.
    auth.result = false;
    await tester.tap(find.bySemanticsLabel('Show amounts'));
    await settle(tester);
    expect(auth.calls, 1);
    expect(find.text('₹50,000'), findsNothing);

    // Success reveals.
    auth.result = true;
    await tester.tap(find.bySemanticsLabel('Show amounts'));
    await settle(tester);
    expect(find.text('₹50,000'), findsWidgets);

    // Backgrounding re-masks.
    for (final AppLifecycleState st in <AppLifecycleState>[
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(st);
    }
    // Frames are off while paused; resume to repaint, still masked.
    for (final AppLifecycleState st in <AppLifecycleState>[
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(st);
    }
    await tester.pump();
    expect(find.text('₹50,000'), findsNothing);
    await teardown(tester);
  });

  testWidgets('revealed amounts re-mask after 2 idle minutes', (WidgetTester tester) async {
    await tester.runAsync(() async {
      final int id = await db.into(db.accounts).insert(
            AccountsCompanion.insert(
              name: 'HDFC',
              type: AccountType.bank,
              openingBalancePaise: const Value<int>(1234500),
            ),
          );
      expect(id, greaterThan(0));
    });
    await pumpApp(tester);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Show amounts'));
    await settle(tester);
    expect(find.text('₹12,345'), findsWidgets);
    await tester.pump(const Duration(minutes: 2, seconds: 1));
    expect(find.text('₹12,345'), findsNothing);
    await teardown(tester);
  });
}
