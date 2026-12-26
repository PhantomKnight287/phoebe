import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/features/settings/settings_screen.dart';
import 'package:phoebe/platform/auth.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';

class FakeAuth implements Authenticator {
  FakeAuth(this.ok);
  final bool ok;
  int calls = 0;
  @override
  Future<bool> authenticate(String reason) async {
    calls++;
    return ok;
  }
}

void main() {
  late PhoebeDatabase db;
  setUp(() => db = PhoebeDatabase(NativeDatabase.memory()));

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> run(WidgetTester tester, FakeAuth auth) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => db.into(db.accounts).insert(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank)));
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db), authenticatorProvider.overrideWithValue(auth)],
      child: MaterialApp(theme: buildPhoebeTheme(), home: const SettingsScreen()),
    ));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Erase all data'), 200,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    await tester.ensureVisible(find.text('Erase all data'));
    await tester.pump();
    await tester.tap(find.text('Erase all data'));
    await settle(tester);
    expect(find.text('Erase everything?'), findsOneWidget);
    await tester.tap(find.text('Erase'));
    await settle(tester);
  }

  Future<int> accounts(WidgetTester tester) async {
    late int n;
    await tester.runAsync(() async => n = (await db.select(db.accounts).get()).length);
    return n;
  }

  testWidgets('erasing needs the fingerprint, then empties the data', (WidgetTester tester) async {
    final FakeAuth auth = FakeAuth(true);
    await run(tester, auth);
    expect(auth.calls, 1);
    expect(await accounts(tester), 0);
    expect(find.text('Everything was erased.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a failed fingerprint erases nothing', (WidgetTester tester) async {
    await run(tester, FakeAuth(false));
    expect(await accounts(tester), 1);
    expect(find.text('Not erased: authentication failed.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
