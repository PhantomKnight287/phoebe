import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../common/look_picker.dart';

/// Add or edit a category: name, colour, icon, and whether it counts as
/// spending. Pops with the category id when saved.
class CategoryFormScreen extends ConsumerStatefulWidget {
  const CategoryFormScreen({super.key, this.existing});
  final Category? existing;

  @override
  ConsumerState<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends ConsumerState<CategoryFormScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  late String _icon;
  late String _color;
  late bool _countsAsSpend;
  String? _error;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final Category? c = widget.existing;
    _name.text = c?.name ?? '';
    _description.text = c?.description ?? '';
    _icon = c?.icon ?? 'tag';
    _color = c?.colorToken ?? 'sky';
    _countsAsSpend = c?.countsAsSpend ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final repo = ref.read(categoriesRepositoryProvider);
    try {
      final int id;
      if (_editing) {
        id = widget.existing!.id;
        await repo.update(id,
            name: _name.text, icon: _icon, colorToken: _color, countsAsSpend: _countsAsSpend, description: _description.text);
      } else {
        id = await repo.add(
            name: _name.text, icon: _icon, colorToken: _color, countsAsSpend: _countsAsSpend, description: _description.text);
      }
      await Haptics.success();
      if (mounted) Navigator.of(context).pop(id);
    } on ArgumentError catch (e) {
      Haptics.heavy();
      setState(() => _error = _name.text.trim().isEmpty
          ? 'Give the category a name'
          : (e.message?.toString().contains('exists') ?? false)
              ? 'There is already a category called "${_name.text.trim()}"'
              : '${e.message}');
    }
  }

  Future<void> _delete() async {
    Haptics.heavy();
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text('Delete "${widget.existing!.name}"?'),
        content: const Text('Its transactions stay, without a category.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true) return;
    await ref.read(categoriesRepositoryProvider).delete(widget.existing!.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                Semantics(
                  button: true,
                  label: 'Back',
                  child: RaisedSurface(
                    radius: 24,
                    width: Dim.minTouch,
                    height: Dim.minTouch,
                    haptic: HapticKind.selection,
                    onTap: () => Navigator.of(context).pop(),
                    child: Center(child: Icon(LucideIcons.arrowLeft, size: 20, color: t.textPrimary)),
                  ),
                ),
                const SizedBox(width: 12),
                Text(_editing ? 'Edit category' : 'New category', style: PhoebeText.title(t)),
                const Spacer(),
                CategoryIconButton(icon: categoryIcon(_icon), color: t.category(_color), size: 44),
              ],
            ),
            const SizedBox(height: 20),
            PhoebeTextField(controller: _name, label: 'Name', hint: 'e.g. Pets', maxLength: 30),
            const SizedBox(height: 14),
            PhoebeTextField(
              controller: _description,
              label: 'Description (optional)',
              hint: 'e.g. Food, vet and toys',
              maxLength: 80,
            ),
            const SizedBox(height: 14),
            LookPicker(
              icon: _icon,
              color: _color,
              onIcon: (String v) => setState(() => _icon = v),
              onColor: (String v) => setState(() => _color = v),
            ),
            const SizedBox(height: 16),
            RaisedCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Counts as spending', style: PhoebeText.body(t)),
                        Text('Off for money you still have, like investments.', style: PhoebeText.caption(t)),
                      ],
                    ),
                  ),
                  Switch(
                    value: _countsAsSpend,
                    activeThumbColor: t.onAccentFill,
                    activeTrackColor: t.accentFill,
                    onChanged: (bool v) {
                      Haptics.selection();
                      setState(() => _countsAsSpend = v);
                    },
                  ),
                ],
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 14),
              Text(_error!, style: PhoebeText.label(t).copyWith(color: t.caution)),
            ],
            const SizedBox(height: 24),
            PrimaryKey(label: _editing ? 'Save changes' : 'Add category', onTap: _save),
            if (_editing) ...<Widget>[
              const SizedBox(height: 12),
              GhostKey(label: 'Delete category', onTap: _delete),
            ],
          ],
        ),
      ),
    );
  }
}
