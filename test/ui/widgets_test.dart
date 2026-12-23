import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/domain/money.dart';
import 'package:phoebe/features/debug_kitchen_sink/kitchen_sink_screen.dart';
import 'package:phoebe/ui/icons.dart';
import 'package:phoebe/ui/theme/tokens.dart';
import 'package:phoebe/ui/widgets/accounts.dart';
import 'package:phoebe/ui/widgets/amounts.dart';
import 'package:phoebe/ui/widgets/charts.dart';
import 'package:phoebe/ui/widgets/keys.dart';
import 'package:phoebe/ui/widgets/nav_bar.dart';
import 'package:phoebe/ui/widgets/privacy.dart';
import 'package:phoebe/ui/widgets/raised.dart';
import 'package:phoebe/ui/widgets/rows.dart';
import 'package:phoebe/ui/widgets/sheet.dart';

import '../helpers/golden_helper.dart';

const PhoebeTokens _t = PhoebeTokens.dark;
Finder get _g => find.byKey(const ValueKey<String>('golden'));

void main() {
  group('privacy masking', () {
    testWidgets('sensitive amounts are masked until revealed', (
      WidgetTester tester,
    ) async {
      final PrivacyController p = await pumpGolden(
        tester,
        const AmountText(2663800, sensitive: true),
      );
      expect(find.text(maskedAmount), findsOneWidget);
      p.reveal();
      await tester.pump();
      expect(find.text('₹26,638'), findsOneWidget);
      p.mask();
      await tester.pump();
      expect(find.text(maskedAmount), findsOneWidget);
    });

    testWidgets('non-sensitive spend amounts are always visible', (
      WidgetTester tester,
    ) async {
      await pumpGolden(tester, const AmountText(97000));
      expect(find.text('₹970'), findsOneWidget);
    });

    testWidgets('income rows are masked, expenses are not', (
      WidgetTester tester,
    ) async {
      await pumpGolden(
        tester,
        Column(
          children: <Widget>[
            TxnRow(
              title: 'Blinkit',
              caption: 'x',
              paise: 97000,
              icon: LucideIcons.utensils,
              iconColor: _t.category('pink'),
            ),
            TxnRow(
              title: 'Salary',
              caption: 'x',
              paise: 3800000,
              icon: LucideIcons.briefcase,
              iconColor: _t.category('periwinkle'),
              credit: true, sensitive: true,
            ),
          ],
        ),
      );
      expect(find.text('₹970'), findsOneWidget);
      expect(find.text('+$maskedAmount'), findsOneWidget);
      expect(find.text('+₹38,00,000'), findsNothing);
    });
  });

  group('haptics', () {
    testWidgets('add key fires a medium impact on touch-down', (
      WidgetTester tester,
    ) async {
      await pumpGolden(tester, AddKey(onTap: () {}));
      final List<String> calls = await recordHaptics(tester, () async {
        final TestGesture g = await tester.startGesture(
          tester.getCenter(find.byType(AddKey)),
        );
        await tester.pump();
        await g.up();
        await tester.pump();
      });
      expect(calls, <String>['HapticFeedbackType.mediumImpact']);
    });

    testWidgets('nav tabs fire a selection click', (WidgetTester tester) async {
      int selected = 0;
      await pumpGolden(
        tester,
        PhoebeNavBar(
          selected: selected,
          onSelected: (int i) => selected = i,
          onAdd: () {},
        ),
      );
      final List<String> calls = await recordHaptics(tester, () async {
        await tester.tap(find.text('Insights'));
        await tester.pump();
      });
      expect(calls, <String>['HapticFeedbackType.selectionClick']);
      expect(selected, 2);
    });
  });

  group('nav bar', () {
    testWidgets('has two tabs on each side of the add key', (
      WidgetTester tester,
    ) async {
      await pumpGolden(
        tester,
        PhoebeNavBar(selected: 0, onSelected: (_) {}, onAdd: () {}),
      );
      final double addX = tester.getCenter(find.byType(AddKey)).dx;
      final double left = tester.getCenter(find.text('Activity')).dx;
      final double right = tester.getCenter(find.text('Insights')).dx;
      expect(addX - left, closeTo(right - addX, 0.5));
      expect(tester.getCenter(find.text('Home')).dx, lessThan(left));
      expect(tester.getCenter(find.text('Accounts')).dx, greaterThan(right));
    });
  });

  group('kitchen sink', () {
    testWidgets('builds without overflow at 1.3 font scale', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpGolden(tester, const SizedBox(height: 10), textScale: 1.3);
      await tester.pumpWidget(
        PrivacyScope(
          controller: PrivacyController(),
          child: MaterialApp(
            theme: ThemeData(
              extensions: const <ThemeExtension<dynamic>>[_t],
              fontFamily: 'Geist',
            ),
            builder: (BuildContext c, Widget? w) => MediaQuery(
              data: MediaQuery.of(c)
                  .copyWith(textScaler: const TextScaler.linear(1.3)),
              child: w!,
            ),
            home: const KitchenSinkScreen(),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  group('goldens (dark, plan §8.7)', () {
    testWidgets('amounts', (WidgetTester tester) async {
      await pumpGolden(
        tester,
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            HeroAmount(3856900),
            SizedBox(height: 8),
            AmountText(97000),
            AmountText(3800000, credit: true, sensitive: true),
          ],
        ),
      );
      await expectLater(_g, matchesGoldenFile('goldens/amounts_masked.png'));
    });

    testWidgets('amounts revealed', (WidgetTester tester) async {
      await pumpGolden(
        tester,
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            HeroAmount(3856900),
            SizedBox(height: 8),
            AmountText(97000),
            AmountText(3800000, credit: true, sensitive: true),
          ],
        ),
        revealed: true,
      );
      await expectLater(_g, matchesGoldenFile('goldens/amounts_revealed.png'));
    });

    testWidgets('keys and pills', (WidgetTester tester) async {
      await pumpGolden(
        tester,
        Column(
          children: <Widget>[
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                RaisedPill(label: 'December'),
                RaisedPill(label: 'All accounts', accent: true),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[AddKey(onTap: () {})],
            ),
            const SizedBox(height: 16),
            PrimaryKey(label: 'Add expense', onTap: () {}),
            const SizedBox(height: 12),
            GhostKey(label: 'Not a bill', onTap: () {}),
            const SizedBox(height: 12),
            PhoebeSegmented(
              labels: const <String>['Accounts', 'Funds'],
              selected: 0,
              onChanged: (_) {},
            ),
          ],
        ),
      );
      await expectLater(_g, matchesGoldenFile('goldens/keys.png'));
    });

    testWidgets('transactions card', (WidgetTester tester) async {
      await pumpGolden(
        tester,
        RaisedCard(
          child: Column(
            children: <Widget>[
              const DayHeader(label: 'Today', totalPaise: 433900),
              TxnRow(
                title: 'Rent to landlord',
                caption: '5:40 pm · HDFC ••1270',
                paise: 300000,
                icon: LucideIcons.arrowLeftRight,
                iconColor: _t.category('purple'),
              ),
              const HairlineDivider(),
              TxnRow(
                title: 'Salary',
                caption: '1 Dec · HDFC ••1270',
                paise: 3800000,
                icon: LucideIcons.briefcase,
                iconColor: _t.category('periwinkle'),
                credit: true, sensitive: true,
              ),
            ],
          ),
        ),
      );
      await expectLater(_g, matchesGoldenFile('goldens/txn_card.png'));
    });

    testWidgets('transactions card at 1.3 font scale', (
      WidgetTester tester,
    ) async {
      await pumpGolden(
        tester,
        RaisedCard(
          child: Column(
            children: <Widget>[
              TxnRow(
                title: 'Rent to landlord',
                caption: '5:40 pm · HDFC ••1270',
                paise: 300000,
                icon: LucideIcons.arrowLeftRight,
                iconColor: _t.category('purple'),
              ),
            ],
          ),
        ),
        textScale: 1.3,
      );
      await expectLater(_g, matchesGoldenFile('goldens/txn_card_130.png'));
    });

    testWidgets('charts', (WidgetTester tester) async {
      await pumpGolden(
        tester,
        Column(
          children: <Widget>[
            const DailyBars(
              values: <int>[
                3,
                5,
                2,
                6,
                4,
                3,
                7,
                2,
                4,
                5,
                3,
                2,
                6,
                8,
                3,
                4,
                2,
                5,
                6,
                3,
                4,
                7,
                2,
                3,
                5,
                4,
                6,
                3,
                5,
                3,
              ],
            ),
            const SizedBox(height: 16),
            StackedColourBar(
              segments: <ColourSegment>[
                ColourSegment(_t.category('cyan'), 43),
                ColourSegment(_t.category('pink'), 17),
                ColourSegment(_t.category('slate'), 9),
                ColourSegment(_t.category('green'), 9),
                ColourSegment(_t.category('purple'), 8),
              ],
            ),
            const SizedBox(height: 16),
            ProgressBar(fraction: 0.66, color: _t.accent),
          ],
        ),
      );
      await expectLater(_g, matchesGoldenFile('goldens/charts.png'));
    });

    testWidgets('account cards masked', (WidgetTester tester) async {
      await pumpGolden(
        tester,
        Column(
          children: <Widget>[
            AccountCard(
              name: 'HDFC',
              last4: 'xx1270',
              balancePaise: 2663800,
              spentThisMonthPaise: 612000,
              tint: _t.bankTints[0],
            ),
            const SizedBox(height: 12),
            const CreditCardCard(
              name: 'HDFC credit',
              last4: '2809',
              outstandingPaise: 471100,
              limitUsed: 0.23,
              dueInDays: 18,
            ),
          ],
        ),
      );
      await expectLater(_g, matchesGoldenFile('goldens/accounts_masked.png'));
    });

    testWidgets('account cards revealed', (WidgetTester tester) async {
      await pumpGolden(
        tester,
        Column(
          children: <Widget>[
            AccountCard(
              name: 'HDFC',
              last4: 'xx1270',
              balancePaise: 2663800,
              spentThisMonthPaise: 612000,
              tint: _t.bankTints[0],
            ),
            const SizedBox(height: 12),
            const CreditCardCard(
              name: 'HDFC credit',
              last4: '2809',
              outstandingPaise: 471100,
              limitUsed: 0.23,
              dueInDays: 18,
            ),
          ],
        ),
        revealed: true,
      );
      await expectLater(_g, matchesGoldenFile('goldens/accounts_revealed.png'));
    });

    testWidgets('due, sources, empty state, sheet', (
      WidgetTester tester,
    ) async {
      await pumpGolden(
        tester,
        Column(
          children: <Widget>[
            const RaisedCard(
              accentEdge: true,
              padding: EdgeInsets.all(16),
              child: DueRow(
                title: 'HDFC credit due in 18 days',
                subtitle: '7 Jan',
                paise: 30600,
              ),
            ),
            const SizedBox(height: 12),
            const RaisedCard(
              padding: EdgeInsets.all(16),
              child: Column(
                children: <Widget>[
                  SourceStatusRow(
                    name: 'Notifications',
                    lastSeen: 'Last event 4 minutes ago',
                    healthy: true,
                  ),
                  SizedBox(height: 14),
                  SourceStatusRow(
                    name: 'SMS',
                    lastSeen: 'Last event 2 days ago',
                    healthy: false,
                    actionLabel: 'Re-enable',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const EmptyState(
              message: 'Nothing to review right now.',
              actionLabel: 'Open Activity',
            ),
            const SheetScaffold(
              title: 'Allocate salary',
              child: Text('Sheet content'),
            ),
          ],
        ),
      );
      await expectLater(_g, matchesGoldenFile('goldens/misc.png'));
    });

    testWidgets('nav bar and eye button', (WidgetTester tester) async {
      await pumpGolden(
        tester,
        Column(
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[EyeButton(onRequestReveal: () {})],
            ),
            const SizedBox(height: 16),
            PhoebeNavBar(selected: 0, onSelected: (_) {}, onAdd: () {}),
          ],
        ),
      );
      await expectLater(_g, matchesGoldenFile('goldens/nav.png'));
    });
  });

  group('credit card card layout', () {
    for (final double scale in <double>[1.0, 1.3]) {
      testWidgets('a long name and a large revealed outstanding fit the Home strip width (scale $scale)', (
        WidgetTester tester,
      ) async {
        await pumpGolden(
          tester,
          const CreditCardCard(
            width: 290,
            name: 'HDFC Bank Card 9473',
            last4: '9473',
            outstandingPaise: 123456789,
            limitUsed: 0.5,
            dueInDays: 3,
          ),
          revealed: true,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('HDFC Bank Card 9473'), findsOneWidget);
        await expectLater(_g, matchesGoldenFile('goldens/credit_card_long_name_$scale.png'));
      });
    }
  });
}
