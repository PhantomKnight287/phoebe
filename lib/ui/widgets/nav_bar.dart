import 'package:material_ui/material_ui.dart';

import '../haptics.dart';
import '../icons.dart';
import '../theme/tokens.dart';
import 'keys.dart';

class NavDestination {
  const NavDestination(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Four tabs and a centred add key: two tabs on each side (plan §8.4).
class PhoebeNavBar extends StatelessWidget {
  const PhoebeNavBar({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.onAdd,
  });

  static const List<NavDestination> destinations = <NavDestination>[
    NavDestination('Home', LucideIcons.home),
    NavDestination('Activity', LucideIcons.list),
    NavDestination('Insights', LucideIcons.barChart2),
    NavDestination('Accounts', LucideIcons.creditCard),
  ];

  final int selected;
  final ValueChanged<int> onSelected;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    Widget tab(int i) {
      final bool on = i == selected;
      final NavDestination d = destinations[i];
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: d.label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => Haptics.selection(),
            onTap: () => onSelected(i),
            child: SizedBox(
              height: 76,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(d.icon, size: 22, color: on ? t.accent : t.textTertiary),
                  const SizedBox(height: 4),
                  Text(
                    d.label,
                    style: TextStyle(
                      fontFamily: 'Geist',
                      fontSize: 10.5,
                      height: 13 / 10.5,
                      fontWeight: FontWeight.w500,
                      color: on ? t.accent : t.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surfaceInset,
        border: Border(top: BorderSide(color: t.edge)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: <Widget>[
            tab(0),
            tab(1),
            SizedBox(
              width: 76,
              height: 76,
              child: Transform.translate(
                offset: const Offset(0, -14),
                child: Center(child: AddKey(onTap: onAdd)),
              ),
            ),
            tab(2),
            tab(3),
          ],
        ),
      ),
    );
  }
}
