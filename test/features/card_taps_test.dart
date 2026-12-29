import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/transit_repository.dart';
import 'package:phoebe/domain/brands.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/domain/transit/one_pune.dart';
import 'package:phoebe/domain/transit/recharge_fee.dart';
import 'package:phoebe/features/accounts/account_form_screen.dart';
import 'package:phoebe/features/accounts/accounts_screen.dart';
import 'package:phoebe/features/accounts/add_account_screen.dart';
import 'package:phoebe/features/accounts/card_taps.dart';
import 'package:phoebe/features/transactions/txn_list_page.dart';
import 'package:phoebe/platform/card_reader.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/fields.dart';
import 'package:phoebe/ui/widgets/privacy.dart';

import '../helpers/one_pune.dart';

class _Reader extends CardReader {
  final StreamController<ReadCard> c = StreamController<ReadCard>.broadcast();
  @override
  Stream<ReadCard> get taps => c.stream;
  @override
  Future<NfcState> start() async => NfcState.ready;
  @override
  Future<void> stop() async {}
}

void main() {
  late PhoebeDatabase db;
  late _Reader reader;
  final int now = fromIst(2026, 12, 26, 11);
  setUp(() {
    db = PhoebeDatabase(NativeDatabase.memory());
    reader = _Reader();
  });

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> open(WidgetTester tester, Widget page, {Size size = const Size(360, 800)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final GlobalKey<ScaffoldMessengerState> messenger = GlobalKey<ScaffoldMessengerState>();
    await tester.pumpWidget(ProviderScope(
      key: UniqueKey(),
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => now),
        cardReaderProvider.overrideWithValue(reader),
      ],
      child: PrivacyScope(
        controller: PrivacyController(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: messenger,
          theme: buildPhoebeTheme(),
          builder: (BuildContext c, Widget? w) => MediaQuery(
              data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(0.9)),
              child: CardTaps(messenger: messenger, child: w!)),
          home: Scaffold(body: page),
        ),
      ),
    ));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, ReadCard c) async {
    reader.c.add(c);
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  ReadCard metro([List<String>? log]) => ReadCard(last4: '9583', network: CardNetwork.rupay, type: 'prepaid', log: log ?? realLog());

  testWidgets('a metro card tapped while adding becomes a wallet with its rides', (WidgetTester tester) async {
    await open(tester, const AddAccountScreen());
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../ui/goldens/add_account_tap.png'));
    await tap(tester, metro());
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(find.text('One Pune card'), findsOneWidget);
    expect(find.text('₹163.30'), findsNothing, reason: 'what is on it is private');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../ui/goldens/metro_card.png'));
    await tester.runAsync(() async => expect(await db.select(db.transactions).get(), hasLength(9)));
    await close(tester);
  });

  testWidgets('a bank card opens its own form, filled in', (WidgetTester tester) async {
    await open(tester, const AddAccountScreen());
    await tap(tester, const ReadCard(last4: '3453', network: CardNetwork.rupay, type: 'credit'));
    expect(find.text('New credit card'), findsOneWidget);
    expect(find.widgetWithText(TextField, '3453'), findsOneWidget);
    await open(tester, const AddAccountScreen());
    await tap(tester, const ReadCard(last4: '9473', type: 'debit'));
    expect(find.text('New debit card'), findsOneWidget);
    await open(tester, const AddAccountScreen());
    await tap(tester, const ReadCard(last4: '6478', network: CardNetwork.visa));
    expect(find.text('Its chip does not say which kind it is.'), findsOneWidget);
    await tester.tap(find.text('Credit card'));
    await settle(tester);
    expect(find.widgetWithText(TextField, '6478'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a card that cannot be read says so and changes nothing', (WidgetTester tester) async {
    await open(tester, const AddAccountScreen());
    await tap(tester, const ReadCard(error: 'moved'));
    expect(find.text('Lost it. Hold the card still for a second.'), findsOneWidget);
    expect(find.text('What are you adding?'), findsOneWidget);
    await close(tester);
  });

  testWidgets('on any other screen only a metro card in Phoebe is taken in', (WidgetTester tester) async {
    await open(tester, const AccountsScreen());
    await tap(tester, metro());
    await tap(tester, const ReadCard(last4: '3453', type: 'credit'));
    expect(find.byType(SnackBar), findsNothing, reason: 'cards in the phone\'s case are passed over');
    await tester.runAsync(() async {
      expect(await db.select(db.transactions).get(), isEmpty);
      await TransitRepository(db, now: () => now - 5 * dayMs).tap('9583', readOnePune(realLog())!.sublist(0, 7));
    });
    await settle(tester);
    expect(find.textContaining('updated 5 days ago'), findsOneWidget);
    await tap(tester, metro());
    expect(find.text('Metro card: 2 new rides, ₹45.'), findsOneWidget);
    expect(find.textContaining('updated today'), findsOneWidget);
    await tap(tester, metro(<String>['junk']));
    expect(find.text('Could not make sense of that card. Nothing was changed.'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a recharge nobody saw is asked about on the card', (WidgetTester tester) async {
    late int id;
    await tester.runAsync(() async {
      await db.into(db.accounts).insert(AccountsCompanion.insert(
          name: 'HDFC Bank A/c 1270', type: AccountType.bank, institution: const Value<String>('HDFC Bank'), last4: const Value<String?>('1270')));
      final TransitRepository r = TransitRepository(db, now: () => now);
      final List<Ride> rides = readOnePune(realLog())!;
      id = (await r.tap('9583', rides))!.accountId;
      await r.tap('9583', <Ride>[rides.last, Ride(at: rides.last.at + dayMs, farePaise: 2250, leftPaise: 64080)]);
    });
    await open(tester, AccountScreen(accountId: id));
    await tester.tap(find.text('Add the recharge'));
    await settle(tester);
    expect(find.widgetWithText(TextField, '500'), findsOneWidget);
    expect(find.text('The fee of ₹10.62 is added by itself.'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../ui/goldens/recharge_sheet.png'));
    await tester.tap(find.text('Add recharge'));
    await settle(tester);
    await settle(tester);
    expect(find.text('Add the recharge'), findsNothing);
    await close(tester);
  });

  testWidgets('the recharge fee can be changed', (WidgetTester tester) async {
    late Account a;
    await tester.runAsync(() async {
      final int id = (await TransitRepository(db, now: () => now).tap('9583', readOnePune(realLog())!))!.accountId;
      a = await (db.select(db.accounts)..where((t) => t.id.equals(id))).getSingle();
    });
    await open(tester, AccountFormScreen(existing: a));
    expect(find.text('Loading ₹200 costs ₹4.25 extra, ₹1,000 costs ₹14.16.'), findsOneWidget);
    expect(find.text('Reserve (optional)'), findsNothing, reason: 'its money is only for rides');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../ui/goldens/metro_form.png'));
    Finder field(String l) => find.descendant(
        of: find.byWidgetPredicate((Widget w) => w is PhoebeTextField && w.label == l), matching: find.byType(TextField));
    await tester.enterText(field('Percent'), '2.5');
    await tester.enterText(field('At most ₹'), '20');
    await tester.pump();
    await tester.ensureVisible(find.text('Save changes'));
    await tester.tap(find.text('Save changes'));
    await settle(tester);
    await tester.runAsync(() async => expect((await TransitRepository(db).byAccount(a.id))!.fee,
        const RechargeFee(basisPoints: 250, capPaise: 2000, gstPercent: 18)));
    await close(tester);
  });
}
