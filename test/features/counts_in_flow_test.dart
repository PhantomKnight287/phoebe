import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/data/repositories/transactions_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/spend/counts_in.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/features/transactions/activity_screen.dart';
import 'package:phoebe/features/transactions/add_transaction_screen.dart';
import 'package:phoebe/features/transactions/txn_detail_screen.dart';
import 'package:phoebe/features/transactions/txn_list_page.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/amounts.dart';
import 'package:phoebe/ui/widgets/privacy.dart';

void main() {
  late PhoebeDatabase db;
  late int id, acc, travel;
  final int now = fromIst(2026, 12, 25, 18);
  const MonthRange nov = MonthRange(2026, 11), dec = MonthRange(2026, 12);
  late ProviderContainer scope;

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> seed(WidgetTester tester) async {
    db = PhoebeDatabase(NativeDatabase.memory());
    await tester.runAsync(() async {
      acc = await AccountsRepository(db).add(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank));
      travel = (await db.select(db.categories).get()).firstWhere((Category c) => c.name == 'Travel').id;
      id = await db.into(db.transactions).insert(TransactionsCompanion.insert(
          accountId: acc, direction: TxnDirection.debit, amountPaise: 1200000, occurredAt: fromIst(2026, 11, 28, 9),
          kind: TxnKind.expense, merchantRaw: const Value<String>('Metro'), categoryId: Value<int?>(travel), createdAt: 1, updatedAt: 1));
    });
  }

  Future<void> open(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      key: UniqueKey(),
      overrides: [databaseProvider.overrideWithValue(db), clockProvider.overrideWithValue(() => now)],
      child: PrivacyScope(
        controller: PrivacyController(),
        child: MaterialApp(theme: buildPhoebeTheme(), home: Scaffold(body: page)),
      ),
    ));
    await settle(tester);
    scope = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first), listen: false);
  }

  Future<void> tap(WidgetTester tester, String s) async {
    await tester.ensureVisible(find.text(s).last);
    await tester.tap(find.text(s).last);
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  Future<CountsIn?> stored(WidgetTester tester) async =>
      (await tester.runAsync(() => TransactionsRepository(db).watchOne(id).first))!.countsIn;

  testWidgets('the transaction page moves it, spreads it and puts it back', (WidgetTester tester) async {
    await seed(tester);
    await open(tester, TxnDetailScreen(txnId: id));
    expect(find.text('November 2026'), findsOneWidget);
    await tap(tester, 'Counts in');
    expect(find.text('When it was paid'), findsOneWidget);
    await tap(tester, 'December 2026');
    expect(await stored(tester), const CountsIn(dec));
    expect(find.text('December 2026'), findsOneWidget);

    await tap(tester, 'Counts in');
    await tap(tester, 'Spread over several months');
    expect(find.text('₹1,000 a month'), findsOneWidget);
    await tap(tester, '12 months');
    await tap(tester, 'December 2026');
    expect(await stored(tester), const CountsIn(dec, months: 12));
    expect(find.text('Dec 2026 to Nov 2027'), findsOneWidget);
    expect(find.text('₹1,000 a month'), findsOneWidget);

    await tap(tester, 'Counts in');
    await tap(tester, 'November 2026');
    expect(await stored(tester), isNull);
    await close(tester);
  });

  testWidgets('both months list it and say why', (WidgetTester tester) async {
    await seed(tester);
    await tester.runAsync(() => TransactionsRepository(db).setCountsIn(id, const CountsIn(dec, months: 12)));
    await open(tester, const ActivityScreen());
    expect(find.textContaining('Paid 28 Nov · 1 of 12'), findsOneWidget);
    expect(find.text('₹1,000'), findsOneWidget);
    scope.read(selectedMonthProvider.notifier).select(nov);
    await settle(tester);
    expect(find.textContaining('Counts in Dec 2026 to Nov 2027'), findsOneWidget);
    expect(find.text('₹12,000'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a category page follows the counted month, an account page the payment', (WidgetTester tester) async {
    await seed(tester);
    await tester.runAsync(() => TransactionsRepository(db).setCountsIn(id, const CountsIn(dec)));
    int total() => tester.widget<HeroAmount>(find.byType(HeroAmount)).paise;
    await open(tester, CategoryScreen(categoryId: travel, name: 'Travel'));
    expect(total(), 1200000);
    // Changing month never shows one month's rows against another's total.
    scope.read(selectedMonthProvider.notifier).select(nov);
    await tester.pump();
    expect(total(), 1200000);
    await settle(tester);
    expect(total(), 0);
    await open(tester, AccountScreen(accountId: acc));
    expect(total(), 0);
    expect(find.text('Metro'), findsNothing);
    scope.read(selectedMonthProvider.notifier).select(nov);
    await settle(tester);
    expect(total(), 1200000);
    await close(tester);
  });

  testWidgets('adding an expense can say where it counts', (WidgetTester tester) async {
    await seed(tester);
    await open(tester, const AddTransactionScreen());
    await tap(tester, '5');
    await tap(tester, 'Counts in December');
    await tap(tester, 'January 2027');
    expect(find.text('Counts in January 2027'), findsOneWidget);
    await tap(tester, 'Add expense');
    await tester.runAsync(() async {
      final Txn t = (await db.select(db.transactions).get()).last;
      expect((t.amountPaise, CountsIn.stored(t.countsFrom, t.countsMonths)), (500, const CountsIn(MonthRange(2027, 1))));
    });
    await close(tester);
  });
}
