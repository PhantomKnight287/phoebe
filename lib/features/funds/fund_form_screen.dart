import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../domain/enums.dart';
import '../../domain/money.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../../ui/widgets/sheet.dart';
import '../common/look_picker.dart';

/// Add or edit a fund: name, optional target and date, optional group.
class FundFormScreen extends ConsumerStatefulWidget {
  const FundFormScreen({super.key, this.existing});
  final Fund? existing;

  @override
  ConsumerState<FundFormScreen> createState() => _FundFormScreenState();
}

class _FundFormScreenState extends ConsumerState<FundFormScreen> {
  late final TextEditingController _name = TextEditingController(text: widget.existing?.name ?? '');
  late final TextEditingController _target = TextEditingController(
      text: widget.existing?.targetPaise == null ? '' : '${widget.existing!.targetPaise! ~/ 100}');
  late String _icon = widget.existing?.icon ?? 'plane';
  late String _color = widget.existing?.colorToken ?? 'teal';
  late int? _by = widget.existing?.targetDate;
  late int? _group = widget.existing?.linkedGroupId;
  late SpendMode _mode = widget.existing?.spendMode ?? SpendMode.ask;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final String typed = _target.text.replaceAll(RegExp(r'[₹,\s]'), '');
    final int? target = typed.isEmpty ? null : parseRupeesToPaise(typed);
    if (typed.isNotEmpty && (target == null || target == 0)) {
      Haptics.heavy();
      return setState(() => _error = 'Check the target amount');
    }
    try {
      await ref.read(fundsRepositoryProvider).save(
            id: widget.existing?.id,
            name: _name.text,
            icon: _icon,
            colorToken: _color,
            targetPaise: target,
            targetDate: _by,
            linkedGroupId: _group,
            spendMode: _mode,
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
        content: const Text('Its history goes, and the money in it becomes free again. Your payments stay.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true) return;
    await ref.read(fundsRepositoryProvider).delete(widget.existing!.id);
    if (mounted) Navigator.of(context).popUntil((Route<void> r) => r.isFirst);
  }

  Future<void> _pickMonth() async {
    final DateTime w = istWall(_by ?? ref.read(clockProvider)() + 180 * dayMs);
    final DateTime? d = await showDatePicker(
      context: context,
      initialDate: DateTime(w.year, w.month, w.day),
      firstDate: DateTime(2020),
      lastDate: DateTime(w.year + 20),
    );
    if (d != null) setState(() => _by = fromIst(d.year, d.month, d.day));
  }

  Future<void> _pickGroup(List<Group> groups) async {
    final int? g = await showPicker<int>(
      context,
      title: 'Which spending is it for?',
      selected: _group ?? 0,
      options: <PickerOption<int>>[
        const PickerOption<int>(value: 0, label: 'Not linked'),
        for (final Group g in groups) PickerOption<int>(value: g.id, label: g.name),
      ],
    );
    if (g != null) setState(() => _group = g == 0 ? null : g);
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final List<Group> groups = ref.watch(groupsProvider).value?.groups ?? const <Group>[];
    final String? group = groups.where((Group g) => g.id == _group).firstOrNull?.name;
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
                Expanded(child: Text(widget.existing == null ? 'New fund' : 'Edit fund', style: PhoebeText.title(t))),
                CategoryIconButton(icon: categoryIcon(_icon), color: t.category(_color), size: 44),
              ],
            ),
            const SizedBox(height: 16),
            PhoebeTextField(controller: _name, label: 'Name', hint: 'e.g. Emergency', maxLength: 30),
            const SizedBox(height: 14),
            PhoebeTextField(
              controller: _target,
              label: 'Target (optional)',
              hint: '0',
              prefixText: '₹ ',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                RaisedPill(
                  label: _by == null ? 'By when?' : 'By ${dayMonthLabel(_by!)} ${istWall(_by!).year}',
                  onTap: _pickMonth,
                ),
                RaisedPill(label: group == null ? 'Link to a group' : 'For $group', onTap: () => _pickGroup(groups)),
              ],
            ),
            if (_group != null) ...<Widget>[
              const SizedBox(height: 14),
              Text('When you spend on ${group ?? 'it'}', style: PhoebeText.label(t)),
              const SizedBox(height: 8),
              PhoebeSegmented(
                labels: const <String>['Ask me', 'Pay from fund', 'Do nothing'],
                selected: SpendMode.values.indexOf(_mode),
                onChanged: (int i) => setState(() => _mode = SpendMode.values[i]),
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
            PrimaryKey(label: widget.existing == null ? 'Add fund' : 'Save fund', onTap: _save),
            if (widget.existing != null) ...<Widget>[
              const SizedBox(height: 12),
              GhostKey(label: 'Delete fund', onTap: _delete),
            ],
          ],
        ),
      ),
    );
  }
}
