import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/theme/tokens.dart';
import '../../ui/widgets/nav_bar.dart';
import '../accounts/accounts_screen.dart';
import '../home/home_screen.dart';
import '../insights/insights_screen.dart';
import '../transactions/activity_screen.dart';
import '../transactions/add_transaction_screen.dart';

/// Four tabs and the centred add key (plan §8.4).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.tokens.bg,
      body: IndexedStack(
        sizing: StackFit.expand,
        index: _tab,
        children: <Widget>[
          HomeScreen(onOpenTab: (int i) => setState(() => _tab = i)),
          const ActivityScreen(),
          const InsightsScreen(),
          const AccountsScreen(),
        ],
      ),
      bottomNavigationBar: PhoebeNavBar(
        selected: _tab,
        onSelected: (int i) => setState(() => _tab = i),
        onAdd: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const AddTransactionScreen()),
        ),
      ),
    );
  }
}
