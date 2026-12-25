import 'package:material_ui/material_ui.dart';

import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';

/// Colour and icon grids, for anything the user names: a category, a group,
/// a fund.
class LookPicker extends StatelessWidget {
  const LookPicker({super.key, required this.icon, required this.color, required this.onIcon, required this.onColor});
  final String icon;
  final String color;
  final ValueChanged<String> onIcon;
  final ValueChanged<String> onColor;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
            Text('Colour', style: PhoebeText.label(t)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                for (final String token in t.categories.keys)
                  Semantics(
                    button: true,
                    selected: token == color,
                    label: token,
                    child: GestureDetector(
                      onTapDown: (_) => Haptics.selection(),
                      onTap: () => onColor(token),
                      child: Container(
                        width: Dim.minTouch,
                        height: Dim.minTouch,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: token == color ? t.textPrimary : Colors.transparent, width: 2),
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(shape: BoxShape.circle, color: t.category(token)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Icon', style: PhoebeText.label(t)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String name in categoryIconChoices)
                  Semantics(
                    button: true,
                    selected: name == icon,
                    label: name,
                    child: GestureDetector(
                      onTapDown: (_) => Haptics.selection(),
                      onTap: () => onIcon(name),
                      child: Container(
                        width: Dim.minTouch,
                        height: Dim.minTouch,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: name == icon ? t.surfaceRaised : t.surfaceInset,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: name == icon ? t.category(color) : t.edge),
                        ),
                        child: Icon(
                          categoryIcon(name),
                          size: 20,
                          color: name == icon ? t.category(color) : t.textSecondary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      ],
    );
  }
}
