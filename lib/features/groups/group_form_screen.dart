import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../domain/enums.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../../ui/widgets/sheet.dart';
import '../common/look_picker.dart';

/// Add or edit a group: some categories together, or a trip between dates.
class GroupFormScreen extends ConsumerStatefulWidget {
  const GroupFormScreen({super.key, this.existing, this.categories = const <int>{}});
  final Group? existing;
  final Set<int> categories;

  @override
  ConsumerState<GroupFormScreen> createState() => _GroupFormScreenState();
}

class _GroupFormScreenState extends ConsumerState<GroupFormScreen> {
  late final TextEditingController _name = TextEditingController(text: widget.existing?.name ?? '');
  late String _icon = widget.existing?.icon ?? 'house';
  late String _color = widget.existing?.colorToken ?? 'sky';
  late bool _trip = widget.existing?.kind == GroupKind.event;
  late final Set<int> _cats = widget.categories.toSet();
  late int _from = widget.existing?.startsAt ?? istStartOfDay(ref.read(clockProvider)());

  /// The last day, included.
  late int _to = widget.existing?.endsAt == null ? _from + 3 * dayMs : widget.existing!.endsAt! - dayMs;
  late bool _everything = widget.existing?.autoTagActive ?? true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDay({required bool from}) async {
    final DateTime w = istWall(from ? _from : _to);
    final DateTime? d = await showDatePicker(
      context: context,
      initialDate: DateTime(w.year, w.month, w.day),
      firstDate: DateTime(2020),
      lastDate: DateTime(w.year + 3),
    );
    if (d == null) return;
    final int at = fromIst(d.year, d.month, d.day);
    setState(() {
      from ? _from = at : _to = at;
      // Moving the start past the end moves the end along.
      if (from && _to < _from) _to = _from;
    });
  }

  Future<void> _save() async {
    try {
      await ref.read(groupsRepositoryProvider).save(
            id: widget.existing?.id,
            name: _name.text,
            icon: _icon,
            colorToken: _color,
            kind: _trip ? GroupKind.event : GroupKind.ongoing,
            categoryIds: _cats,
            startsAt: _from,
            endsAt: _to + dayMs,
            everything: _everything,
          );
      await Haptics.success();
      if (mounted) Navigator.of(context).pop();
    } on ArgumentError catch (e) {
      Haptics.heavy();
      setState(() => _error = '${e.message}');
    }
  }

  Future<void> _delete() async {
    Haptics.heavy();
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text('Delete "${widget.existing!.name}"?'),
        content: const Text('Its payments stay where they are.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true) return;
    await ref.read(groupsRepositoryProvider).delete(widget.existing!.id);
    // The group's own page is behind this one and has nothing to show now.
    if (mounted) Navigator.of(context).popUntil((Route<void> r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final List<Category> cats = ref.watch(categoriesProvider).value ?? const <Category>[];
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
                Expanded(
                  child: Text(widget.existing == null ? 'New group' : 'Edit group', style: PhoebeText.title(t)),
                ),
                CategoryIconButton(icon: categoryIcon(_icon), color: t.category(_color), size: 44),
              ],
            ),
            const SizedBox(height: 16),
            PhoebeSegmented(
              labels: const <String>['Categories', 'Trip or event'],
              selected: _trip ? 1 : 0,
              onChanged: (int i) => setState(() => _trip = i == 1),
            ),
            const SizedBox(height: 14),
            PhoebeTextField(
              controller: _name,
              label: 'Name',
              hint: _trip ? 'e.g. Goa, March' : 'e.g. House',
              maxLength: 30,
            ),
            const SizedBox(height: 14),
            if (_trip) ...<Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  RaisedPill(label: 'From ${_day(_from)}', onTap: () => _pickDay(from: true)),
                  RaisedPill(label: 'To ${_day(_to)}', onTap: () => _pickDay(from: false)),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Everything I spend on these days', style: PhoebeText.body(t)),
                        Text('Off: only payments you add yourself.', style: PhoebeText.caption(t)),
                      ],
                    ),
                  ),
                  Switch(
                    value: _everything,
                    activeThumbColor: t.onAccentFill,
                    activeTrackColor: t.accentFill,
                    onChanged: (bool v) {
                      Haptics.selection();
                      setState(() => _everything = v);
                    },
                  ),
                ],
              ),
            ] else ...<Widget>[
              Text('Categories in this group', style: PhoebeText.label(t)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final Category c in cats)
                    Semantics(
                      selected: _cats.contains(c.id),
                      child: RaisedPill(
                        label: c.name,
                        accent: _cats.contains(c.id),
                        leading: Icon(
                          _cats.contains(c.id) ? LucideIcons.check : categoryIcon(c.icon),
                          size: 16,
                          color: _cats.contains(c.id) ? t.accent : t.category(c.colorToken),
                        ),
                        onTap: () => setState(() => _cats.contains(c.id) ? _cats.remove(c.id) : _cats.add(c.id)),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            LookPicker(
              icon: _icon,
              color: _color,
              onIcon: (String v) => setState(() => _icon = v),
              onColor: (String v) => setState(() => _color = v),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 14),
              Text(_error!, style: PhoebeText.label(t).copyWith(color: t.caution)),
            ],
            const SizedBox(height: 24),
            PrimaryKey(label: widget.existing == null ? 'Add group' : 'Save group', onTap: _save),
            if (widget.existing != null) ...<Widget>[
              const SizedBox(height: 12),
              GhostKey(label: 'Delete group', onTap: _delete),
            ],
          ],
        ),
      ),
    );
  }

  static String _day(int ms) => '${dayMonthLabel(ms)} ${istWall(ms).year}';
}
