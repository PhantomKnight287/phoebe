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

  /// Tabs visited before this one, most recent last, each at most once.
  final List<int> _history = <int>[];

  void _open(int i) {
    if (i == _tab) return;
    setState(() {
      _history
        ..remove(i)
        ..add(_tab);
      _tab = i;
    });
  }

  /// Back retraces the tabs, and leaves the app only from Home.
  void _back() => setState(() => _tab = _history.isEmpty ? 0 : _history.removeLast());

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: _history.isEmpty && _tab == 0,
      onPopInvokedWithResult: (bool didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: context.tokens.bg,
        body: IndexedStack(
          sizing: StackFit.expand,
          index: _tab,
          children: <Widget>[
            HomeScreen(onOpenTab: _open),
            const ActivityScreen(),
            const InsightsScreen(),
            const AccountsScreen(),
          ],
        ),
        bottomNavigationBar: PhoebeNavBar(
          selected: _tab,
          onSelected: _open,
          onAdd: () =>
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AddTransactionScreen())),
        ),
      ),
    );
  }
}
