import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/db/tables.dart';
import 'package:phoebe/data/repositories/funds_repository.dart';
import 'package:phoebe/data/repositories/groups_repository.dart';
import 'package:phoebe/data/repositories/transfers_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/features/accounts/accounts_screen.dart';
import 'package:phoebe/features/funds/funds.dart';
import 'package:phoebe/features/home/home_screen.dart';
import 'package:phoebe/features/review/review_screen.dart';
import 'package:phoebe/features/transactions/txn_detail_screen.dart';
import 'package:phoebe/features/transactions/txn_list_page.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/privacy.dart';

void main() {
  late PhoebeDatabase db;
  late int acc;
  setUp(() => db = PhoebeDatabase(NativeDatabase.memory()));

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<int> spend(String merchant, int paise) => db.into(db.transactions).insert(TransactionsCompanion.insert(
      accountId: acc, direction: TxnDirection.debit, amountPaise: paise, occurredAt: 1000 + paise, kind: TxnKind.expense,
      merchantRaw: Value<String>(merchant), confidence: const Value<int>(0), createdAt: 1, updatedAt: 1));

  Future<void> pump(WidgetTester tester, Widget Function(BuildContext) home, {Size size = const Size(1080, 2400)}) async {
    tester.view.physicalSize = size;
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

  Future<void> seed(WidgetTester tester, Future<void> Function() body) => tester.runAsync(() async {
        acc = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank, last4: const Value<String?>('1270')));
        await body();
      });

  testWidgets('Home shows the review row only while something waits, and it opens the queue', (WidgetTester tester) async {
    await seed(tester, () async {
      await spend('XYZ ENTERPRISES', 24000);
      await spend('OTHER', 100);
    });
    await pump(tester, (_) => HomeScreen(onOpenTab: (_) {}));
    expect(find.text('2 transactions need a category'), findsOneWidget);
    await tester.tap(find.text('2 transactions need a category'));
    await settle(tester);
    expect(find.byType(ReviewScreen), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('Home has no review row when nothing waits', (WidgetTester tester) async {
    await pump(tester, (_) => HomeScreen(onOpenTab: (_) {}));
    expect(find.textContaining('need a category'), findsNothing);
    await teardown(tester);
  });

  testWidgets('one tap on a category settles every transaction of that merchant', (WidgetTester tester) async {
    await seed(tester, () async {
      await spend('XYZ ENTERPRISES', 24000);
      await spend('XYZ ENTERPRISES', 100);
    });
    await pump(tester, (_) => const ReviewScreen());
    expect(find.text('XYZ Enterprises'), findsOneWidget);
    expect(find.textContaining('1 more'), findsOneWidget);
    await tester.tap(find.text('Groceries'));
    await settle(tester);
    expect(find.text('XYZ Enterprises'), findsNothing);
    expect(find.text('Nothing to review.'), findsOneWidget);
    late List<Txn> t;
    await tester.runAsync(() async => t = await db.select(db.transactions).get());
    expect(t.every((Txn x) => x.categoryId != null), isTrue);
    await teardown(tester);
  });

  testWidgets('an account below its reserve waits in Review, amounts hidden, until it is answered', (WidgetTester tester) async {
    await tester.runAsync(() => db.into(db.accounts).insert(AccountsCompanion.insert(
        name: 'Salary', type: AccountType.bank, openingBalancePaise: const Value<int>(500000), reservePaise: const Value<int>(1000000))));
    await pump(tester, (_) => HomeScreen(onOpenTab: (_) {}));
    await tester.tap(find.text('1 thing to review'));
    await settle(tester);
    expect(find.textContaining('is below its reserve'), findsOneWidget);
    expect(find.textContaining('5,000'), findsNothing);
    expect(find.textContaining('10,000'), findsNothing);
    await tester.tap(find.text('Got it'));
    await settle(tester);
    expect(find.text('Nothing to review.'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('Other… offers every category', (WidgetTester tester) async {
    await seed(tester, () => spend('XYZ', 24000));
    await pump(tester, (_) => const ReviewScreen());
    await tester.tap(find.text('Other…'));
    await settle(tester);
    expect(find.text('New category'), findsOneWidget);
    expect(find.text('No category'), findsNothing, reason: 'not an answer here');
    await tester.tap(find.text('Transport'));
    await settle(tester);
    expect(find.text('Nothing to review.'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('opened from a notification, it goes straight to the picker for that transaction', (WidgetTester tester) async {
    late int id;
    await seed(tester, () async => id = await spend('XYZ', 24000));
    await pump(tester, (_) => ReviewScreen(askAbout: id));
    expect(find.text('New category'), findsOneWidget);
    await tester.tap(find.text('Transport'));
    await settle(tester);
    expect(find.text('Nothing to review.'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('a notification already answered opens no picker', (WidgetTester tester) async {
    await pump(tester, (_) => const ReviewScreen(askAbout: 99));
    expect(find.text('New category'), findsNothing);
    await teardown(tester);
  });

  Future<int> put(int account, TxnDirection d, String m, {TxnKind kind = TxnKind.expense, int at = 1000}) =>
      db.into(db.transactions).insert(TransactionsCompanion.insert(
          accountId: account, direction: d, amountPaise: 348900, occurredAt: at, kind: kind,
          merchantRaw: Value<String>(m), confidence: const Value<int>(0), createdAt: 1, updatedAt: 1));

  Future<(int, int)> bill() async {
    final int card = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'Pixel', type: AccountType.creditCard, last4: const Value<String?>('2809')));
    final int o = await put(acc, TxnDirection.debit, 'NETBANKING');
    final int i = await put(card, TxnDirection.credit, '', kind: TxnKind.transfer, at: 1000 + 86400000);
    await TransfersRepository(db, now: () => 1000).apply();
    return (o, i);
  }

  testWidgets('a possible card bill is asked about and linked with one tap', (WidgetTester tester) async {
    await seed(tester, () async => bill());
    await pump(tester, (_) => HomeScreen(onOpenTab: (_) {}));
    await tester.tap(find.text('1 thing to review'));
    await settle(tester);
    expect(find.text('Card bill payment?'), findsOneWidget);
    expect(find.textContaining('₹3,489 from HDFC ••1270'), findsOneWidget);
    await tester.tap(find.text('Yes, link it'));
    await settle(tester);
    expect(find.text('Nothing to review.'), findsOneWidget);
    final List<TransferLink> l = (await tester.runAsync(() => db.select(db.transferLinks).get()))!;
    expect(l.single.matchedBy, MatchedBy.user);
    await teardown(tester);
  });

  testWidgets('"Not a bill" turns into the category question', (WidgetTester tester) async {
    await seed(tester, () async => bill());
    await pump(tester, (_) => const ReviewScreen());
    await tester.tap(find.text('Not a bill'));
    await settle(tester);
    expect(find.text('Card bill payment?'), findsNothing);
    expect(find.text('What was this?'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('the detail sheet shows the other side of a link and can undo it', (WidgetTester tester) async {
    late int id;
    await seed(tester, () async {
      final int other = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'Axis', type: AccountType.bank, last4: const Value<String?>('5555')));
      id = await put(acc, TxnDirection.debit, 'X');
      await put(other, TxnDirection.credit, 'Y', kind: TxnKind.income);
      await TransfersRepository(db, now: () => 1000).apply();
    });
    await pump(tester, (BuildContext c) => Center(child: TextButton(onPressed: () => showTxnDetail(c, id), child: const Text('open'))));
    await tester.tap(find.text('open'));
    await settle(tester);
    expect(find.text('Transfer to'), findsOneWidget);
    expect(find.text('Axis ••5555'), findsOneWidget);
    await tester.ensureVisible(find.text('Not a transfer'));
    await tester.tap(find.text('Not a transfer'));
    await settle(tester);
    expect(find.text('Transfer to'), findsNothing);
    expect(find.text('Expense'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('the kind can be corrected by hand', (WidgetTester tester) async {
    late int id;
    await seed(tester, () async => id = await spend('X', 500));
    await pump(tester, (BuildContext c) => Center(child: TextButton(onPressed: () => showTxnDetail(c, id), child: const Text('open'))));
    await tester.tap(find.text('open'));
    await settle(tester);
    await tester.tap(find.text('Expense'));
    await settle(tester);
    expect(find.text('Income'), findsNothing, reason: 'money that left cannot be income');
    await tester.tap(find.text('Transfer'));
    await settle(tester);
    final Txn t = (await tester.runAsync(() => db.select(db.transactions).getSingle()))!;
    expect((t.kind, t.userEdited), (TxnKind.transfer, true));
    await teardown(tester);
  });

  testWidgets('cards that share a limit are offered and become one card', (WidgetTester tester) async {
    await seed(tester, () async {
      Future<void> card(String l, int spent, int left, int at) async {
        final int c = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'Axis $l', type: AccountType.creditCard, last4: Value<String?>(l)));
        await db.into(db.transactions).insert(TransactionsCompanion.insert(
            accountId: c, direction: TxnDirection.debit, amountPaise: spent, occurredAt: at, kind: TxnKind.expense, merchantRaw: Value<String>('M$l'),
            categoryId: const Value<int?>(1), availableLimitPaise: Value<int?>(left), createdAt: 1, updatedAt: 1));
      }

      await card('6478', 100000, 9900000, 10);
      await card('3101', 250000, 9650000, 20);
    });
    await pump(tester, (_) => const ReviewScreen());
    expect(find.text('Do these cards share a limit?'), findsOneWidget);
    await tester.tap(find.text('Combine'));
    await settle(tester);
    expect(find.text('Nothing to review.'), findsOneWidget);
    await pump(tester, (_) => const AccountsScreen());
    expect(find.textContaining('2 cards'), findsOneWidget);
    await tester.tap(find.text('Shared limit'));
    await settle(tester);
    expect(find.text('••3101'), findsOneWidget);
    expect(find.textContaining('96,500'), findsNothing, reason: 'masked');
    await teardown(tester);
  });

  testWidgets('a transaction shows the SMS it came from, with the balance hidden until unlocked', (WidgetTester tester) async {
    late int id;
    await seed(tester, () async {
      id = await spend('*zp6e@pty', 40000);
      Future<void> sms(String body, int at) async {
        final int ev = await db.into(db.rawEvents).insert(RawEventsCompanion.insert(
            source: RawSource.sms, origin: const Value<String>('JX-HDFCBK-S'), receivedAt: at, body: body, contentHash: body));
        await db.into(db.transactionSources).insert(TransactionSourcesCompanion.insert(transactionId: id, rawEventId: ev));
      }

      await sms('Txn Rs.400.00\nOn HDFC Bank Card 3453\nAt *zp6e@pty', 1000);
      await sms('Rs.400 spent. Avl bal INR 12,345.67', 2000);
    });
    await pump(tester, (_) => TxnDetailScreen(txnId: id));
    expect(find.text('zp6e@pty'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('Avl bal'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Txn Rs.400.00\nOn HDFC Bank Card 3453\nAt *zp6e@pty'), findsOneWidget, reason: 'word for word');
    expect(find.textContaining('SMS from JX-HDFCBK-S'), findsNWidgets(2));
    expect(find.text('Rs.400 spent. Avl bal ₹•••••'), findsOneWidget);
    PrivacyScope.of(tester.element(find.byType(TxnDetailScreen))).reveal();
    await tester.pump();
    expect(find.text('Rs.400 spent. Avl bal INR 12,345.67'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('only the last 30 days ask for attention; older ones wait behind a button', (WidgetTester tester) async {
    await seed(tester, () async {
      await spend('RECENT', 100);
      await spend('ANCIENT', 200);
      await (db.update(db.transactions)..where((Transactions t) => t.merchantRaw.equals('ANCIENT')))
          .write(const TransactionsCompanion(occurredAt: Value<int>(1000 - 31 * 86400000)));
    });
    await pump(tester, (_) => HomeScreen(onOpenTab: (_) {}));
    await tester.tap(find.text('1 transaction needs a category'));
    await settle(tester);
    expect(find.descendant(of: find.byType(ReviewScreen), matching: find.text('Recent')), findsOneWidget);
    expect(find.descendant(of: find.byType(ReviewScreen), matching: find.text('Ancient')), findsNothing);
    await tester.tap(find.text('Show 1 older'));
    await settle(tester);
    expect(find.descendant(of: find.byType(ReviewScreen), matching: find.text('Ancient')), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('a category set not to count says so instead of claiming to be', (WidgetTester tester) async {
    late int id;
    await seed(tester, () async {
      id = await spend('INDMONEY', 200000);
      final Category inv = await (db.select(db.categories)..where((Categories c) => c.name.equals('Investments'))).getSingle();
      await (db.update(db.categories)..where((Categories c) => c.id.equals(inv.id))).write(const CategoriesCompanion(countsAsSpend: Value<bool>(false)));
      await db.update(db.transactions).write(TransactionsCompanion(categoryId: Value<int?>(inv.id)));
    });
    await pump(tester, (_) => TxnDetailScreen(txnId: id));
    expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);
    expect(find.text('Investments is not counted as spending'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('the switch turns an expense into a transfer and back', (WidgetTester tester) async {
    late int id;
    await seed(tester, () async => id = await spend('X', 500));
    await pump(tester, (_) => TxnDetailScreen(txnId: id));
    Future<TxnKind> kind() async => (await tester.runAsync(() => db.select(db.transactions).getSingle()))!.kind;
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(await kind(), TxnKind.transfer);
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(await kind(), TxnKind.expense);
    await teardown(tester);
  });

  testWidgets('the transaction page fits the cover screen at large text', (WidgetTester tester) async {
    late int id;
    await seed(tester, () async => id = await spend('A VERY LONG MERCHANT NAME THAT GOES ON AND ON', 1234567890));
    await pump(tester, (BuildContext c) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.3)), child: TxnDetailScreen(txnId: id)),
        size: const Size(340 * 3, 376 * 3));
    expect(tester.takeException(), isNull);
    await teardown(tester);
  });

  testWidgets('a payee can be renamed from its payment', (WidgetTester tester) async {
    late int id;
    await seed(tester, () async => id = await spend('*5325@hdfcbank', 275000));
    await pump(tester, (_) => TxnDetailScreen(txnId: id));
    await tester.tap(find.text('5325@hdfcbank'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Milk man');
    await tester.tap(find.text('Save name'));
    await settle(tester);
    await settle(tester);
    expect(find.text('Milk man'), findsOneWidget);
    expect(find.text('5325@hdfcbank'), findsOneWidget, reason: "the bank's name stays visible underneath");
    await teardown(tester);
  });

  testWidgets('accounts not used for 90 days fold away; tapping one shows its payments', (WidgetTester tester) async {
    await seed(tester, () async {
      await spend('SHOP', 5000);
      final int old = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'Old Card', type: AccountType.creditCard, last4: const Value<String?>('9977')));
      await db.into(db.transactions).insert(TransactionsCompanion.insert(
          accountId: old, direction: TxnDirection.debit, amountPaise: 1, occurredAt: -91 * 86400000, kind: TxnKind.expense, createdAt: 1, updatedAt: 1));
    });
    await pump(tester, (_) => const AccountsScreen());
    expect(find.text('Old Card ••9977'), findsNothing);
    await tester.tap(find.text('Not used lately (1)'));
    await tester.pump();
    expect(find.text('Old Card ••9977'), findsOneWidget);
    await tester.tap(find.text('HDFC ••1270'));
    await settle(tester);
    expect(find.descendant(of: find.byType(AccountScreen), matching: find.text('Shop')), findsOneWidget);
    expect(find.descendant(of: find.byType(AccountScreen), matching: find.text('••1270')), findsOneWidget, reason: 'which account, in full');
    await teardown(tester);
  });

  testWidgets('funds: make one, fill it, and pay a trip from it through Review', (WidgetTester tester) async {
    late int fund;
    await seed(tester, () async {
      final GroupsRepository g = GroupsRepository(db);
      final Group travel = (await g.watch().first).groups.firstWhere((Group x) => x.name == 'Travel');
      final Category c = (await db.select(db.categories).get()).firstWhere((Category x) => x.name == 'Travel');
      fund = await FundsRepository(db, now: () => 500).save(name: 'Holidays', icon: 'plane', colorToken: 'teal', linkedGroupId: travel.id);
      await FundsRepository(db, now: () => 500).add(fund, 1000000);
      final int t = await spend('INDIGO', 800000);
      await (db.update(db.transactions)..where((Transactions x) => x.id.equals(t))).write(TransactionsCompanion(categoryId: Value<int?>(c.id), confidence: const Value<int>(100)));
    });
    await pump(tester, (_) => const ReviewScreen());
    expect(find.text('Pay from Holidays?'), findsOneWidget);
    await tester.tap(find.text('Yes'));
    await settle(tester);
    await settle(tester);
    expect(find.text('Nothing to review.'), findsOneWidget);
    await pump(tester, (_) => FundScreen(fundId: fund));
    expect(find.textContaining('2,000'), findsNothing, reason: 'hidden until unlocked');
    PrivacyScope.of(tester.element(find.byType(FundScreen))).reveal();
    await tester.pump();
    expect(find.text('₹2,000'), findsNWidgets(2), reason: 'in the fund, and after the last entry');
    expect(find.text('Indigo'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('fits the cover screen', (WidgetTester tester) async {
    await seed(tester, () => spend('A VERY LONG MERCHANT NAME THAT GOES ON AND ON', 123456700));
    await pump(tester, (_) => const ReviewScreen(), size: const Size(340 * 3, 376 * 3));
    expect(tester.takeException(), isNull);
    expect(find.text('Groceries'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('the detail sheet can turn a category into a rule and back', (WidgetTester tester) async {
    late int id;
    await seed(tester, () async {
      id = await spend('XYZ', 24000);
      final Category rent = await (db.select(db.categories)..where((Categories c) => c.name.equals('Rent'))).getSingle();
      await db.update(db.transactions).write(TransactionsCompanion(categoryId: Value<int?>(rent.id)));
    });
    await pump(tester, (BuildContext c) => Center(child: TextButton(onPressed: () => showTxnDetail(c, id), child: const Text('open'))));
    await tester.tap(find.text('open'));
    await settle(tester);
    Future<int> rules() async => (await tester.runAsync(() => db.select(db.merchantRules).get()))!.length;
    await tester.tap(find.text('Always categorise XYZ as Rent'));
    await settle(tester);
    expect(await rules(), 1);
    await tester.tap(find.text('Always categorise XYZ as Rent'));
    await settle(tester);
    expect(await rules(), 0);
    await teardown(tester);
  });
}
