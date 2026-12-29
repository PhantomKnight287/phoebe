import 'package:material_ui/material_ui.dart';

import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/rows.dart';
import '../../ui/widgets/sheet.dart';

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
                for (final String name in <String>[if (!commonIcons.contains(icon)) icon, ...commonIcons])
                  _IconKey(name, color: color, selected: name == icon, onTap: () => onIcon(name)),
              ],
            ),
            const SizedBox(height: 10),
            GhostKey(
              label: 'All icons',
              height: 48,
              onTap: () async {
                final String? chosen = await _pickIcon(context, icon: icon, color: color);
                if (chosen != null) onIcon(chosen);
              },
            ),
      ],
    );
  }
}

class _IconKey extends StatelessWidget {
  const _IconKey(this.name, {required this.color, required this.selected, required this.onTap});
  final String name;
  final String color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Semantics(
      container: true, // Or a list folds it into its heading.
      button: true,
      selected: selected,
      label: name,
      child: GestureDetector(
        onTapDown: (_) => Haptics.selection(),
        onTap: onTap,
        child: Container(
          width: Dim.minTouch,
          height: Dim.minTouch,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? t.surfaceRaised : t.surfaceInset,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? t.category(color) : t.edge),
          ),
          child: Icon(categoryIcon(name), size: 20, color: selected ? t.category(color) : t.textSecondary),
        ),
      ),
    );
  }
}

Future<String?> _pickIcon(BuildContext context, {required String icon, required String color}) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.85),
          child: _AllIcons(icon: icon, color: color),
        ),
      ),
    );

class _AllIcons extends StatefulWidget {
  const _AllIcons({required this.icon, required this.color});
  final String icon;
  final String color;

  @override
  State<_AllIcons> createState() => _AllIconsState();
}

class _AllIconsState extends State<_AllIcons> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final String q = _search.text.trim().toLowerCase().replaceAll(' ', '-');
    final Map<String, List<String>> shown = <String, List<String>>{
      for (final MapEntry<String, Map<String, IconData>> g in iconGroups.entries)
        g.key: g.key.toLowerCase().replaceAll(' ', '-').contains(q)
            ? g.value.keys.toList()
            : g.value.keys.where((String n) => n.contains(q)).toList(),
    }..removeWhere((_, List<String> names) => names.isEmpty);
    return SheetScaffold(
      title: 'Icon',
      child: Flexible(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            PhoebeTextField(controller: _search, hint: 'Search, such as cat or money', onChanged: (_) => setState(() {})),
            const SizedBox(height: 6),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: <Widget>[
                  if (shown.isEmpty) const EmptyState(message: 'Nothing matches.'),
                  for (final MapEntry<String, List<String>> g in shown.entries) ...<Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: 14, bottom: 8),
                      child: Text(g.key, style: PhoebeText.label(t)),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final String n in g.value)
                          _IconKey(n,
                              color: widget.color, selected: n == widget.icon, onTap: () => Navigator.of(context).pop(n)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
