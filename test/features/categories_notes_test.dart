import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/categories_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/features/categories/categories_screen.dart';
import 'package:phoebe/features/categories/category_form_screen.dart';
import 'package:phoebe/features/transactions/txn_detail_screen.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';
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

  Future<void> pumpHome(WidgetTester tester, Widget Function(BuildContext) home) async {
    tester.view.physicalSize = const Size(1080, 2400);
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

  testWidgets('a custom category can be added from the Categories screen', (WidgetTester tester) async {
    await pumpHome(tester, (_) => const CategoriesScreen());
    expect(find.text('Food & Dining'), findsOneWidget);
    await tester.tap(find.text('Add category'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Pets');
    final Finder formList =
        find.descendant(of: find.byType(CategoryFormScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.bySemanticsLabel('dog'), 100, scrollable: formList);
    await Scrollable.ensureVisible(tester.element(find.bySemanticsLabel('dog')), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('dog'));
    await tester.pump();
    final Finder save = find.descendant(of: find.byType(CategoryFormScreen), matching: find.text('Add category'));
    await tester.scrollUntilVisible(save, 200, scrollable: formList);
    await tester.tap(save);
    await settle(tester);
    late List<Category> all;
    await tester.runAsync(() async => all = await CategoriesRepository(db).all());
    final Category pets = all.firstWhere((Category c) => c.name == 'Pets');
    expect(pets.icon, 'dog');
    await tester.scrollUntilVisible(find.text('Pets'), 200,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    expect(find.text('Pets'), findsOneWidget, reason: 'listed after saving');
    await teardown(tester);
  });

  testWidgets('a note can be added from the transaction detail sheet', (WidgetTester tester) async {
    late int id;
    await tester.runAsync(() async {
      final int acc = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'Cash', type: AccountType.cash));
      id = await db.into(db.transactions).insert(TransactionsCompanion.insert(
          accountId: acc, direction: TxnDirection.debit, amountPaise: 2000, occurredAt: 1000, kind: TxnKind.transfer, createdAt: 1, updatedAt: 1));
    });
    await pumpHome(tester, (BuildContext c) => Center(
          child: TextButton(onPressed: () => showTxnDetail(c, id), child: const Text('open')),
        ));
    await tester.tap(find.text('open'));
    await settle(tester);
    expect(find.text('Add a note'), findsOneWidget, reason: 'even on a transfer');
    await tester.tap(find.text('Add a note'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Bus to office');
    await tester.tap(find.text('Save note'));
    await settle(tester);
    late Txn t;
    await tester.runAsync(() async => t = await (db.select(db.transactions)).getSingle());
    expect(t.note, 'Bus to office');
    expect(find.text('Add a note'), findsNothing);
    await teardown(tester);
  });
}
