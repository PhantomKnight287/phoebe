import 'package:material_ui/material_ui.dart';

import '../haptics.dart';
import '../showcase.dart';
import '../theme/tokens.dart';
import '../icons.dart';
import 'raised.dart';

/// Whether sensitive amounts are currently revealed (plan §8.11).
/// Authentication itself lives outside the widgets; this only holds state.
class PrivacyController extends ChangeNotifier {
  bool _revealed = false;
  bool get revealed => _revealed;

  void reveal() {
    if (_revealed) return;
    _revealed = true;
    notifyListeners();
  }

  void mask() {
    if (!_revealed) return;
    _revealed = false;
    notifyListeners();
  }
}

class PrivacyScope extends InheritedNotifier<PrivacyController> {
  const PrivacyScope({
    super.key,
    required PrivacyController controller,
    required super.child,
  }) : super(notifier: controller);

  static PrivacyController of(BuildContext context) {
    final PrivacyScope? scope = context
        .dependOnInheritedWidgetOfExactType<PrivacyScope>();
    assert(scope != null, 'No PrivacyScope above this widget');
    return scope!.notifier!;
  }
}

/// Eye button: asks [onRequestReveal] (which should authenticate), or masks.
class EyeButton extends StatelessWidget {
  const EyeButton({super.key, required this.onRequestReveal});

  final VoidCallback onRequestReveal;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final PrivacyController p = PrivacyScope.of(context);
    // Nothing to unlock while showing the app to someone.
    final bool showcase = Showcase.on.value;
    final bool on = p.revealed && !showcase;
    return Semantics(
      button: true,
      enabled: !showcase,
      label: showcase ? 'Amounts are hidden in showcase mode' : (on ? 'Hide amounts' : 'Show amounts'),
      child: RaisedSurface(
        radius: 24,
        width: Dim.minTouch,
        height: Dim.minTouch,
        haptic: HapticKind.selection,
        onTap: showcase ? null : (on ? p.mask : onRequestReveal),
        child: Center(
          child: Icon(
            on ? LucideIcons.eye : LucideIcons.eyeOff,
            size: 20,
            color: on ? t.accent : t.textPrimary,
          ),
        ),
      ),
    );
  }
}
