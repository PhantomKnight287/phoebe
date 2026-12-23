import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/db/tables.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/features/home/home_screen.dart';
import 'package:phoebe/features/review/review_screen.dart';
import 'package:phoebe/features/transactions/txn_detail_sheet.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/privacy.dart';

void main() {
  late PhoebeDatabase db;
  late int acc;
  setUp(() => db = PhoebeDatabase(NativeDatabase.memory()));

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<int> spend(String merchant, int paise) => db.into(db.transactions).insert(TransactionsCompanion.insert(
      accountId: acc, direction: TxnDirection.debit, amountPaise: paise, occurredAt: 1000 + paise, kind: TxnKind.expense,
      merchantRaw: Value<String>(merchant), confidence: const Value<int>(0), createdAt: 1, updatedAt: 1));

  Future<void> pump(WidgetTester tester, Widget Function(BuildContext) home, {Size size = const Size(1080, 2400)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db), clockProvider.overrideWithValue(() => 1000)],
      child: PrivacyScope(
        controller: PrivacyController(),
        child: MaterialApp(theme: buildPhoebeTheme(), home: Scaffold(body: Builder(builder: home))),
      ),
    ));
    await settle(tester);
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> seed(WidgetTester tester, Future<void> Function() body) => tester.runAsync(() async {
        acc = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank, last4: const Value<String?>('1270')));
        await body();
      });

  testWidgets('Home shows the review row only while something waits, and it opens the queue', (WidgetTester tester) async {
    await seed(tester, () async {
      await spend('XYZ ENTERPRISES', 24000);
      await spend('OTHER', 100);
    });
    await pump(tester, (_) => HomeScreen(onOpenTab: (_) {}));
    expect(find.text('2 transactions need a category'), findsOneWidget);
    await tester.tap(find.text('2 transactions need a category'));
    await settle(tester);
    expect(find.byType(ReviewScreen), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('Home has no review row when nothing waits', (WidgetTester tester) async {
    await pump(tester, (_) => HomeScreen(onOpenTab: (_) {}));
    expect(find.textContaining('need a category'), findsNothing);
    await teardown(tester);
  });

  testWidgets('one tap on a category settles every transaction of that merchant', (WidgetTester tester) async {
    await seed(tester, () async {
      await spend('XYZ ENTERPRISES', 24000);
      await spend('XYZ ENTERPRISES', 100);
    });
    await pump(tester, (_) => const ReviewScreen());
    expect(find.text('XYZ ENTERPRISES'), findsOneWidget);
    expect(find.textContaining('1 more'), findsOneWidget);
    await tester.tap(find.text('Groceries'));
    await settle(tester);
    expect(find.text('XYZ ENTERPRISES'), findsNothing);
    expect(find.text('Nothing to review.'), findsOneWidget);
    late List<Txn> t;
    await tester.runAsync(() async => t = await db.select(db.transactions).get());
    expect(t.every((Txn x) => x.categoryId != null), isTrue);
    await teardown(tester);
  });

  testWidgets('Other… offers every category', (WidgetTester tester) async {
    await seed(tester, () => spend('XYZ', 24000));
    await pump(tester, (_) => const ReviewScreen());
    await tester.tap(find.text('Other…'));
    await settle(tester);
    expect(find.text('New category…'), findsOneWidget);
    expect(find.text('None'), findsNothing, reason: 'not an answer here');
    await tester.tap(find.text('Transport'));
    await settle(tester);
    expect(find.text('Nothing to review.'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('opened from a notification, it goes straight to the picker for that transaction', (WidgetTester tester) async {
    late int id;
    await seed(tester, () async => id = await spend('XYZ', 24000));
    await pump(tester, (_) => ReviewScreen(askAbout: id));
    expect(find.text('New category…'), findsOneWidget);
    await tester.tap(find.text('Transport'));
    await settle(tester);
    expect(find.text('Nothing to review.'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('a notification already answered opens no picker', (WidgetTester tester) async {
    await pump(tester, (_) => const ReviewScreen(askAbout: 99));
    expect(find.text('New category…'), findsNothing);
    await teardown(tester);
  });

  testWidgets('fits the cover screen', (WidgetTester tester) async {
    await seed(tester, () => spend('A VERY LONG MERCHANT NAME THAT GOES ON AND ON', 123456700));
    await pump(tester, (_) => const ReviewScreen(), size: const Size(340 * 3, 376 * 3));
    expect(tester.takeException(), isNull);
    expect(find.text('Groceries'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('the detail sheet can turn a category into a rule and back', (WidgetTester tester) async {
    late int id;
    await seed(tester, () async {
      id = await spend('XYZ', 24000);
      final Category rent = await (db.select(db.categories)..where((Categories c) => c.name.equals('Rent'))).getSingle();
      await db.update(db.transactions).write(TransactionsCompanion(categoryId: Value<int?>(rent.id)));
    });
    await pump(tester, (BuildContext c) => Center(child: TextButton(onPressed: () => showTxnDetail(c, id), child: const Text('open'))));
    await tester.tap(find.text('open'));
    await settle(tester);
    Future<int> rules() async => (await tester.runAsync(() => db.select(db.merchantRules).get()))!.length;
    await tester.tap(find.text('Always categorise XYZ as Rent'));
    await settle(tester);
    expect(await rules(), 1);
    await tester.tap(find.text('Always categorise XYZ as Rent'));
    await settle(tester);
    expect(await rules(), 0);
    await teardown(tester);
  });
}
