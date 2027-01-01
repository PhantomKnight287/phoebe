import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/data/repositories/credit_lines_repository.dart';
import 'package:phoebe/data/repositories/funds_repository.dart';
import 'package:phoebe/data/repositories/transactions_repository.dart';
import 'package:phoebe/domain/brands.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/money.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/features/accounts/accounts_screen.dart';
import 'package:phoebe/features/common/txn_format.dart';
import 'package:phoebe/features/funds/funds.dart';
import 'package:phoebe/features/transactions/txn_list_page.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/theme/tokens.dart';
import 'package:phoebe/ui/widgets/brand_logo.dart';
import 'package:phoebe/ui/widgets/charts.dart';
import 'package:phoebe/ui/widgets/privacy.dart';

void main() {
  late PhoebeDatabase db;
  final PrivacyController privacy = PrivacyController();
  setUp(() => db = PhoebeDatabase(NativeDatabase.memory()));

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> open(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: PrivacyScope(
        controller: privacy,
        child: MaterialApp(theme: buildPhoebeTheme(), home: Scaffold(body: page)),
      ),
    ));
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  Future<int> card(int i, {String name = '', CardNetwork? network}) => AccountsRepository(db).add(AccountsCompanion.insert(
        name: name.isEmpty ? 'HDFC Bank Card 100$i' : name,
        type: AccountType.creditCard,
        institution: const Value<String>('HDFC Bank'),
        last4: Value<String?>('100$i'),
        network: Value<CardNetwork?>(network),
        openingBalancePaise: Value<int>(i * 100000),
      ));

  testWidgets('eight cards on one limit are one row that opens into named cards', (WidgetTester tester) async {
    await tester.runAsync(() async {
      final int first = await card(1, name: 'Regalia');
      await card(2, network: CardNetwork.rupay);
      for (int i = 3; i <= 8; i++) {
        await card(i);
      }
      for (int i = 2; i <= 8; i++) {
        await CreditLinesRepository(db).share(i, first);
      }
    });
    await open(tester, const AccountsScreen());
    expect(find.text('HDFC shared limit'), findsOneWidget);
    expect(find.textContaining('8 cards'), findsOneWidget);
    expect(find.text('Regalia'), findsNothing);
    expect(find.text(formatRupees(3600000)), findsNothing, reason: 'owed is private');

    await tester.tap(find.text('HDFC shared limit'));
    await settle(tester);
    expect(find.text('Regalia'), findsOneWidget);
    expect(find.text('RuPay card'), findsOneWidget);
    expect(find.text('Credit card'), findsNWidgets(6));
    expect(find.text('••1002'), findsOneWidget);
    expect(find.text(formatRupees(200000)), findsNothing, reason: 'owed is private');

    await tester.tap(find.text('HDFC shared limit'));
    await settle(tester);
    expect(find.text('Regalia'), findsNothing);

    await tester.tap(find.text('HDFC shared limit'));
    await settle(tester);
    await tester.tap(find.text('RuPay card'));
    await settle(tester);
    expect(find.byType(TxnListPage), findsOneWidget);
    expect(find.text('••1002'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a reserve is left out of usable and free money, and is private', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await AccountsRepository(db).add(AccountsCompanion.insert(
          name: 'Salary', type: AccountType.bank, openingBalancePaise: const Value<int>(5000000), reservePaise: const Value<int>(1000000)));
      final FundsRepository funds = FundsRepository(db);
      await funds.add(await funds.save(name: 'Trip', icon: 'plane', colorToken: 'teal'), 1500000);
    });
    await open(tester, const AccountsScreen());
    expect(find.text(' usable'), findsOneWidget);
    expect(find.text(formatRupees(4000000)), findsNothing);
    addTearDown(privacy.mask);
    privacy.reveal();
    await settle(tester);
    expect(find.text(formatRupees(5000000)), findsOneWidget);
    expect(find.text(formatRupees(4000000)), findsOneWidget);

    await tester.tap(find.text('Funds'));
    await settle(tester);
    expect(find.text('Money you can use'), findsOneWidget);
    expect(find.text(' reserved in your accounts'), findsOneWidget);
    expect(find.text(formatRupees(1000000)), findsOneWidget);
    expect(find.text(formatRupees(2500000)), findsOneWidget, reason: 'free: 50,000 less 10,000 reserved and 15,000 set aside');

    await tester.tap(find.text('Set money aside'));
    await settle(tester);
    expect(find.text(formatRupees(2500000)), findsOneWidget, reason: 'still free');
    privacy.mask(); // Stops its timer.
    await close(tester);
  });

  testWidgets('below its reserve the usable amount is in caution; funds beyond what is usable say so', (WidgetTester tester) async {
    late int fund;
    late FundsRepository funds;
    await tester.runAsync(() async {
      final AccountsRepository accounts = AccountsRepository(db);
      await accounts.add(AccountsCompanion.insert(
          name: 'Short', type: AccountType.bank, openingBalancePaise: const Value<int>(500000), reservePaise: const Value<int>(1000000)));
      await accounts.add(AccountsCompanion.insert(
          name: 'Exact', type: AccountType.bank, openingBalancePaise: const Value<int>(300000), reservePaise: const Value<int>(300000)));
      funds = FundsRepository(db);
      fund = await funds.save(name: 'Trip', icon: 'plane', colorToken: 'teal');
      await funds.add(fund, 100);
    });
    addTearDown(privacy.mask);
    privacy.reveal();
    await open(tester, const AccountsScreen());
    final Color caution = tester.element(find.byType(AccountsScreen)).tokens.caution;
    expect(tester.widgetList<Text>(find.text(formatRupees(0))).where((Text w) => w.style?.color == caution), hasLength(1));

    await tester.tap(find.text('Funds'));
    await settle(tester);
    expect(find.text('You have set aside more than you can use.'), findsOneWidget);
    await tester.runAsync(() => funds.takeOut(fund, 100));
    await settle(tester);
    expect(find.textContaining('You have set aside more'), findsNothing);
    privacy.mask();
    await close(tester);
  });

  testWidgets('a paid bill is not shown as due', (WidgetTester tester) async {
    final int now = DateTime.now().millisecondsSinceEpoch;
    final int dueAt = istStartOfDay(now) + 3 * dayMs;
    late int c;
    await tester.runAsync(() async {
      c = await card(1, name: 'Regalia');
      await db.update(db.accounts).write(AccountsCompanion(dueDay: Value<int?>(istWall(dueAt).day)));
      final int raw = await db.into(db.rawEvents).insert(RawEventsCompanion.insert(source: RawSource.sms, receivedAt: 1, body: '', contentHash: 'b'));
      await db.into(db.owedMarks).insert(OwedMarksCompanion.insert(
          accountId: c, rawEventId: Value<int?>(raw), at: now - 10 * dayMs, owedPaise: 100000, dueAt: Value<int?>(dueAt)));
    });
    await open(tester, const AccountsScreen());
    expect(find.text(' · due in 3 days'), findsOneWidget);
    await tester.runAsync(() => db.into(db.transactions).insert(TransactionsCompanion.insert(
        accountId: c, direction: TxnDirection.credit, amountPaise: 100000, occurredAt: now - 1000, kind: TxnKind.transfer, createdAt: 1, updatedAt: 1)));
    await settle(tester);
    expect(find.textContaining('due in'), findsNothing);
    expect(find.text(' · bill paid'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a fund row shows its target as a thin bar, gone once reached', (WidgetTester tester) async {
    late int fund;
    late FundsRepository funds;
    await tester.runAsync(() async {
      funds = FundsRepository(db);
      fund = await funds.save(name: 'Trip', icon: 'plane', colorToken: 'teal', targetPaise: 1000);
      await funds.add(fund, 400);
    });
    await open(tester, const AccountsScreen());
    await tester.tap(find.text('Funds'));
    await settle(tester);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.widget<ProgressBar>(find.byType(ProgressBar)).fraction, 0.4);
    await tester.runAsync(() => funds.add(fund, 600));
    await settle(tester);
    expect(find.text('Target reached'), findsOneWidget);
    expect(find.byType(ProgressBar), findsNothing);
    await close(tester);
  });

  testWidgets("a fund's own page shows its progress, what can be set, and what each entry left", (WidgetTester tester) async {
    late int fund;
    late FundsRepository funds;
    await tester.runAsync(() async {
      funds = FundsRepository(db);
      fund = await funds.save(name: 'Trip', icon: 'plane', colorToken: 'teal', targetPaise: 100000);
      await funds.add(fund, 100000);
    });
    addTearDown(privacy.mask);
    privacy.reveal();
    await open(tester, FundScreen(fundId: fund));
    double level() => tester.widget<ProgressBar>(find.byType(ProgressBar)).fraction;
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(level(), 1);
    expect(find.text('Target reached'), findsOneWidget);
    expect(find.text('Set a date'), findsNothing, reason: 'nothing left to reach');
    expect(find.text('Link a group'), findsOneWidget);
    expect(find.text('Balance '), findsNothing, reason: 'one entry: it is the balance');

    // One at a time: the page reads the database after each.
    await tester.runAsync(() => funds.takeOut(fund, 40000));
    await settle(tester);
    await tester.runAsync(() => funds.add(fund, 1000));
    await settle(tester);
    expect(level(), closeTo(0.61, 0.001));
    expect(find.text(' to go'), findsOneWidget);
    expect(find.text('Set a date'), findsOneWidget);
    expect(find.text('Balance '), findsNWidgets(3));
    expect(find.text(formatRupees(60000)), findsOneWidget, reason: 'left after taking out');
    privacy.mask();
    await close(tester);
  });

  testWidgets('a card on its own opens straight away', (WidgetTester tester) async {
    await tester.runAsync(() => card(1, name: 'Regalia'));
    await open(tester, const AccountsScreen());
    await tester.tap(find.text('Regalia ••1001'));
    await settle(tester);
    expect(find.byType(TxnListPage), findsOneWidget);
    await close(tester);
  });

  testWidgets('a known shop asks for its logo; others and transfers do not', (WidgetTester tester) async {
    late List<TxnView> rows;
    await tester.runAsync(() async {
      final int a = await card(1);
      Future<void> pay(String who, TxnKind kind) => db.into(db.transactions).insert(TransactionsCompanion.insert(
          accountId: a, direction: TxnDirection.debit, amountPaise: 100, occurredAt: 1, kind: kind,
          merchantRaw: Value<String>(who), createdAt: 1, updatedAt: 1));
      await pay('BLINKIT', TxnKind.expense);
      await pay('Sharma Stores', TxnKind.expense);
      await pay('BLINKIT', TxnKind.transfer);
      rows = await ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]).read(transactionsRepositoryProvider).watch().first;
    });
    await open(tester, Column(children: <Widget>[for (final TxnView v in rows.reversed) TxnRowFor(v)]));
    expect(tester.widgetList<BrandLogo>(find.byType(BrandLogo)).map((BrandLogo b) => b.brand?.id), <String?>['blinkit', null, null]);
    await close(tester);
  });
}
