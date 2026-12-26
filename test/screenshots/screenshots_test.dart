import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/logos/logo_store.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/data/repositories/budgets_repository.dart';
import 'package:phoebe/data/repositories/funds_repository.dart';
import 'package:phoebe/data/repositories/transit_repository.dart';
import 'package:phoebe/domain/brands.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/domain/transit/one_pune.dart';
import 'package:phoebe/features/accounts/add_account_screen.dart';
import 'package:phoebe/features/shell/app_shell.dart';
import 'package:phoebe/features/transactions/add_transaction_screen.dart';
import 'package:phoebe/features/transactions/txn_detail_screen.dart';
import 'package:phoebe/features/transactions/txn_list_page.dart';
import 'package:phoebe/platform/card_reader.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/privacy.dart';

/// Draws the README's screenshots: the real screens, with the data of someone
/// who does not exist. Never use a phone's own screens there.
///
///     SCREENSHOTS=1 flutter test test/screenshots
///
/// Needs a network, for the shops' logos.
void main() {
  final bool wanted = Platform.environment['SCREENSHOTS'] != null;
  final int now = fromIst(2026, 11, 18, 20, 12);

  testWidgets('README screenshots', skip: !wanted, (WidgetTester tester) async {
    HttpOverrides.global = null; // The real network, for logos only.
    final Directory logos = Directory.systemTemp.createTempSync('phoebe_shots');
    addTearDown(() => logos.deleteSync(recursive: true));
    final LogoStore store = LogoStore(logos);
    final PhoebeDatabase db = PhoebeDatabase(NativeDatabase.memory());
    final GlobalKey frame = GlobalKey();
    tester.view.physicalSize = const Size(900, 1950);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    Future<void> settle([int rounds = 10]) async {
      for (int i = 0; i < rounds; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    late _Demo demo;
    await tester.runAsync(() async => demo = await _Demo.fill(db, now));

    Future<void> open(Widget page, {bool revealed = false}) async {
      final PrivacyController privacy = PrivacyController();
      if (revealed) privacy.reveal();
      await tester.pumpWidget(ProviderScope(
        key: UniqueKey(),
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => now),
          logoStoreProvider.overrideWithValue(store),
          cardReaderProvider.overrideWithValue(_Nfc()),
        ],
        child: PrivacyScope(
          controller: privacy,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildPhoebeTheme(),
            builder: (BuildContext c, Widget? w) => MediaQuery(
              data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(0.95), padding: const EdgeInsets.only(top: 12)),
              child: RepaintBoundary(key: frame, child: w!),
            ),
            home: page,
          ),
        ),
      ));
      await settle(18);
    }

    Future<void> shoot(String name) async {
      await tester.runAsync(() async {
        final ui.Image shot = await (frame.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 2.5);
        final ui.PictureRecorder r = ui.PictureRecorder();
        final Size size = Size(shot.width.toDouble(), shot.height.toDouble());
        Canvas(r)
          ..clipRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(64)))
          ..drawImage(shot, Offset.zero, Paint());
        final ui.Image out = await r.endRecording().toImage(shot.width, shot.height);
        final bytes = await out.toByteData(format: ui.ImageByteFormat.png);
        File('docs/screenshots/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    Future<void> tab(String name) async {
      await tester.tap(find.text(name).last);
      await settle();
    }

    // Once around first: logos are downloaded when they are first seen.
    await open(const AppShell(), revealed: true);
    for (final String t in <String>['Activity', 'Insights', 'Accounts']) {
      await tab(t);
      await settle(20);
    }
    await open(const AppShell(), revealed: true);
    await shoot('home');
    await tab('Activity');
    await shoot('activity');
    await tab('Insights');
    await shoot('insights');
    await tab('Accounts');
    await shoot('accounts');
    await tester.tap(find.text('Funds'));
    await settle();
    await shoot('funds');
    await open(const AppShell());
    await tab('Accounts');
    await shoot('private');
    await open(AccountScreen(accountId: demo.metro), revealed: true);
    await shoot('metro');
    await open(TxnDetailScreen(txnId: demo.payment), revealed: true);
    await shoot('payment');
    await open(const AddAccountScreen());
    await shoot('add-account');
    await open(const AddTransactionScreen());
    for (final String d in <String>['4', '5', '0']) {
      await tester.tap(find.text(d).last);
      await settle(2);
    }
    await settle();
    await shoot('add');
    await tester.pumpWidget(const SizedBox());
    await settle(2);
  });
}

class _Nfc extends CardReader {
  @override
  Future<NfcState> start() async => NfcState.ready;
  @override
  Future<void> stop() async {}
}

/// Half a year of an invented life in Pune.
class _Demo {
  _Demo(this.metro, this.payment);
  final int metro;
  final int payment;

  static Future<_Demo> fill(PhoebeDatabase db, int now) async {
    final AccountsRepository accounts = AccountsRepository(db);
    final Map<String?, int> cat = <String?, int>{for (final Category c in await db.select(db.categories).get()) c.seedKey: c.id};
    final int bank = await accounts.add(AccountsCompanion.insert(
        name: 'Salary', type: AccountType.bank, institution: const Value<String>('ICICI Bank'), last4: const Value<String?>('4410'), openingBalancePaise: const Value<int>(9200000)));
    final int savings = await accounts.add(AccountsCompanion.insert(
        name: 'Savings', type: AccountType.bank, institution: const Value<String>('HDFC Bank'), last4: const Value<String?>('0072'), openingBalancePaise: const Value<int>(21500000)));
    final int card = await accounts.add(AccountsCompanion.insert(
        name: 'Regalia', type: AccountType.creditCard, institution: const Value<String>('HDFC Bank'), last4: const Value<String?>('8120'),
        network: const Value<CardNetwork?>(CardNetwork.visa), creditLimitPaise: const Value<int?>(20000000), dueDay: const Value<int?>(3)));
    final int rupay = await accounts.add(AccountsCompanion.insert(
        name: 'Ace', type: AccountType.creditCard, institution: const Value<String>('Axis Bank'), last4: const Value<String?>('5533'),
        network: const Value<CardNetwork?>(CardNetwork.rupay), creditLimitPaise: const Value<int?>(8000000), dueDay: const Value<int?>(22)));

    int at(int back, int h, int m) => istStartOfDay(now) - back * dayMs + (h * 60 + m) * 60000;
    Future<int> put(int account, String who, int rupees, int when, String category, {int paise = 0, TxnKind kind = TxnKind.expense, String note = ''}) =>
        db.into(db.transactions).insert(TransactionsCompanion.insert(
              accountId: account,
              direction: kind == TxnKind.income ? TxnDirection.credit : TxnDirection.debit,
              amountPaise: rupees * 100 + paise,
              occurredAt: when,
              kind: kind,
              merchantRaw: Value<String>(who),
              categoryId: Value<int?>(cat[category]),
              note: Value<String>(note),
              createdAt: 1,
              updatedAt: 1,
            ));

    final int payment = await put(card, 'Zomato', 486, at(0, 19, 40), 'Food & Dining', note: 'Biryani with Tara');
    final int sms = await db.into(db.rawEvents).insert(RawEventsCompanion.insert(
          source: RawSource.sms,
          origin: const Value<String>('VM-HDFCBK-S'),
          receivedAt: at(0, 19, 40),
          body: 'Spent Rs.486 On HDFC Bank Card 8120 At Zomato On 2026-11-18:19:40:12.Not You? '
              'To Block+Reissue Call 18002586161/SMS BLOCK CC 8120 to 7308080808',
          contentHash: 'demo',
          status: const Value<RawStatus>(RawStatus.parsed),
          parserId: const Value<String?>('sms.hdfc.credit_card_spent.v1'),
        ));
    await db.into(db.transactionSources).insert(TransactionSourcesCompanion.insert(transactionId: payment, rawEventId: sms));
    await put(rupay, 'Blinkit', 342, at(0, 13, 5), 'Groceries');
    await put(bank, 'Uber', 214, at(0, 9, 20), 'Transport');
    await put(card, 'Amazon', 1899, at(1, 21, 15), 'Shopping');
    await put(rupay, 'Swiggy', 268, at(1, 14, 2), 'Food & Dining');
    await put(card, 'Netflix', 649, at(2, 6, 30), 'Subscriptions');
    await put(bank, 'Airtel', 589, at(2, 11, 0), 'Mobile & Internet');
    await put(rupay, 'BigBasket', 1376, at(3, 18, 25), 'Groceries');
    await put(card, 'BookMyShow', 780, at(4, 17, 45), 'Entertainment');
    await put(rupay, 'KFC', 455, at(4, 20, 30), 'Food & Dining');
    await put(card, 'Decathlon', 2499, at(5, 16, 10), 'Shopping');
    await put(bank, 'Apollo Pharmacy', 312, at(6, 10, 40), 'Health');
    await put(rupay, 'Zepto', 289, at(7, 22, 5), 'Groceries');
    await put(card, 'IndiGo', 5240, at(8, 12, 0), 'Travel');
    await put(rupay, 'Zomato', 612, at(9, 20, 50), 'Food & Dining');
    await put(bank, 'Uber', 326, at(10, 23, 10), 'Transport');
    await put(bank, 'MSEDCL', 1140, at(12, 9, 0), 'Electricity');
    await put(rupay, 'Blinkit', 517, at(13, 19, 0), 'Groceries');
    await put(bank, 'Rent', 22000, at(16, 10, 0), 'Rent');
    await put(bank, 'Salary', 96000, at(17, 9, 0), 'Income', kind: TxnKind.income);
    // Earlier days, enough for the bars; the same every time.
    const List<(String, String, int)> usual = <(String, String, int)>[
      ('Zomato', 'Food & Dining', 420), ('Blinkit', 'Groceries', 380), ('Uber', 'Transport', 240),
      ('Swiggy', 'Food & Dining', 310), ('Amazon', 'Shopping', 1250), ('Zepto', 'Groceries', 265),
    ];
    for (int d = 18; d < 165; d++) {
      final (String who, String c, int about) = usual[d % usual.length];
      await put(d.isEven ? card : rupay, who, about + (d * 37) % 190, at(d, 12 + d % 9, d % 60), c);
      if (d % 30 == 17) await put(bank, 'Rent', 22000, at(d, 10, 0), 'Rent');
      if (d % 30 == 18) await put(bank, 'Salary', 96000, at(d, 9, 0), 'Income', kind: TxnKind.income);
      if (d % 11 == 0) await put(card, 'IKEA', 1800 + (d * 53) % 2600, at(d, 15, 0), 'Shopping');
    }
    // What the banks last said is owed.
    await accounts.setOwedNow(card, 1864200, at: now);
    await accounts.setOwedNow(rupay, 742500, at: now);

    int left = 41000;
    final List<Ride> rides = <Ride>[];
    for (int d = 6; d >= 0; d--) {
      if (istWall(at(d, 12, 0)).weekday > DateTime.friday) continue;
      for (final (int h, int m) in <(int, int)>[(9, 12 + d), (18, 48 - d)]) {
        left -= 3000;
        rides.add(Ride(at: at(d, h, m), farePaise: 3000, leftPaise: left));
      }
    }
    final int metro = (await TransitRepository(db, now: () => now).tap('6204', rides))!.accountId;

    final BudgetsRepository budgets = BudgetsRepository(db);
    await budgets.set(null, 5500000);
    await budgets.set(cat['Food & Dining'], 600000);
    final FundsRepository funds = FundsRepository(db, now: () => now);
    for (final (String name, String icon, String colour, int target, int saved) in <(String, String, String, int, int)>[
      ('Goa in January', 'plane', 'teal', 4000000, 2600000),
      ('New laptop', 'laptop', 'periwinkle', 9000000, 3150000),
      ('Rainy day', 'piggy-bank', 'sand', 15000000, 8000000),
    ]) {
      final int f = await funds.save(name: name, icon: icon, colorToken: colour, targetPaise: target, spendMode: SpendMode.ask);
      await funds.add(f, saved);
    }
    expect(savings, isPositive);
    return _Demo(metro, payment);
  }
}
