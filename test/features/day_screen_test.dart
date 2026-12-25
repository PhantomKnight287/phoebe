import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/features/home/home_screen.dart';
import 'package:phoebe/features/transactions/day_screen.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/amounts.dart';
import 'package:phoebe/ui/widgets/charts.dart';
import 'package:phoebe/ui/widgets/privacy.dart';

void main() {
  late PhoebeDatabase db;
  // 25 Dec 2026, 18:00 IST.
  final int now = DateTime.utc(2026, 12, 25, 12, 30).millisecondsSinceEpoch;
  final int today = istStartOfDay(now);
  setUp(() => db = PhoebeDatabase(NativeDatabase.memory()));

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> open(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db), clockProvider.overrideWithValue(() => now)],
      child: PrivacyScope(
        controller: PrivacyController(),
        child: MaterialApp(theme: buildPhoebeTheme(), home: Scaffold(body: page)),
      ),
    ));
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  Future<int> txn(int account, String who, int paise, int at, {TxnKind kind = TxnKind.expense}) =>
      db.into(db.transactions).insert(TransactionsCompanion.insert(
          accountId: account,
          direction: kind == TxnKind.refund ? TxnDirection.credit : TxnDirection.debit,
          amountPaise: paise, occurredAt: at, kind: kind, merchantRaw: Value<String>(who), createdAt: 1, updatedAt: 1));

  int spent(WidgetTester tester) => tester.widget<HeroAmount>(find.byType(HeroAmount)).paise;

  testWidgets('a bar opens its day, with the total the bar stands for', (WidgetTester tester) async {
    await tester.runAsync(() async {
      final int a = await AccountsRepository(db).add(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank));
      final int buy = await txn(a, 'Shoes', 200000, today - 2 * dayMs + 1000);
      await txn(a, 'Lunch', 30000, today - 2 * dayMs + 2000);
      final int back = await txn(a, 'Shoes', 50000, today - dayMs + 1000, kind: TxnKind.refund);
      await db.into(db.transferLinks).insert(TransferLinksCompanion.insert(
          outTxnId: buy, inTxnId: Value<int?>(back), type: .refund, matchedBy: MatchedBy.auto, createdAt: 1));
    });
    await open(tester, HomeScreen(onOpenTab: (_) {}));
    final Finder bars = find.byType(DailyBars);
    final List<int> values = tester.widget<DailyBars>(bars).values;
    expect(values[27], 180000);
    final Rect r = tester.getRect(bars);
    expect(r.height, greaterThanOrEqualTo(48));
    // High above where a short bar ends, at the column's very edge.
    await tester.tapAt(Offset(r.left + r.width * 27 / 30 + 1, r.top + 2));
    await settle(tester);
    expect(tester.widget<DayScreen>(find.byType(DayScreen)).day, today - 2 * dayMs);
    expect(spent(tester), 180000);
    expect(find.text('Lunch'), findsOneWidget);
    await close(tester);
  });

  testWidgets('previous and next go day by day and stop at today', (WidgetTester tester) async {
    await tester.runAsync(() async {
      final int a = await AccountsRepository(db).add(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank));
      await txn(a, 'Late dinner', 100, today - 1000);
      await txn(a, 'Breakfast', 200, today);
    });
    await open(tester, DayScreen(day: today));
    expect((find.text('Breakfast').evaluate().length, find.text('Late dinner').evaluate().length), (1, 0));
    await tester.tap(find.bySemanticsLabel('Next day'));
    await settle(tester);
    expect(find.text('Breakfast'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Previous day'));
    await settle(tester);
    expect((find.text('Breakfast').evaluate().length, find.text('Late dinner').evaluate().length), (0, 1));
    await tester.tap(find.bySemanticsLabel('Previous day'));
    await settle(tester);
    expect(find.text('Nothing spent this day.'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Next day'));
    await settle(tester);
    expect(find.text('Late dinner'), findsOneWidget);
    await close(tester);
  });
}
