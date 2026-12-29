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
import 'package:phoebe/data/repositories/categories_repository.dart';
import 'package:phoebe/data/repositories/transactions_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/features/categories/category_form_screen.dart';
import 'package:phoebe/features/common/category_icon.dart';
import 'package:phoebe/features/common/txn_format.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/icons.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/privacy.dart';

final List<int> pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');

void main() {
  late PhoebeDatabase db;
  late Directory tmp;
  final List<Uri> asked = <Uri>[];

  setUp(() {
    db = PhoebeDatabase(NativeDatabase.memory());
    tmp = Directory.systemTemp.createTempSync('phoebe_cat');
    asked.clear();
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 12; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> open(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1080, 4200);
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
            return (200, '{"results":[{"trackName":"Pet World","artworkUrl512":"https://is1-ssl.mzstatic.com/t/512x512bb.jpg"}]}');
          },
          download: (Uri u) async => pixel,
        )),
      ],
      child: PrivacyScope(
        controller: PrivacyController(),
        child: MaterialApp(
          theme: buildPhoebeTheme(),
          home: Builder(
            builder: (BuildContext c) => TextButton(
                onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => Scaffold(body: page))),
                child: const Text('open')),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, String s) async {
    await tester.ensureVisible(find.text(s).last);
    await tester.tap(find.text(s).last);
    await settle(tester);
  }

  Future<void> search(WidgetTester tester) async {
    await tap(tester, find.text('Photo or app logo').evaluate().isEmpty ? 'Change picture' : 'Photo or app logo');
    await tester.enterText(find.byType(TextField).last, 'pet world');
    await settle(tester);
    expect(asked, isEmpty, reason: 'nothing is sent before search is pressed');
    await tap(tester, 'Search more logos');
    await tap(tester, 'Pet World');
    asked.clear();
  }

  Future<Category> pets(WidgetTester tester) async {
    late Category c;
    await tester.runAsync(() async => c = (await CategoriesRepository(db).all()).firstWhere((Category c) => c.name == 'Pets'));
    return c;
  }

  List<String> files() => <String>[for (final File f in tmp.listSync(recursive: true).whereType<File>()) f.uri.pathSegments.last];

  testWidgets('a category gets an app logo, shown with its payments, and its icon back', (WidgetTester tester) async {
    await open(tester, const CategoryFormScreen());
    await tester.enterText(find.byType(TextField).first, 'Pets');
    await search(tester);
    await search(tester);
    expect(files(), hasLength(1), reason: 'the first pick was never saved');
    await tap(tester, 'Add category');
    Category c = await pets(tester);
    expect(c.image, 'photo:${files().single}');
    expect(c.icon, 'tag', reason: 'the icon is kept');

    // On a payment to a shop Phoebe has no logo for.
    late TxnView v;
    await tester.runAsync(() async {
      final int a = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank));
      final int id = await db.into(db.transactions).insert(TransactionsCompanion.insert(
          accountId: a, direction: TxnDirection.debit, amountPaise: 100, occurredAt: 1, kind: TxnKind.expense,
          merchantRaw: const Value<String>('Sharma Pets'), categoryId: Value<int?>(c.id), createdAt: 1, updatedAt: 1));
      v = (await TransactionsRepository(db).watchOne(id).first)!;
    });
    await open(tester, TxnRowFor(v));
    expect(find.descendant(of: find.byType(CategoryIcon), matching: find.byType(ClipOval)), findsOneWidget);

    await open(tester, CategoryFormScreen(existing: c));
    await tester.tap(find.bySemanticsLabel('dog'));
    await settle(tester);
    expect(files(), hasLength(1), reason: 'not saved yet');
    await tap(tester, 'Save changes');
    c = await pets(tester);
    expect((c.icon, c.image, files().length), ('dog', '', 0));
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('leaving without saving keeps the old picture and drops the new', (WidgetTester tester) async {
    await open(tester, const CategoryFormScreen());
    await tester.enterText(find.byType(TextField).first, 'Pets');
    await search(tester);
    await tap(tester, 'Add category');
    final Category c = await pets(tester);
    await open(tester, CategoryFormScreen(existing: c));
    await search(tester);
    expect(files(), hasLength(2));
    await tester.tap(find.byIcon(LucideIcons.arrowLeft));
    await settle(tester);
    expect(<String>['photo:${files().single}'], <String>[(await pets(tester)).image]);
    // Deleting the category deletes its picture.
    await open(tester, CategoryFormScreen(existing: c));
    await tap(tester, 'Delete category');
    await tap(tester, 'Delete');
    expect(files(), isEmpty);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });
}
