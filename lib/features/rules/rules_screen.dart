import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/categorization_repository.dart';
import '../../domain/categorize/seed_rules.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../../ui/widgets/sheet.dart';
import '../common/category_picker.dart';

/// What Phoebe has learned: who always goes in which category. And what it
/// knew from the start, to look at.
class RulesScreen extends ConsumerStatefulWidget {
  const RulesScreen({super.key});

  @override
  ConsumerState<RulesScreen> createState() => _RulesScreenState();
}

enum _Do { change, remove }

class _RulesScreenState extends ConsumerState<RulesScreen> {
  final TextEditingController _search = TextEditingController();
  int _segment = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _tap(RuleView r) async {
    final _Do? what = await showPicker<_Do>(
      context,
      title: r.name,
      options: const <PickerOption<_Do>>[
        PickerOption<_Do>(value: _Do.change, label: 'Choose another category', subtitle: 'Also moves the payments it sorted'),
        PickerOption<_Do>(value: _Do.remove, label: 'Remove the rule', subtitle: 'Payments keep their category; new ones are asked about'),
      ],
    );
    if (what == null || !mounted) return;
    final CategorizationRepository repo = ref.read(categorizationRepositoryProvider);
    if (what == _Do.remove) {
      await repo.removeRule(r.rule);
    } else {
      final int? to = (await pickCategory(context, ref, selected: r.category.id))?.id;
      if (to == null || to == r.category.id) return;
      await repo.changeRule(r.rule, to);
    }
    await Haptics.success();
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final String q = _search.text.trim().toLowerCase();
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 0),
              child: Column(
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
                      Text('Rules', style: PhoebeText.title(t)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  PhoebeSegmented(
                    labels: const <String>['Yours', 'Built in'],
                    selected: _segment,
                    onChanged: (int i) => setState(() => _segment = i),
                  ),
                  const SizedBox(height: 12),
                  PhoebeTextField(controller: _search, hint: 'Search shop or category', onChanged: (_) => setState(() {})),
                  const SizedBox(height: 6),
                ],
              ),
            ),
            Expanded(child: _segment == 0 ? _yours(t, q) : _builtIn(t, q)),
          ],
        ),
      ),
    );
  }

  Widget _yours(PhoebeTokens t, String q) {
    final List<RuleView>? all = ref.watch(rulesProvider).value;
    if (all == null) return const SizedBox.shrink();
    final List<RuleView> shown = all
        .where((RuleView r) => r.name.toLowerCase().contains(q) || r.category.name.toLowerCase().contains(q))
        .toList();
    if (shown.isEmpty) {
      return Center(
        child: EmptyState(
          message: all.isEmpty
              ? 'None yet. Choose a category for a payment, and Phoebe remembers it for that shop.'
              : 'Nothing matches.',
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(Dim.screenPad, 0, Dim.screenPad, 24),
      itemCount: shown.length,
      itemBuilder: (_, int i) => _RuleRow(shown[i], onTap: () => _tap(shown[i])),
    );
  }

  Widget _builtIn(PhoebeTokens t, String q) {
    final Map<String?, Category> cats = <String?, Category>{
      for (final Category c in ref.watch(categoriesProvider).value ?? const <Category>[]) c.seedKey: c,
    };
    final List<(Category, List<String>)> shown = <(Category, List<String>)>[
      for (final MapEntry<String, List<String>> e in builtInNames().entries)
        if (cats[e.key] case final Category c)
          if (c.name.toLowerCase().contains(q) ? e.value : e.value.where((String n) => n.contains(q)).toList()
              case final List<String> names when names.isNotEmpty)
            (c, names),
    ];
    if (shown.isEmpty) return const Center(child: EmptyState(message: 'Nothing matches.'));
    return ListView(
      padding: const EdgeInsets.fromLTRB(Dim.screenPad, 6, Dim.screenPad, 24),
      children: <Widget>[
        Text('Your own rules come first.', style: PhoebeText.caption(t)),
        for (final (Category c, List<String> names) in shown) ...<Widget>[
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              CategoryIconButton(icon: categoryIcon(c.icon), color: t.category(c.colorToken), size: 32),
              const SizedBox(width: 10),
              Text(c.name, style: PhoebeText.headline(t).copyWith(fontSize: 15)),
            ],
          ),
          const SizedBox(height: 6),
          Text(names.join(', '), style: PhoebeText.label(t)),
        ],
      ],
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow(this.r, {required this.onTap});
  final RuleView r;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Semantics(
      container: true,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => Haptics.light(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Row(
            children: <Widget>[
              CategoryIconButton(icon: categoryIcon(r.category.icon), color: t.category(r.category.colorToken), size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.headline(t).copyWith(fontSize: 15)),
                    Text(
                      '${r.category.name} · ${r.payments} ${r.payments == 1 ? 'payment' : 'payments'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PhoebeText.caption(t),
                    ),
                  ],
                ),
              ),
              Icon(LucideIcons.chevronRight, size: 16, color: t.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
