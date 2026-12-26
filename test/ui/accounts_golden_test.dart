import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/data/repositories/credit_lines_repository.dart';
import 'package:phoebe/domain/brands.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/features/accounts/account_form_screen.dart';
import 'package:phoebe/features/accounts/accounts_screen.dart';
import 'package:phoebe/features/accounts/add_account_screen.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/privacy.dart';

/// The phone's width and text size. Without a logo store, so these show the
/// icons that stand in for logos.
void main() {
  testWidgets('account form and accounts list', (WidgetTester tester) async {
    final PhoebeDatabase db = PhoebeDatabase(NativeDatabase.memory());
    Future<void> settle() async {
      for (int i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    Future<void> open(Widget page, double height) async {
      tester.view.physicalSize = Size(360, height);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        key: UniqueKey(),
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 25, 12).millisecondsSinceEpoch),
        ],
        child: PrivacyScope(
          controller: PrivacyController(),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildPhoebeTheme(),
            builder: (BuildContext c, Widget? w) =>
                MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(0.9)), child: w!),
            home: Scaffold(body: page),
          ),
        ),
      ));
      await settle();
    }

    late Account shared;
    await tester.runAsync(() async {
      final AccountsRepository repo = AccountsRepository(db);
      await repo.add(AccountsCompanion.insert(name: 'HDFC Bank A/c 1270', type: AccountType.bank, institution: const Value<String>('HDFC Bank'), last4: const Value<String?>('1270')));
      Future<int> card(String name, String last4, CardNetwork? network) => repo.add(AccountsCompanion.insert(
            name: name,
            type: AccountType.creditCard,
            institution: const Value<String>('HDFC Bank'),
            last4: Value<String?>(last4),
            network: Value<CardNetwork?>(network),
            creditLimitPaise: const Value<int?>(30000000),
            dueDay: const Value<int?>(28),
          ));
      final int a = await card('HDFC Bank Card 9751', '9751', CardNetwork.visa);
      await CreditLinesRepository(db).share(await card('HDFC Bank Card 3453', '3453', CardNetwork.rupay), a);
      await CreditLinesRepository(db).share(await card('Regalia Gold with a long name', '2809', null), a);
      shared = (await repo.byId(a))!;
    });

    await open(const AccountFormScreen(), 900);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/account_form_bank.png'));
    await open(const AddAccountScreen(), 500);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/add_account.png'));
    await open(const DebitCardScreen(), 500);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/debit_card_form.png'));
    await open(const AccountFormScreen(type: AccountType.creditCard), 700);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/account_form_card.png'));
    await open(AccountFormScreen(existing: shared), 1500);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/account_form_shared.png'));
    await open(const AccountsScreen(), 500);
    await tester.tap(find.text('HDFC shared limit'));
    await settle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/accounts_shared_open.png'));
    await tester.pumpWidget(const SizedBox());
    await settle();
  });
}
