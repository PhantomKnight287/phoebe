import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/logos/logo_search.dart';
import 'package:phoebe/data/logos/photo_store.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/data/repositories/bank_logos_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/features/accounts/account_form_screen.dart';
import 'package:phoebe/features/common/account_logo.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/icons.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/brand_logo.dart';
import 'package:phoebe/ui/widgets/fields.dart';

final List<int> pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');

void main() {
  late PhoebeDatabase db;
  late Directory tmp;
  final List<Uri> asked = <Uri>[];

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 12; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> open(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      key: UniqueKey(),
      overrides: [
        databaseProvider.overrideWithValue(db),
        photoStoreProvider.overrideWithValue(PhotoStore(Directory('${tmp.path}/p'))),
        logoSearchProvider.overrideWithValue(LogoSearch(
          ask: (Uri u) async {
            asked.add(u);
            return (200, '{"results":[{"trackName":"bob World","artworkUrl512":"https://is1-ssl.mzstatic.com/t/512x512bb.jpg"}]}');
          },
          download: (Uri u) async => pixel,
        )),
      ],
      child: MaterialApp(
        theme: buildPhoebeTheme(),
        home: Builder(
          builder: (BuildContext c) => TextButton(
              onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => Scaffold(body: page))), child: const Text('open')),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Finder field(String label) => find.descendant(
      of: find.byWidgetPredicate((Widget w) => w is PhoebeTextField && w.label == label), matching: find.byType(TextField));
  Future<void> tap(WidgetTester tester, String s) async {
    await tester.ensureVisible(find.text(s).last);
    await tester.tap(find.text(s).last);
    await settle(tester);
  }

  Future<void> logo(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Choose logo'));
    await settle(tester);
  }

  int files() => tmp.listSync(recursive: true).whereType<File>().length;

  setUp(() {
    db = PhoebeDatabase(NativeDatabase.memory());
    tmp = Directory.systemTemp.createTempSync('phoebe_bank');
    asked.clear();
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  testWidgets('any bank can have its logo, for all its accounts', (WidgetTester tester) async {
    await open(tester, const AccountFormScreen());
    await tester.enterText(field('Bank'), 'Bank of Barod');
    await settle(tester);
    await logo(tester);
    expect(asked, isEmpty, reason: 'nothing is sent before search is pressed');
    expect(find.text('Blinkit'), findsNothing, reason: 'shops are not banks');
    await tap(tester, 'Search more logos');
    expect(asked.single.queryParameters['term'], 'bank of barod');
    await tap(tester, 'bob World');
    // The name typed stays, and correcting it keeps the logo.
    expect(find.widgetWithText(TextField, 'Bank of Barod'), findsOneWidget);
    await tester.enterText(field('Bank'), 'Bank of Baroda');
    await settle(tester);
    await tap(tester, 'Add account');
    late Account a;
    await tester.runAsync(() async {
      a = await db.select(db.accounts).getSingle();
      expect(a.institution, 'Bank of Baroda');
      expect((await BankLogosRepository(db).watch().first)['bank of baroda'], startsWith('photo:'));
    });
    await open(tester, AccountLogo(a));
    expect(find.byType(LogoImage), findsOneWidget);

    // The next account there: one tap, no search.
    await open(tester, const AccountFormScreen(key: ValueKey<int>(1), type: AccountType.creditCard));
    await tester.enterText(field('Bank'), 'baro');
    await settle(tester);
    await tap(tester, 'Bank of Baroda');
    expect(find.widgetWithText(TextField, 'Bank of Baroda'), findsOneWidget);
    await open(tester, const AccountFormScreen(key: ValueKey<int>(2), type: AccountType.wallet));
    await tester.enterText(field('Wallet provider'), 'baro');
    await settle(tester);
    expect(find.text('Bank of Baroda'), findsNothing, reason: 'a bank is not a wallet');
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('a wallet found by search takes its name, and leaving without saving keeps nothing', (WidgetTester tester) async {
    await open(tester, const AccountFormScreen(type: AccountType.wallet));
    await logo(tester);
    await tester.enterText(find.byType(TextField).last, 'bob');
    await settle(tester);
    await tap(tester, 'Search more logos');
    await tap(tester, 'bob World');
    expect(find.widgetWithText(TextField, 'bob World'), findsOneWidget);
    expect(files(), 1);
    await tester.tap(find.byIcon(LucideIcons.arrowLeft));
    await settle(tester);
    expect(files(), 0);
    await tester.runAsync(() async => expect(await BankLogosRepository(db).watch().first, isEmpty));
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('another logo replaces the first, and no image removes it', (WidgetTester tester) async {
    late Account a;
    await tester.runAsync(() async {
      final AccountsRepository r = AccountsRepository(db);
      a = (await r.byId(await r.add(AccountsCompanion.insert(
          name: 'Mine', type: AccountType.wallet, institution: const Value<String>('MobiKwik')))))!;
    });
    for (int i = 0; i < 2; i++) {
      await open(tester, AccountFormScreen(existing: a));
      await logo(tester);
      await tap(tester, 'Search more logos');
      await tap(tester, 'bob World');
      await tap(tester, 'Save changes');
      expect(files(), 1);
    }
    await open(tester, AccountFormScreen(existing: a));
    await logo(tester);
    await tester.enterText(find.byType(TextField).last, '');
    await settle(tester);
    await tap(tester, 'Automatic');
    await tap(tester, 'Save changes');
    expect(files(), 0);
    await tester.runAsync(() async => expect(await BankLogosRepository(db).watch().first, isEmpty));
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('a known bank is recognised while typing, and can still be given another logo', (WidgetTester tester) async {
    String? shown() => tester.widgetList<BrandLogo>(find.byType(BrandLogo)).map((BrandLogo b) => b.brand?.id).nonNulls.firstOrNull;
    await open(tester, const AccountFormScreen());
    expect(shown(), isNull);
    await tester.enterText(field('Bank'), 'ax');
    await settle(tester);
    await tap(tester, 'Axis Bank');
    expect(find.widgetWithText(TextField, 'Axis Bank'), findsOneWidget);
    expect(shown(), 'axis');
    await logo(tester);
    await tap(tester, 'Search more logos');
    await tap(tester, 'bob World');
    expect(find.widgetWithText(TextField, 'Axis Bank'), findsOneWidget);
    await tap(tester, 'Add account');
    late Account a;
    await tester.runAsync(() async => a = await db.select(db.accounts).getSingle());
    expect(a.institution, 'Axis Bank');
    await open(tester, AccountLogo(a));
    expect(find.byType(LogoImage), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });
}
