import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/logos/logo_store.dart';
import 'package:phoebe/domain/brands.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/brand_logo.dart';

/// One transparent pixel.
final List<int> onePixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');

void main() {
  Future<void> show(WidgetTester tester, LogoStore? store, Brand? brand) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [logoStoreProvider.overrideWithValue(store)],
      child: MaterialApp(
        theme: buildPhoebeTheme(),
        home: Center(child: BrandLogo(brand: brand, fallback: const SizedBox.square(dimension: 36, child: Text('x')))),
      ),
    ));
  }

  testWidgets('the usual icon until the logo is here, at the same size', (WidgetTester tester) async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_logo');
    addTearDown(() => tmp.deleteSync(recursive: true));
    await show(tester, LogoStore(tmp, fetch: (Uri u) async => onePixel), networkBrand(CardNetwork.rupay));
    expect(find.text('x'), findsOneWidget);
    final Size before = tester.getSize(find.byType(BrandLogo));
    // Each file call needs its own turn.
    for (int i = 0; i < 30 && find.text('x').evaluate().isNotEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    expect(find.text('x'), findsNothing);
    expect(find.byType(Image), findsOneWidget);
    expect(tester.getSize(find.byType(BrandLogo)), before);
  });

  testWidgets('no brand or no store: the usual icon', (WidgetTester tester) async {
    await show(tester, null, networkBrand(CardNetwork.visa));
    await tester.pump();
    expect(find.text('x'), findsOneWidget);
    await show(tester, null, null);
    expect(find.text('x'), findsOneWidget);
  });
}
