import 'package:material_ui/material_ui.dart';

import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/sheet.dart';

/// 1st, 2nd, 3rd, 11th, 22nd.
String ordinal(int n) {
  final int tens = n % 100;
  if (tens >= 11 && tens <= 13) return '${n}th';
  return switch (n % 10) { 1 => '${n}st', 2 => '${n}nd', 3 => '${n}rd', _ => '${n}th' };
}

/// A day of the month, 0 for "no day", null if dismissed.
Future<int?> pickDayOfMonth(BuildContext context, {required String title, int? selected}) => showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) {
        final PhoebeTokens t = ctx.tokens;
        return SheetScaffold(
          title: title,
          child: Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (int row = 0; row < 5; row++)
                    Row(
                      children: <Widget>[
                        for (int d = row * 7 + 1; d <= row * 7 + 7; d++)
                          Expanded(
                            child: d > 31
                                ? const SizedBox.shrink()
                                : Semantics(
                                    button: true,
                                    selected: d == selected,
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTapDown: (_) => Haptics.selection(),
                                      onTap: () => Navigator.of(ctx).pop(d),
                                      child: Container(
                                        height: Dim.minTouch,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: d == selected ? t.surfaceRaised : null,
                                          borderRadius: BorderRadius.circular(Dim.radiusTile),
                                        ),
                                        child: Text('$d',
                                            style: PhoebeText.headline(t).copyWith(color: d == selected ? t.accent : null)),
                                      ),
                                    ),
                                  ),
                          ),
                      ],
                    ),
                  if (selected != null) ...<Widget>[
                    const SizedBox(height: 10),
                    GhostKey(label: 'No day', onTap: () => Navigator.of(ctx).pop(0)),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );

/// A field that opens [pickDayOfMonth], drawn like a text field.
class DayField extends StatelessWidget {
  const DayField({super.key, required this.label, required this.help, required this.day, required this.onChanged});
  final String label;
  final String help;
  final int? day;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => Haptics.selection(),
        onTap: () async {
          FocusManager.instance.primaryFocus?.unfocus();
          final int? d = await pickDayOfMonth(context, title: label, selected: day);
          if (d != null) onChanged(d == 0 ? null : d);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label, style: PhoebeText.label(t)),
            const SizedBox(height: 6),
            Container(
              constraints: const BoxConstraints(minHeight: Dim.minTouch),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: t.surfaceInset,
                borderRadius: BorderRadius.circular(Dim.radiusInput),
                border: Border.all(color: t.edge),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      day == null ? 'Pick a day' : ordinal(day!),
                      style: PhoebeText.body(t).copyWith(color: day == null ? t.textTertiary : null),
                    ),
                  ),
                  Icon(LucideIcons.chevronDown, size: 16, color: t.textSecondary),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(help, style: PhoebeText.caption(t)),
          ],
        ),
      ),
    );
  }
}
