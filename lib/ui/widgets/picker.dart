import 'package:material_ui/material_ui.dart';

import '../haptics.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'sheet.dart';

class PickerOption<T> {
  const PickerOption({
    required this.value,
    required this.label,
    this.leading,
    this.subtitle,
  });
  final T value;
  final String label;
  final Widget? leading;
  final String? subtitle;
}

/// Shows a bottom sheet list and returns the chosen value, or null if dismissed.
/// [clearLabel], when given, adds a first row that returns [clearValue].
Future<T?> showPicker<T>(
  BuildContext context, {
  required String title,
  required List<PickerOption<T>> options,
  T? selected,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) {
      final PhoebeTokens t = ctx.tokens;
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.8),
        child: SheetScaffold(
          title: title,
          child: Flexible(
            child: ListView(
              shrinkWrap: true,
              children: <Widget>[
                for (final PickerOption<T> o in options)
                  Semantics(
                    button: true,
                    selected: o.value == selected,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (_) => Haptics.selection(),
                      onTap: () => Navigator.of(ctx).pop(o.value),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: Dim.minTouch),
                        child: Row(
                          children: <Widget>[
                            if (o.leading != null) ...<Widget>[o.leading!, const SizedBox(width: 12)],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(o.label, style: PhoebeText.headline(t)),
                                  if (o.subtitle != null)
                                    Text(o.subtitle!, style: PhoebeText.caption(t)),
                                ],
                              ),
                            ),
                            if (o.value == selected)
                              Icon(Icons.check, size: 20, color: t.accent),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
