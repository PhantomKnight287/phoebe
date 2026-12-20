import 'package:material_ui/material_ui.dart';

import '../haptics.dart';
import '../theme/tokens.dart';

/// Bottom sheet frame: drag handle and a hairline top border.
class SheetScaffold extends StatelessWidget {
  const SheetScaffold({super.key, required this.child, this.title});

  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: t.edgeLight)),
      ),
      padding: const EdgeInsets.fromLTRB(Dim.screenPad, 12, Dim.screenPad, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: t.edgeLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          if (title != null) ...<Widget>[
            const SizedBox(height: 16),
            Text(title!, style: Theme.of(context).textTheme.titleLarge),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Pill-shaped segmented control, e.g. Accounts | Funds.
class PhoebeSegmented extends StatelessWidget {
  const PhoebeSegmented({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.surfaceInset,
        borderRadius: BorderRadius.circular(Dim.radiusKey),
        border: Border.all(color: t.edge),
      ),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (_) => Haptics.selection(),
                  onTap: () => onChanged(i),
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == selected
                          ? t.surfaceRaised
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontFamily: 'Geist',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: i == selected ? t.accent : t.textTertiary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
