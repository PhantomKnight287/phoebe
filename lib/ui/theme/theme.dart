import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

/// Pages fade in with a short slide, in 180 ms (plan §8.5). Android's own
/// takes 800 ms, which makes every tap feel slow.
class QuickPageTransitions extends PageTransitionsBuilder {
  const QuickPageTransitions();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 180);
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 140);

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    final Animation<double> a =
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0.04, 0), end: Offset.zero).animate(a),
        child: child,
      ),
    );
  }
}

/// Dark only for v1 (plan §8.1). Depth comes from the raised-surface recipe,
/// never from Material elevation or surface tint.
ThemeData buildPhoebeTheme() {
  const PhoebeTokens t = PhoebeTokens.dark;
  final ColorScheme scheme = ColorScheme.dark(
    surface: t.bg,
    onSurface: t.textPrimary,
    primary: t.accent,
    onPrimary: t.onAccentFill,
    secondary: t.accent,
    error: t.caution,
    outline: t.edge,
    surfaceTint: Colors.transparent,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: t.bg,
    canvasColor: t.bg,
    fontFamily: PhoebeText.family,
    textTheme: PhoebeText.textTheme(t),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    splashColor: Colors.transparent,
    dividerColor: t.edge,
    dividerTheme: DividerThemeData(color: t.edge, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: t.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: t.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{TargetPlatform.android: QuickPageTransitions()},
    ),
    extensions: const <ThemeExtension<dynamic>>[t],
  );
}
