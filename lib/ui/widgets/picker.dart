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
    this.isAction = false,
  });
  final T value;
  final String label;
  final Widget? leading;
  final String? subtitle;

  /// Does something ("New category") rather than being a choice: drawn as a
  /// button.
  final bool isAction;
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
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.8),
        child: SheetScaffold(
          title: title,
          child: Flexible(
            child: ListView(
              shrinkWrap: true,
              children: <Widget>[
                for (final PickerOption<T> o in options)
                  _OptionRow<T>(o, selected: o.value == selected, onTap: () => Navigator.of(ctx).pop(o.value)),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _OptionRow<T> extends StatefulWidget {
  const _OptionRow(this.option, {required this.selected, required this.onTap});
  final PickerOption<T> option;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_OptionRow<T>> createState() => _OptionRowState<T>();
}

class _OptionRowState<T> extends State<_OptionRow<T>> {
  bool _down = false;
  void _press(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final PickerOption<T> o = widget.option;
    return Padding(
      padding: EdgeInsets.only(bottom: o.isAction ? 8 : 0),
      child: Semantics(
        button: true,
        selected: widget.selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) {
            Haptics.selection();
            _press(true);
          },
          onTapUp: (_) => _press(false),
          onTapCancel: () => _press(false),
          onTap: widget.onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              // The current choice stays lit; any row lights up when pressed.
              color: o.isAction || _down || widget.selected ? t.surfaceRaised : null,
              borderRadius: BorderRadius.circular(Dim.radiusTile),
            ),
            child: Row(
              children: <Widget>[
                if (o.leading != null) ...<Widget>[o.leading!, const SizedBox(width: 12)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(o.label, style: PhoebeText.headline(t).copyWith(color: o.isAction ? t.accent : null)),
                      if (o.subtitle != null) Text(o.subtitle!, style: PhoebeText.caption(t)),
                    ],
                  ),
                ),
                if (widget.selected) Icon(Icons.check, size: 20, color: t.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
