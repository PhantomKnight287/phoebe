import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/home_widgets/widget_data.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/data/repositories/budgets_repository.dart';
import 'package:phoebe/data/repositories/funds_repository.dart';
import 'package:phoebe/data/repositories/settings_repository.dart';
import 'package:phoebe/data/repositories/transactions_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/spend/counts_in.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/features/accounts/account_form_screen.dart';
import 'package:phoebe/features/accounts/accounts_screen.dart';
import 'package:phoebe/features/debug_inbox/debug_inbox_screen.dart';
import 'package:phoebe/features/funds/fund_form_screen.dart';
import 'package:phoebe/features/home/home_screen.dart';
import 'package:phoebe/features/insights/insights_screen.dart';
import 'package:phoebe/features/review/review_screen.dart';
import 'package:phoebe/features/settings/settings_screen.dart';
import 'package:phoebe/features/transactions/activity_screen.dart';
import 'package:phoebe/features/transactions/add_transaction_screen.dart';
import 'package:phoebe/features/transactions/day_screen.dart';
import 'package:phoebe/features/transactions/txn_detail_screen.dart';
import 'package:phoebe/features/transactions/txn_list_page.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/showcase.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/privacy.dart';
import 'package:phoebe/ui/widgets/raised.dart';

void main() {
  late PhoebeDatabase db;
  late PrivacyController privacy;
  late int acc, shop, unknown;
  final int now = fromIst(2026, 12, 25, 18);

  setUp(() => Showcase.on.value = false);
  tearDown(() => Showcase.on.value = false);

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 8; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  /// Every amount here has the digits 7391 in it, however it is written.
  Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
        db = PhoebeDatabase(NativeDatabase.memory());
        acc = await AccountsRepository(db).add(AccountsCompanion.insert(
            name: 'Regalia', type: AccountType.creditCard, openingBalancePaise: const Value<int>(739100), creditLimitPaise: const Value<int?>(73910000)));
        final int food = (await db.select(db.categories).get()).firstWhere((Category c) => c.name == 'Groceries').id;
        Future<int> put(String who, int paise, int at, {TxnKind kind = TxnKind.expense, int? cat, String note = ''}) =>
            db.into(db.transactions).insert(TransactionsCompanion.insert(
                accountId: acc, direction: kind == TxnKind.income ? TxnDirection.credit : TxnDirection.debit, amountPaise: paise,
                occurredAt: at, kind: kind, merchantRaw: Value<String>(who), categoryId: Value<int?>(cat), note: Value<String>(note),
                createdAt: 1, updatedAt: 1));
        shop = await put('BLINKIT', 739100, now - 3600000, cat: food, note: 'USD 73.91 at ₹7,391.00, market rate');
        unknown = await put('WHO KNOWS', 73910, now - 7200000);
        await put('Salary', 7391000, now - dayMs, kind: TxnKind.income);
        await TransactionsRepository(db).setCountsIn(shop, const CountsIn(MonthRange(2026, 12), months: 2));
        final int ev = await db.into(db.rawEvents).insert(RawEventsCompanion.insert(
            source: RawSource.sms, receivedAt: now, body: 'Rs.7,391 spent. USD 73.91. Avl Lmt 7391.00', contentHash: 'h',
            status: const Value<RawStatus>(RawStatus.failed)));
        await db.into(db.transactionSources).insert(TransactionSourcesCompanion.insert(transactionId: shop, rawEventId: ev));
        await BudgetsRepository(db).set(null, 739100);
        await FundsRepository(db, now: () => now).save(
            name: 'Trip', icon: 'plane', colorToken: 'teal', targetPaise: 739100, spendMode: SpendMode.ask);
      });

  Future<void> open(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1080, 7000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    privacy = PrivacyController()..reveal();
    await tester.pumpWidget(ProviderScope(
      key: UniqueKey(),
      overrides: [databaseProvider.overrideWithValue(db), clockProvider.overrideWithValue(() => now)],
      child: PrivacyScope(
        controller: privacy,
        child: MaterialApp(
          theme: buildPhoebeTheme(),
          builder: (BuildContext c, Widget? w) => ShowcaseScope(child: w!),
          home: Scaffold(body: page),
        ),
      ),
    ));
    await settle(tester);
  }

  /// Everything drawn or read out that gives an amount away.
  List<String> leaks(WidgetTester tester) {
    final List<String> all = <String>[
      for (final RenderParagraph p in tester.allRenderObjects.whereType<RenderParagraph>()) p.text.toPlainText(),
      for (final RenderEditable p in tester.allRenderObjects.whereType<RenderEditable>()) p.text?.toPlainText() ?? '',
    ];
    void read(SemanticsNode n) {
      all.addAll(<String>[n.label, n.value, n.hint]);
      n.visitChildren((SemanticsNode c) {
        read(c);
        return true;
      });
    }

    read(tester.binding.rootPipelineOwner.semanticsOwner?.rootSemanticsNode ?? tester.getSemantics(find.byType(MaterialApp)));
    return all.where((String s) => s.replaceAll(RegExp(r'[,.\s]'), '').contains('739') || RegExp(r'₹\s*-?\d').hasMatch(s)).toList();
  }

  testWidgets('no screen shows an amount in showcase mode, not even after unlocking', (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await seed(tester);
    late Account account;
    late TxnView view;
    late Fund fund;
    await tester.runAsync(() async {
      account = (await AccountsRepository(db).byId(acc))!;
      view = (await TransactionsRepository(db).watchOne(shop).first)!;
      fund = await db.select(db.funds).getSingle();
    });
    final Map<String, Widget> screens = <String, Widget>{
      'Home': HomeScreen(onOpenTab: (_) {}),
      'Activity': const ActivityScreen(),
      'Insights': const InsightsScreen(),
      'Accounts': const AccountsScreen(),
      'Income': const IncomeScreen(),
      'Day': DayScreen(day: istStartOfDay(now)),
      'Account': AccountScreen(accountId: acc),
      'Review': const ReviewScreen(),
      'Payment': TxnDetailScreen(txnId: shop),
      'Unknown payment': TxnDetailScreen(txnId: unknown),
      'Edit payment': AddTransactionScreen(existing: view),
      'Edit account': AccountFormScreen(existing: account),
      'Edit fund': FundFormScreen(existing: fund),
      'Debug inbox': const DebugInboxScreen(),
    };
    for (final MapEntry<String, Widget> s in screens.entries) {
      Showcase.on.value = false;
      await open(tester, s.value);
      expect(leaks(tester), isNotEmpty, reason: '${s.key} must show amounts normally, or this proves nothing');
      Showcase.on.value = true;
      await settle(tester);
      expect(leaks(tester), isEmpty, reason: s.key);
      Showcase.on.value = false;
      await settle(tester);
      expect(leaks(tester), isNotEmpty, reason: '${s.key} comes back');
    }
    Showcase.on.value = true;
    await open(tester, const AccountsScreen());
    await tester.tap(find.text('Funds'));
    await settle(tester);
    expect(leaks(tester), isEmpty, reason: 'Funds');
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
    handle.dispose();
  });

  testWidgets('saving a form in showcase mode keeps the real amounts', (WidgetTester tester) async {
    await seed(tester);
    late Account a;
    await tester.runAsync(() async => a = (await AccountsRepository(db).byId(acc))!);
    Showcase.on.value = true;
    await open(tester, AccountFormScreen(existing: a));
    await tester.tap(find.text('Save changes'));
    await settle(tester);
    await tester.runAsync(() async => expect(await AccountsRepository(db).byId(acc), a));
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('what is typed during a demo can be seen', (WidgetTester tester) async {
    await seed(tester);
    Showcase.on.value = true;
    await open(tester, const AccountFormScreen());
    await tester.enterText(find.byType(TextField).last, '12345');
    await settle(tester);
    expect(find.text('12,345'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('the switch is remembered, and the home screen widgets follow', (WidgetTester tester) async {
    await seed(tester);
    await open(tester, const SettingsScreen());
    await tester.tap(find.descendant(
        of: find.ancestor(of: find.text('Showcase mode'), matching: find.byType(RaisedCard)), matching: find.byType(Switch)));
    await settle(tester);
    expect(Showcase.on.value, isTrue);
    await tester.runAsync(() async {
      expect(await SettingsRepository(db).getBool(SettingsRepository.showcaseKey), isTrue);
      final Map<String, Object?> d = await widgetData(db, now: now, colour: (_) => 0);
      expect('${<String, Object?>{...d}..remove('days')}'.replaceAll(RegExp('[,.]'), ''), isNot(contains('739')));
      expect((d['spent'], d['week']), ('₹•••••', '₹•••••'));
    });
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('a note with an amount in it does not open', (WidgetTester tester) async {
    await seed(tester);
    Showcase.on.value = true;
    await open(tester, TxnDetailScreen(txnId: shop));
    await tester.tap(find.textContaining('market rate'));
    await settle(tester);
    expect(find.byType(TextField), findsNothing);
    Showcase.on.value = false;
    await settle(tester);
    await tester.tap(find.textContaining('market rate'));
    await settle(tester);
    expect(find.byType(TextField), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });
}
