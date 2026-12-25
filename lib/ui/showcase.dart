import 'package:material_ui/material_ui.dart';

import '../domain/money.dart';

/// Showcase mode: the app can be shown to someone without showing any money.
/// Every amount is dots, unlocked or not. Only what is drawn changes; what is
/// stored, and what a form saves, never does.
abstract final class Showcase {
  static final ValueNotifier<bool> on = ValueNotifier<bool>(false);
}

/// [formatRupees] for screens.
String showRupees(int paise, {bool forcePaise = false}) =>
    Showcase.on.value ? maskedAmount : formatRupees(paise, forcePaise: forcePaise);

/// [compactRupees] for screens.
String showCompact(int paise) => Showcase.on.value ? '₹•••' : compactRupees(paise);

final RegExp _numbers = RegExp(r'\d[\d,.]*');

/// Text someone else wrote: a bank's message, a note. It can put an amount in
/// any form, so every number goes.
String showText(String text) => Showcase.on.value ? text.replaceAll(_numbers, '••') : text;

/// Redraws everything below when showcase mode changes. Amounts are written
/// by plain functions, so screens already open would not notice.
class ShowcaseScope extends StatefulWidget {
  const ShowcaseScope({super.key, required this.child});
  final Widget child;

  @override
  State<ShowcaseScope> createState() => _ShowcaseScopeState();
}

class _ShowcaseScopeState extends State<ShowcaseScope> {
  @override
  void initState() {
    super.initState();
    Showcase.on.addListener(_redraw);
  }

  @override
  void dispose() {
    Showcase.on.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() {
    void all(Element e) {
      e.markNeedsBuild();
      e.visitChildren(all);
    }

    (context as Element).visitChildren(all);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
