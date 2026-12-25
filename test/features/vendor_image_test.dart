import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/logos/logo_search.dart';
import 'package:phoebe/data/logos/photo_store.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/features/transactions/txn_detail_screen.dart';
import 'package:phoebe/platform/file_picker.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/brand_logo.dart';
import 'package:phoebe/ui/widgets/privacy.dart';

final Uint8List pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');

class _FakePicker implements ImageFilePicker {
  Uint8List? next;
  @override
  Future<Uint8List?> pickImage() async => next;
}

void main() {
  late PhoebeDatabase db;
  late Directory tmp;
  late PhotoStore photos;
  final _FakePicker picker = _FakePicker();
  final List<Uri> asked = <Uri>[];
  int status = 200;
  List<int>? icon = pixel;
  LogoSearch makeSearch() => LogoSearch(
        ask: (Uri u) async {
          asked.add(u);
          return (status, '{"results":[{"trackName":"Taco Bell - Food","artworkUrl512":"https://is1-ssl.mzstatic.com/t/512x512bb.jpg"}]}');
        },
        download: (Uri u) async => icon,
      );
  LogoSearch search = makeSearch();

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 12; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<int> pay(String who) => db.into(db.transactions).insert(TransactionsCompanion.insert(
      accountId: 1, direction: TxnDirection.debit, amountPaise: 100, occurredAt: fromIst(2026, 12, 3),
      kind: TxnKind.expense, merchantRaw: Value<String>(who), createdAt: 1, updatedAt: 1));

  Future<void> open(WidgetTester tester, int id) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      key: UniqueKey(),
      overrides: [
        databaseProvider.overrideWithValue(db),
        photoStoreProvider.overrideWithValue(photos),
        imageFilePickerProvider.overrideWithValue(picker),
        logoSearchProvider.overrideWithValue(search),
      ],
      child: PrivacyScope(
        controller: PrivacyController(),
        child: MaterialApp(theme: buildPhoebeTheme(), home: TxnDetailScreen(txnId: id)),
      ),
    ));
    await settle(tester);
  }

  testWidgets('a chosen logo, a photo, none and automatic, for every payment to that vendor', (WidgetTester tester) async {
    db = PhoebeDatabase(NativeDatabase.memory());
    tmp = Directory.systemTemp.createTempSync('phoebe_photos');
    addTearDown(() => tmp.deleteSync(recursive: true));
    photos = PhotoStore(Directory('${tmp.path}/vendors'));
    late int one, two, nobody;
    await tester.runAsync(() async {
      await AccountsRepository(db).add(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank));
      one = await pay('RSP*SOME TOYS');
      two = await pay('Some Toys Pvt Ltd');
      nobody = await pay('');
    });
    Future<String> logo() async =>
        (await tester.runAsync(() => db.select(db.merchants).get()))!.map((Merchant m) => m.logo).single;
    Future<void> choose(String label) async {
      await tester.tap(find.bySemanticsLabel('Choose image'));
      await settle(tester);
      await tester.tap(find.text(label));
      await settle(tester);
    }

    await open(tester, one);
    await tester.tap(find.bySemanticsLabel('Choose image'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'ham');
    await settle(tester);
    expect(find.text('Blinkit'), findsNothing);
    await tester.tap(find.text('Hamleys'));
    await settle(tester);
    expect(await logo(), 'brand:hamleys');
    await open(tester, two);
    expect(tester.widgetList<BrandLogo>(find.byType(BrandLogo)).map((BrandLogo b) => b.brand?.id), contains('hamleys'));

    picker.next = pixel;
    await choose('Photo');
    expect(await logo(), startsWith('photo:'));
    expect(tmp.listSync(recursive: true).whereType<File>(), hasLength(1));
    expect(find.byType(LogoImage), findsWidgets);
    // Another photo replaces the first; backing out changes nothing.
    await choose('Photo');
    expect(tmp.listSync(recursive: true).whereType<File>(), hasLength(1));
    final String kept = await logo();
    picker.next = null;
    await choose('Photo');
    expect(await logo(), kept);
    picker.next = Uint8List.fromList(<int>[1, 2, 3]);
    await choose('Photo');
    expect(await logo(), kept);
    expect(find.text('That file is not a picture Phoebe can read.'), findsOneWidget);

    await choose('No image');
    expect(await logo(), 'none');
    expect(tmp.listSync(recursive: true).whereType<File>(), isEmpty);
    await choose('Automatic');
    expect(await logo(), '');

    // Typed in by hand: no vendor, but the note names a shop.
    await tester.runAsync(() => db.customStatement("UPDATE transactions SET note = 'KFC with friends' WHERE id = ?", <Object>[nobody]));
    await open(tester, nobody);
    expect(tester.widgetList<BrandLogo>(find.byType(BrandLogo)).map((BrandLogo b) => b.brand?.id), contains('kfc'));
    expect(find.bySemanticsLabel('Choose image'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('a shop that is not built in is searched for only when asked to', (WidgetTester tester) async {
    db = PhoebeDatabase(NativeDatabase.memory());
    tmp = Directory.systemTemp.createTempSync('phoebe_photos');
    addTearDown(() => tmp.deleteSync(recursive: true));
    photos = PhotoStore(Directory('${tmp.path}/vendors'));
    search = makeSearch();
    late int id;
    await tester.runAsync(() async {
      await AccountsRepository(db).add(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank));
      id = await pay('TB FOODS');
    });
    Future<String?> logo() async =>
        (await tester.runAsync(() => db.select(db.merchants).get()))!.map((Merchant m) => m.logo).firstOrNull;
    Future<void> look(String words) async {
      await tester.tap(find.bySemanticsLabel('Choose image'));
      await settle(tester);
      expect(find.text('Search more logos'), findsNothing);
      await tester.enterText(find.byType(TextField), words);
      await settle(tester);
    }

    await open(tester, id);
    await look('taco bell');
    expect(asked, isEmpty, reason: 'typing sends nothing');
    expect(find.text('Sends only these words to Apple.'), findsOneWidget);
    await tester.tap(find.text('Search more logos'));
    await settle(tester);
    expect(asked, hasLength(1));
    // Other words: the old results go.
    await tester.enterText(find.byType(TextField), 'taco');
    await settle(tester);
    expect(find.text('Taco Bell'), findsNothing);
    await tester.enterText(find.byType(TextField), 'taco bell');
    await settle(tester);
    await tester.tap(find.text('Search more logos'));
    await settle(tester);

    icon = null;
    await tester.tap(find.text('Taco Bell'));
    await settle(tester);
    expect(await logo(), isNull);
    expect(find.text('Could not download that logo. Check your connection.'), findsOneWidget);

    icon = pixel;
    await look('taco bell');
    await tester.tap(find.text('Search more logos'));
    await settle(tester);
    await tester.tap(find.text('Taco Bell'));
    await settle(tester);
    expect(await logo(), startsWith('photo:'));
    expect(asked, hasLength(1), reason: 'the answer was remembered');

    status = 429;
    await look('popeyes');
    await tester.tap(find.text('Search more logos'));
    await settle(tester);
    expect(find.text('Too many searches. Try again in 5 minutes.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });
}
