import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/categorization_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/features/rules/rules_screen.dart';
import 'package:phoebe/features/settings/settings_screen.dart';
import 'package:phoebe/platform/auth.dart';
import 'package:phoebe/platform/file_picker.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/privacy.dart';

class _Auth implements Authenticator {
  bool ok = true;
  @override
  Future<bool> authenticate(String reason) async => ok;
}

class _Saver implements FileSaver {
  String? name, text;
  @override
  Future<bool> save({required String name, required String mime, required Uint8List bytes}) async {
    this.name = name;
    text = utf8.decode(bytes);
    return true;
  }
}

void main() {
  late PhoebeDatabase db;
  late CategorizationRepository repo;
  late _Auth auth;
  late _Saver saver;
  late int account, food, fun;
  final int now = fromIst(2026, 12, 26, 13);

  Future<int> pay(String who, int at, {int paise = 10000}) => db.into(db.transactions).insert(TransactionsCompanion.insert(
      accountId: account, direction: TxnDirection.debit, amountPaise: paise, occurredAt: at, kind: TxnKind.expense,
      merchantRaw: Value<String>(who), createdAt: 1, updatedAt: 1));
  Future<int?> categoryOf(int id) async =>
      (await (db.select(db.transactions)..where((t) => t.id.equals(id))).getSingle()).categoryId;

  Future<void> seed() async {
    account = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank));
    final List<Category> c = await db.select(db.categories).get();
    food = c.firstWhere((Category x) => x.seedKey == 'Food & Dining').id;
    fun = c.firstWhere((Category x) => x.seedKey == 'Entertainment').id;
  }

  setUp(() {
    db = PhoebeDatabase(NativeDatabase.memory());
    repo = CategorizationRepository(db, now: () => now);
    auth = _Auth();
    saver = _Saver();
  });

  test('a rule can be changed, which moves what it sorted, and removed, which moves nothing', () async {
    await seed();
    final int a = await pay('SHARMA STORES', now), b = await pay('SHARMA STORES', now - dayMs), other = await pay('GUPTA', now);
    await repo.choose(a, food);
    await repo.choose(other, food);
    RuleView r = (await repo.watchRules().first).firstWhere((RuleView r) => r.name == 'Sharma Stores');
    expect((r.category.id, r.payments), (food, 2));
    await repo.changeRule(r.rule, fun);
    expect((await categoryOf(a), await categoryOf(b), await categoryOf(other)), (fun, fun, food));
    r = (await repo.watchRules().first).firstWhere((RuleView r) => r.name == 'Sharma Stores');
    await repo.removeRule(r.rule);
    expect(await repo.watchRules().first, hasLength(1));
    expect(await categoryOf(a), fun);
    expect((await repo.load()).guess(merchant: 'SHARMA STORES').categoryId, null, reason: 'asked about again');
  });

  test('an added name sorts what was waiting, by whole words, and yields to a rule for one payee', () async {
    await seed();
    final int own = await pay('SHARMA CINEMA', now);
    await repo.choose(own, fun);
    final int a = await pay('SHARMA SWEETS', now), b = await pay('SHARMAJI', now), later = await pay('SHARMA CINEMA', now);
    expect(await repo.addName(' Sharma ', food), 1);
    expect((await categoryOf(a), await categoryOf(b), await categoryOf(own)), (food, null, fun));
    expect(await categoryOf(later), null, reason: 'its own rule decides, not this one');
    expect((await repo.load()).guess(merchant: 'SHARMA CINEMA').categoryId, fun);
    final RuleView r = (await repo.watchRules().first).firstWhere((RuleView r) => r.name == 'Any “sharma”');
    expect(r.payments, 3);
    await expectLater(repo.addName('sharma', fun), throwsArgumentError);
    await expectLater(repo.addName('ab', fun), throwsArgumentError);
    await repo.changeRule(r.rule, fun);
    expect((await categoryOf(a), await categoryOf(b)), (fun, null));
  });

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> open(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => now),
        authenticatorProvider.overrideWithValue(auth),
        fileSaverProvider.overrideWithValue(saver),
      ],
      child: PrivacyScope(controller: PrivacyController(), child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildPhoebeTheme(),
        builder: (BuildContext c, Widget? w) =>
            MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(0.9)), child: w!),
        home: page,
      )),
    ));
    await settle(tester);
  }

  testWidgets('the rules screen lists, searches and removes', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seed();
      await repo.choose(await pay('SHARMA STORES', now), food);
      await repo.choose(await pay('SHARMA STORES', fromIst(2024, 12, 14, 20)), food);
      await repo.choose(await pay('PVR NEXUS', now), fun);
    });
    await open(tester, const RulesScreen());
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../ui/goldens/rules.png'));
    expect(find.text('PVR Nexus'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'sharma');
    await settle(tester);
    expect(find.text('PVR Nexus'), findsNothing);
    await tester.tap(find.text('Sharma Stores'));
    await settle(tester);
    expect(find.text('Always Food & Dining'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Sat, 14 Dec 2024'), findsOneWidget, reason: 'other years say so');
    expect(find.text('PVR Nexus'), findsNothing);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../ui/goldens/rule_page.png'));
    await tester.tap(find.text('Remove rule'));
    await settle(tester);
    await tester.tap(find.text('Remove'));
    await settle(tester);
    await settle(tester);
    expect(find.text('Nothing matches.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zomato');
    await tester.tap(find.text('Built in'));
    await settle(tester);
    expect(find.text('Food & Dining'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('built-in rules open, show payments, and can be added to', (WidgetTester tester) async {
    late int waiting;
    await tester.runAsync(() async {
      await seed();
      final int z = await pay('ZOMATO LTD', now);
      waiting = await pay('GUPTA TIFFINS', now - dayMs);
      expect(z, isPositive);
    });
    await open(tester, const RulesScreen());
    await tester.tap(find.text('Built in'));
    await settle(tester);
    expect(find.text('zomato'), findsNothing);
    await tester.tap(find.text('Food & Dining'));
    await settle(tester);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../ui/goldens/rules_built_in.png'));
    await tester.tap(find.text('zomato'));
    await settle(tester);
    expect(find.text('Zomato Ltd'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back').last);
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'theobroma');
    await settle(tester);
    await tester.tap(find.text('Add a name'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Tiffins');
    await tester.tap(find.text('Add'));
    await settle(tester);
    await settle(tester);
    expect(find.text('Added. Sorted 1 payment into Food & Dining.'), findsOneWidget);
    await tester.runAsync(() async => expect(await categoryOf(waiting), food));
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('exporting a month needs the owner and has only that month', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await seed();
      await pay('ZOMATO', now, paise: 48650);
      await pay('SWIGGY', fromIst(2026, 11, 30, 23, 59));
    });
    await open(tester, const Scaffold(body: ExportRow()));
    Future<void> export() async {
      await tester.tap(find.text('Export as a spreadsheet'));
      await settle(tester);
      await tester.tap(find.text('December 2026'));
      await settle(tester);
    }

    auth.ok = false;
    await export();
    expect(saver.name, null);
    auth.ok = true;
    await export();
    expect(saver.name, 'Phoebe payments December 2026.csv');
    expect(saver.text, allOf(contains('2026-12-26,13:00,Zomato,'), contains('486.50'), isNot(contains('Swiggy'))));
    expect(find.text('Saved 1 payment. Anyone with the file can read it.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });
}
