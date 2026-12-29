import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/notify/category_notifier.dart';
import 'package:phoebe/data/repositories/transactions_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/features/categories/category_form_screen.dart';
import 'package:phoebe/features/groups/groups.dart';
import 'package:phoebe/features/insights/insights_screen.dart';
import 'package:phoebe/features/settings/settings_screen.dart';
import 'package:phoebe/features/transactions/activity_screen.dart';
import 'package:phoebe/features/transactions/txn_detail_screen.dart';
import 'package:phoebe/features/transactions/txn_list_page.dart';
import 'package:phoebe/main.dart';
import 'package:phoebe/platform/auth.dart';
import 'package:phoebe/providers.dart';

import '../helpers/fake_poster.dart';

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

  Future<void> pumpApp(WidgetTester tester, {NotePoster poster = const NoNotes()}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          authenticatorProvider.overrideWithValue(auth),
          notePosterProvider.overrideWithValue(poster),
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
    expect(find.text('Spent'), findsOneWidget);
    expect(find.text('Tap + to add your first transaction.'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('a payment that breaks a reserve is told once the balance has settled', (WidgetTester tester) async {
    final FakePoster poster = FakePoster();
    late int id;
    Future<void> move(TxnDirection d) => tester.runAsync(() => TransactionsRepository(db).add(NewTransaction(
        accountId: id, direction: d, amountPaise: 80000, occurredAt: DateTime.now().millisecondsSinceEpoch,
        kind: TxnKind.transfer)));
    await tester.runAsync(() async => id = await db.into(db.accounts).insert(AccountsCompanion.insert(
        name: 'HDFC', type: AccountType.bank, openingBalancePaise: const Value<int>(100000), reservePaise: const Value<int>(50000))));
    await pumpApp(tester, poster: poster);
    await settle(tester);
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);

    await move(TxnDirection.debit);
    await settle(tester);
    await move(TxnDirection.credit);
    await settle(tester);
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(poster.posts, isEmpty, reason: 'it was back before it settled');

    await move(TxnDirection.debit);
    await settle(tester);
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(poster.shown.values.single.channel, NoteChannel.reserve);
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
    expect(find.bySemanticsLabel('Amount 240 rupees'), findsOneWidget);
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
    expect(find.text(dayMonthLabel(DateTime.now().millisecondsSinceEpoch)), findsWidgets);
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
    await tester.tap(find.text('Accounts'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Show amounts').hitTestable());
    await settle(tester);
    expect(find.text('₹12,345'), findsWidgets);
    await tester.pump(const Duration(minutes: 2, seconds: 1));
    expect(find.text('₹12,345'), findsNothing);
    await teardown(tester);
  });

  group('back button', () {
    int tab(WidgetTester t) => t.widget<IndexedStack>(find.byType(IndexedStack).first).index!;
    Future<bool> back(WidgetTester t) async {
      bool exited = false;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (MethodCall c) async {
        if (c.method == 'SystemNavigator.pop') exited = true;
        return null;
      });
      await t.binding.handlePopRoute();
      await t.pump(const Duration(milliseconds: 100));
      return exited;
    }

    testWidgets('goes back through the tabs visited, then leaves from Home', (WidgetTester tester) async {
      await pumpApp(tester);
      await settle(tester);
      await tester.tap(find.text('Activity'));
      await tester.pump();
      await tester.tap(find.text('Accounts').last);
      await tester.pump();
      expect(tab(tester), 3);
      expect(await back(tester), isFalse);
      expect(tab(tester), 1);
      expect(await back(tester), isFalse);
      expect(tab(tester), 0);
      expect(await back(tester), isTrue);
      await teardown(tester);
    });

    testWidgets('always passes Home before leaving', (WidgetTester tester) async {
      await pumpApp(tester);
      await settle(tester);
      await tester.tap(find.text('Activity'));
      await tester.pump();
      await tester.tap(find.text('Home'));
      await tester.pump();
      expect(await back(tester), isFalse);
      expect(tab(tester), 1);
      expect(await back(tester), isFalse);
      expect(tab(tester), 0);
      expect(await back(tester), isTrue);
      await teardown(tester);
    });
  });

  testWidgets('Activity: only income is hidden, and the eye there shows it', (WidgetTester tester) async {
    await tester.runAsync(() async {
      Future<int> acc(String n) => db.into(db.accounts).insert(AccountsCompanion.insert(name: n, type: AccountType.bank));
      final int a = await acc('One'), b = await acc('Two');
      final TransactionsRepository r = TransactionsRepository(db);
      final int now = DateTime.now().millisecondsSinceEpoch;
      await r.addTransfer(fromId: a, toId: b, amountPaise: 700000, occurredAt: now);
      Future<void> credit(int paise, TxnKind k) =>
          r.add(NewTransaction(accountId: a, direction: TxnDirection.credit, amountPaise: paise, occurredAt: now, kind: k));
      await credit(30000, TxnKind.refund);
      await credit(9000000, TxnKind.income);
    });
    await pumpApp(tester);
    await settle(tester);
    await tester.tap(find.text('Activity'));
    await settle(tester);
    final Finder list = find.byType(ActivityScreen);
    Finder inList(Finder f) => find.descendant(of: list, matching: f);
    expect(inList(find.text('₹7,000')), findsNWidgets(2), reason: 'both sides of the transfer, without a plus');
    expect(inList(find.textContaining('Transfer ·')), findsNWidgets(2));
    expect(inList(find.text('+₹300')), findsOneWidget);
    expect(inList(find.text('+₹•••••')), findsOneWidget);
    await tester.tap(inList(find.bySemanticsLabel('Show amounts')));
    await settle(tester);
    expect(auth.calls, 1);
    expect(inList(find.text('+₹90,000')), findsOneWidget);
    await teardown(tester);
  });

  group('Activity follows edits at once', () {
    Future<void> openShop(WidgetTester tester) async {
      await tester.runAsync(() async {
        final int a = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'One', type: AccountType.bank));
        await TransactionsRepository(db).add(NewTransaction(
            accountId: a, direction: TxnDirection.debit, amountPaise: 700000,
            occurredAt: DateTime.now().millisecondsSinceEpoch, kind: TxnKind.expense, merchant: 'SHOP'));
      });
      await pumpApp(tester);
      await settle(tester);
      await tester.tap(find.text('See all').first);
      await settle(tester);
      await tester.tap(find.descendant(of: find.byType(ActivityScreen), matching: find.text('Shop')));
      for (int i = 0; i < 5; i++) {
        await settle(tester);
      }
    }

    Future<void> close(WidgetTester tester) async {
      for (int i = 0; i < 8; i++) {
        await settle(tester);
      }
    }

    Finder inActivity(String t) => find.descendant(of: find.byType(ActivityScreen), matching: find.textContaining(t));

    testWidgets('a change made in the sheet', (WidgetTester tester) async {
      await openShop(tester);
      await tester.tap(find.text('Expense'));
      await close(tester);
      await tester.tap(find.text('Transfer'));
      await close(tester);
      await tester.binding.handlePopRoute();
      await close(tester);
      expect(inActivity('Transfer ·'), findsOneWidget);
      await teardown(tester);
    });

    testWidgets('an amount changed on the edit screen', (WidgetTester tester) async {
      await openShop(tester);
      await tester.tap(find.bySemanticsLabel('More'));
      await close(tester);
      await tester.tap(find.text('Edit'));
      await close(tester);
      await tester.tap(find.bySemanticsLabel('5').last);
      await close(tester);
      await tester.tap(find.textContaining('Save').last);
      await close(tester);
      expect(find.text('₹70,005'), findsOneWidget, reason: 'the page itself');
      await tester.binding.handlePopRoute();
      await close(tester);
      expect(inActivity('₹70,005'), findsWidgets);
      await teardown(tester);
    });
  });

  testWidgets('tapping Income lists the income of the month, hidden until unlocked', (WidgetTester tester) async {
    await tester.runAsync(() async {
      final int a = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'One', type: AccountType.bank));
      final TransactionsRepository r = TransactionsRepository(db);
      final int now = DateTime.now().millisecondsSinceEpoch;
      Future<void> put(String m, TxnDirection d, int paise, TxnKind k, {int? at}) =>
          r.add(NewTransaction(accountId: a, direction: d, amountPaise: paise, occurredAt: at ?? now, kind: k, merchant: m));
      await put('SALARY', TxnDirection.credit, 9000000, TxnKind.income);
      await put('FRIEND', TxnDirection.credit, 100000, TxnKind.income);
      await put('SHOP', TxnDirection.debit, 5000, TxnKind.expense);
      await put('SHOPBACK', TxnDirection.credit, 5000, TxnKind.refund);
      await put('LONG AGO', TxnDirection.credit, 700, TxnKind.income, at: now - 70 * dayMs);
    });
    await pumpApp(tester);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('See income'));
    for (int i = 0; i < 5; i++) {
      await settle(tester);
    }
    final Finder screen = find.byType(IncomeScreen);
    Finder on(Finder f) => find.descendant(of: screen, matching: f);
    expect(on(find.text('Salary')), findsOneWidget);
    expect(on(find.text('Friend')), findsOneWidget);
    for (final String no in <String>['Shop', 'Shopback', 'Long Ago']) {
      expect(on(find.text(no)), findsNothing, reason: no);
    }
    expect(on(find.textContaining('90,000')), findsNothing);
    await tester.tap(on(find.bySemanticsLabel('Show amounts')));
    await settle(tester);
    expect(on(find.text('₹91,000')), findsOneWidget, reason: 'the total');
    expect(on(find.text('+₹90,000')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump(); // starts closing
    await tester.pump(const Duration(seconds: 1)); // the closing animation
    await tester.pump();
    expect(screen, findsNothing);
    expect(find.text('Spent'), findsOneWidget);
    await teardown(tester);
  });

  group('nothing flickers', () {
    Future<void> seedTwoMonths(WidgetTester tester) => tester.runAsync(() async {
          final int a = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'One', type: AccountType.bank));
          final MonthRange m = MonthRange.containing(DateTime.now().millisecondsSinceEpoch);
          final TransactionsRepository r = TransactionsRepository(db);
          for (final (MonthRange x, int p) in <(MonthRange, int)>[(m, 11100), (m.previous, 22200)]) {
            await r.add(NewTransaction(accountId: a, direction: TxnDirection.debit, amountPaise: p, occurredAt: x.start + dayMs ~/ 2, kind: TxnKind.expense, merchant: 'SHOP$p'));
          }
        });

    testWidgets('switching month keeps the old figures until the new ones are there', (WidgetTester tester) async {
      await seedTwoMonths(tester);
      await pumpApp(tester);
      await settle(tester);
      final ProviderContainer c = ProviderScope.containerOf(tester.element(find.byType(ActivityScreen, skipOffstage: false)));
      final MonthRange now = c.read(selectedMonthProvider);
      expect(find.text('₹111'), findsWidgets);
      c.read(selectedMonthProvider.notifier).select(now.previous);
      await tester.pump(); // the very next frame, before the database answers
      expect(find.text('₹0'), findsNothing, reason: 'a flash of nothing');
      expect(find.text('₹111'), findsWidgets);
      await settle(tester);
      expect(find.text('₹222'), findsWidgets);

      await tester.tap(find.text('Activity'));
      await settle(tester);
      expect(find.text('Shop22200'), findsOneWidget);
      c.read(selectedMonthProvider.notifier).select(now);
      await tester.pump();
      expect(find.text('Shop22200'), findsOneWidget, reason: 'the list must not collapse');
      await settle(tester);
      expect(find.text('Shop11100'), findsOneWidget);
      await teardown(tester);
    });

    testWidgets('opening the app never claims there is nothing before it has looked', (WidgetTester tester) async {
      await seedTwoMonths(tester);
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(overrides: [databaseProvider.overrideWithValue(db)], child: const PhoebeApp()));
      expect(find.text('₹0').hitTestable(), findsNothing, reason: 'holds its place, unseen');
      expect(find.text('Tap + to add your first transaction.'), findsNothing);
      await settle(tester);
      expect(find.text('₹111'), findsWidgets);
      await teardown(tester);
    });

    testWidgets('a page opens within a quarter of a second', (WidgetTester tester) async {
      await pumpApp(tester);
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(ModalRoute.of(tester.element(find.byType(SettingsScreen)))!.animation!.isCompleted, isTrue);
      await teardown(tester);
    });
  });

  testWidgets('a category in Insights opens its payments, and they add up to its figure', (WidgetTester tester) async {
    await tester.runAsync(() async {
      final int a = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'One', type: AccountType.bank));
      final Map<String, int> c = <String, int>{for (final Category x in await db.select(db.categories).get()) x.name: x.id};
      final int now = DateTime.now().millisecondsSinceEpoch;
      Future<void> put(String m, int p, {String? cat, TxnKind k = TxnKind.expense}) => TransactionsRepository(db).add(NewTransaction(
          accountId: a, direction: k == TxnKind.refund ? TxnDirection.credit : TxnDirection.debit, amountPaise: p, occurredAt: now, kind: k, merchant: m, categoryId: c[cat]));
      await put('LANDLORD', 1900000, cat: 'Rent');
      await put('DEPOSIT BACK', 100000, cat: 'Rent', k: TxnKind.refund);
      await put('SHOP', 5000, cat: 'Shopping');
      await put('MYSTERY', 7000);
    });
    await pumpApp(tester);
    await settle(tester);
    await tester.tap(find.text('Insights'));
    await settle(tester);
    Future<void> open(String name) async {
      await tester.tap(find.descendant(of: find.byType(InsightsScreen), matching: find.text(name)));
      for (int i = 0; i < 4; i++) {
        await settle(tester);
      }
    }

    Finder on(String t) => find.descendant(of: find.byType(TxnListPage), matching: find.text(t));
    final Finder insights = find.byType(InsightsScreen);
    double right(String t) => tester.getTopRight(find.descendant(of: insights, matching: find.text(t))).dx;
    expect(right('₹18,000'), right('₹50'), reason: 'amounts share one right edge');
    await open('Rent');
    expect(on('Landlord'), findsOneWidget);
    expect(on('Deposit Back'), findsOneWidget);
    expect(on('Shop'), findsNothing);
    expect(on('₹18,000'), findsWidgets, reason: 'the same figure as in Insights');
    await tester.binding.handlePopRoute();
    for (int i = 0; i < 4; i++) {
      await settle(tester);
    }
    await open('Uncategorised');
    expect(on('Mystery'), findsOneWidget);
    expect(on('Landlord'), findsNothing);
    await teardown(tester);
  });

  testWidgets('keypad: a refused key changes nothing, and holding delete clears it all', (WidgetTester tester) async {
    await tester.runAsync(() => db.into(db.accounts).insert(AccountsCompanion.insert(name: 'One', type: AccountType.bank)));
    await pumpApp(tester);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Add transaction'));
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    for (final String k in <String>['1', '2', 'Decimal point', '5', '0', '7', 'Decimal point']) {
      await tester.tap(find.bySemanticsLabel(k));
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(find.bySemanticsLabel('Amount 12.50 rupees'), findsOneWidget);
    await tester.longPress(find.bySemanticsLabel('Delete'));
    await tester.pump();
    expect(find.bySemanticsLabel('Amount 0 rupees'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await teardown(tester);
  });

  testWidgets('a budget set in Insights shows what is left there and on Home', (WidgetTester tester) async {
    await tester.runAsync(() async {
      final int a = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'One', type: AccountType.bank));
      final Category food = (await db.select(db.categories).get()).first;
      await TransactionsRepository(db).add(NewTransaction(
          accountId: a, direction: TxnDirection.debit, amountPaise: 300000, occurredAt: DateTime.now().millisecondsSinceEpoch, kind: TxnKind.expense, categoryId: food.id));
    });
    await pumpApp(tester);
    await settle(tester);
    expect(find.text('Set a monthly budget').hitTestable(), findsNothing, reason: 'Home does not nag');
    await tester.tap(find.text('Insights'));
    await settle(tester);
    Future<void> set(String amount) async {
      for (int i = 0; i < 4; i++) {
        await settle(tester);
      }
      await tester.enterText(find.byType(TextField).last, amount);
      await tester.tap(find.text('Save budget'));
      for (int i = 0; i < 5; i++) {
        await settle(tester);
      }
    }

    await tester.tap(find.text('Set a monthly budget'));
    await set('10,000');
    expect(find.descendant(of: find.byType(InsightsScreen), matching: find.text('₹7,000 left of ₹10,000')), findsOneWidget);
    await tester.tap(find.text('Food & Dining').hitTestable().first);
    for (int i = 0; i < 4; i++) {
      await settle(tester);
    }
    await tester.tap(find.descendant(of: find.byType(CategoryScreen), matching: find.text('Set a monthly budget')));
    await set('2500');
    expect(find.descendant(of: find.byType(CategoryScreen), matching: find.text('₹500 over ₹2,500')), findsOneWidget);
    await tester.binding.handlePopRoute();
    for (int i = 0; i < 4; i++) {
      await settle(tester);
    }
    await tester.tap(find.text('Home'));
    await settle(tester);
    expect(find.text('₹7,000 left of ₹10,000').hitTestable(), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('a payment put into House by hand shows up in the group and its total', (WidgetTester tester) async {
    await tester.runAsync(() async {
      final int a = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'One', type: AccountType.bank));
      final Map<String, int> c = <String, int>{for (final Category x in await db.select(db.categories).get()) x.name: x.id};
      Future<void> put(String m, int p, String cat) => TransactionsRepository(db).add(NewTransaction(
          accountId: a, direction: TxnDirection.debit, amountPaise: p, occurredAt: DateTime.now().millisecondsSinceEpoch, kind: TxnKind.expense, merchant: m, categoryId: c[cat]));
      await put('LANDLORD', 1900000, 'Rent');
      await put('FRIDGE', 3200000, 'Shopping');
    });
    await pumpApp(tester);
    await settle(tester);
    Future<void> wait() async {
      for (int i = 0; i < 4; i++) {
        await settle(tester);
      }
    }

    await tester.tap(find.text('Fridge').hitTestable());
    await wait();
    await tester.tap(find.text('Add to a group'));
    await wait();
    await tester.tap(find.byType(Switch).hitTestable().first);
    await wait();
    await tester.binding.handlePopRoute();
    await wait();
    expect(find.descendant(of: find.byType(TxnDetailScreen), matching: find.text('House')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await wait();
    await tester.tap(find.text('Insights'));
    await wait();
    await tester.tap(find.text('Groups'));
    await wait();
    await tester.tap(find.text('House').hitTestable());
    await wait();
    Finder on(String t) => find.descendant(of: find.byType(GroupScreen), matching: find.text(t));
    expect(on('₹51,000'), findsWidgets);
    expect(on('Fridge'), findsOneWidget);
    expect(on('Landlord'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('a category can be made from Insights and opens when saved', (WidgetTester tester) async {
    await pumpApp(tester);
    await settle(tester);
    Future<void> wait() async {
      for (int i = 0; i < 5; i++) {
        await settle(tester);
      }
    }

    await tester.tap(find.text('Insights'));
    await wait();
    await tester.tap(find.text('New category').hitTestable());
    await wait();
    await tester.enterText(
        find.descendant(of: find.byType(CategoryFormScreen), matching: find.byType(TextField)).first, 'Pets');
    await tester.testTextInput.receiveAction(TextInputAction.done); // the keyboard goes away
    await wait();
    final Finder save = find.text('Add category');
    await tester.scrollUntilVisible(save, 300,
        scrollable: find.descendant(of: find.byType(CategoryFormScreen), matching: find.byType(Scrollable)).first);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await wait();
    expect(find.descendant(of: find.byType(CategoryScreen), matching: find.text('Pets')), findsOneWidget);
    expect(find.descendant(of: find.byType(CategoryScreen), matching: find.text('Set a monthly budget')), findsOneWidget);
    await teardown(tester);
  });
}
