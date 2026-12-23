import 'package:material_ui/material_ui.dart';

import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/accounts.dart';
import '../../ui/widgets/amounts.dart';
import '../../ui/widgets/charts.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/nav_bar.dart';
import '../../ui/widgets/privacy.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../../ui/widgets/sheet.dart';

/// Renders every shared component. M0 acceptance: this looks right on the
/// device (inner display and cover screen) and matches the agreed Home sketch.
class KitchenSinkScreen extends StatefulWidget {
  const KitchenSinkScreen({super.key});

  @override
  State<KitchenSinkScreen> createState() => _KitchenSinkScreenState();
}

class _KitchenSinkScreenState extends State<KitchenSinkScreen> {
  int _tab = 0;
  int _seg = 0;

  static const List<int> _daily = <int>[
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
  ];

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final PrivacyController privacy = PrivacyScope.of(context);
    Color c(String k) => t.category(k);
    return Scaffold(
      backgroundColor: t.bg,
      bottomNavigationBar: PhoebeNavBar(
        selected: _tab,
        onSelected: (int i) => setState(() => _tab = i),
        onAdd: () {},
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Dim.screenPad,
            12,
            Dim.screenPad,
            32,
          ),
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text('Kitchen sink', style: PhoebeText.title(t)),
                Row(
                  children: <Widget>[
                    EyeButton(onRequestReveal: privacy.reveal),
                    const SizedBox(width: 10),
                    const RaisedPill(label: 'December'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            Center(child: Text('Spent this month', style: PhoebeText.label(t))),
            const Center(child: HeroAmount(3856900)),
            const SizedBox(height: 6),
            const Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  StatChip(
                    label: 'Income',
                    paise: 3800000,
                    sensitive: true,
                    credit: true,
                  ),
                  SizedBox(width: 14),
                  StatChip(label: 'Net', paise: -56900, sensitive: true),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const DailyBars(values: _daily),
            const SizedBox(height: 12),
            StackedColourBar(
              segments: <ColourSegment>[
                ColourSegment(c('cyan'), 43),
                ColourSegment(c('pink'), 17),
                ColourSegment(c('slate'), 9),
                ColourSegment(c('green'), 9),
                ColourSegment(c('purple'), 8),
              ],
            ),
            const SizedBox(height: Dim.sectionGap),
            const SectionHeader(title: 'Today', trailing: 'See all'),
            RaisedCard(
              child: Column(
                children: <Widget>[
                  const DayHeader(label: 'Today', totalPaise: 433900),
                  TxnRow(
                    title: 'Rent to landlord',
                    caption: '5:40 pm · HDFC ••1270',
                    paise: 300000,
                    icon: LucideIcons.arrowLeftRight,
                    iconColor: c('purple'),
                  ),
                  const HairlineDivider(),
                  TxnRow(
                    title: 'Blinkit',
                    caption: '2:34 pm · HDFC credit',
                    paise: 97000,
                    icon: LucideIcons.utensils,
                    iconColor: c('pink'),
                  ),
                  const HairlineDivider(),
                  TxnRow(
                    title: 'Salary',
                    caption: '1 Dec · HDFC ••1270',
                    paise: 3800000,
                    icon: LucideIcons.briefcase,
                    iconColor: c('periwinkle'),
                    credit: true, sensitive: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: Dim.sectionGap),
            const SectionHeader(title: 'Accounts'),
            AccountCard(
              name: 'HDFC',
              last4: 'xx1270',
              balancePaise: 2663800,
              spentThisMonthPaise: 612000,
              tint: t.bankTints[0],
              onTap: () {},
            ),
            const SizedBox(height: 10),
            AccountCard(
              name: 'Axis',
              last4: 'xx5943',
              balancePaise: 300000,
              spentThisMonthPaise: 284000,
              tint: t.bankTints[1],
              onTap: () {},
            ),
            const SizedBox(height: 10),
            CreditCardCard(
              name: 'HDFC credit',
              last4: '2809',
              outstandingPaise: 471100,
              limitUsed: 0.23,
              dueInDays: 18,
              onTap: () {},
            ),
            const SizedBox(height: Dim.sectionGap),
            const RaisedCard(
              accentEdge: true,
              padding: EdgeInsets.all(16),
              child: DueRow(
                title: 'HDFC credit due in 18 days',
                subtitle: '7 Jan',
                paise: 30600,
              ),
            ),
            const SizedBox(height: Dim.sectionGap),
            const SectionHeader(title: 'Keys'),
            PrimaryKey(label: 'Confirm', onTap: Haptics.success),
            const SizedBox(height: 12),
            GhostKey(label: 'Cancel', onTap: () {}),
            const SizedBox(height: 12),
            PhoebeSegmented(
              labels: const <String>['Accounts', 'Funds'],
              selected: _seg,
              onChanged: (int i) => setState(() => _seg = i),
            ),
            const SizedBox(height: Dim.sectionGap),
            const SectionHeader(title: 'Sources'),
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
            const SizedBox(height: Dim.sectionGap),
            RaisedCard(
              child: EmptyState(
                message: 'Nothing to review right now.',
                actionLabel: 'Open Activity',
                onAction: () {},
              ),
            ),
            const SizedBox(height: Dim.sectionGap),
            RaisedCard(
              onTap: () => showModalBottomSheet<void>(
                context: context,
                backgroundColor: Colors.transparent,
                builder: (_) => const SheetScaffold(
                  title: 'Sheet',
                  child: Text('Sheet content'),
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Text('Open a sheet', style: PhoebeText.headline(t)),
            ),
          ],
        ),
      ),
    );
  }
}
