import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/categorization_repository.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/categorize/categorizer.dart';
import '../../domain/categorize/seed_rules.dart';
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
import '../common/category_picker.dart';
import '../transactions/note_sheet.dart';
import '../transactions/txn_list_page.dart';

/// What Phoebe has learned: who always goes in which category. And what it
/// knew from the start, which can be opened and added to.
class RulesScreen extends ConsumerStatefulWidget {
  const RulesScreen({super.key});

  @override
  ConsumerState<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends ConsumerState<RulesScreen> {
  final TextEditingController _search = TextEditingController();
  int _segment = 0;

  /// Built-in categories that are open, by their first name.
  final Set<String> _open = <String>{};

  /// What came of adding a name.
  String? _added;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _go(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _addName(Category c) async {
    final String? name = await showNoteEditor(
      context,
      '',
      title: 'Always ${c.name}',
      hint: 'A name or word, such as Sharma',
      saveLabel: 'Add',
    );
    if (name == null || name.trim().isEmpty || !mounted) return;
    String said;
    try {
      final int n = await ref.read(categorizationRepositoryProvider).addName(name, c.id);
      await Haptics.success();
      said = 'Added. ${n == 0 ? 'No payments to move.' : 'Sorted $n ${n == 1 ? 'payment' : 'payments'} into ${c.name}.'}';
    } on ArgumentError catch (e) {
      Haptics.heavy();
      said = '${e.message}';
    }
    if (mounted) setState(() => _added = said);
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
                    onChanged: (int i) => setState(() {
                      _segment = i;
                      _added = null;
                    }),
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
      itemBuilder: (_, int i) {
        final RuleView r = shown[i];
        return _Row(
          leading: CategoryIconButton(icon: categoryIcon(r.category.icon), color: t.category(r.category.colorToken), size: 36),
          title: r.name,
          caption: '${r.category.name} · ${_payments(r.payments)}',
          trailing: LucideIcons.chevronRight,
          onTap: () => _go(RulePage(ruleId: r.rule.id)),
        );
      },
    );
  }

  Widget _builtIn(PhoebeTokens t, String q) {
    final Map<String?, Category> cats = <String?, Category>{
      for (final Category c in ref.watch(categoriesProvider).value ?? const <Category>[]) c.seedKey: c,
    };
    final Map<String, int> counts = ref.watch(builtInCountsProvider);
    final List<Widget> rows = <Widget>[];
    for (final MapEntry<String, List<String>> e in builtInNames().entries) {
      final Category? c = cats[e.key];
      if (c == null) continue; // Deleted by the user.
      final List<String> names = c.name.toLowerCase().contains(q)
          ? e.value
          : e.value.where((String n) => n.contains(q)).toList();
      if (names.isEmpty) continue;
      // The ones that matter to this user first.
      names.sort((String a, String b) {
        final int by = (counts[b] ?? 0).compareTo(counts[a] ?? 0);
        return by != 0 ? by : a.compareTo(b);
      });
      final bool open = q.isNotEmpty || _open.contains(e.key);
      final int used = names.fold<int>(0, (int s, String n) => s + (counts[n] ?? 0));
      rows.add(_Row(
        leading: CategoryIconButton(icon: categoryIcon(c.icon), color: t.category(c.colorToken), size: 36),
        title: c.name,
        caption: '${names.length} ${names.length == 1 ? 'name' : 'names'} · ${_payments(used)}',
        trailing: open ? LucideIcons.chevronUp : LucideIcons.chevronDown,
        expanded: open,
        onTap: () => setState(() {
          if (!_open.remove(e.key)) _open.add(e.key);
        }),
      ));
      if (!open) continue;
      final List<String> paid = names.where((String n) => (counts[n] ?? 0) > 0).toList();
      final List<String> rest = names.where((String n) => (counts[n] ?? 0) == 0).toList();
      for (final String n in paid) {
        rows.add(_Row(
          indent: true,
          title: n,
          caption: _payments(counts[n]!),
          trailing: LucideIcons.chevronRight,
          onTap: () => _go(BuiltInPage(name: n)),
        ));
      }
      if (rest.isNotEmpty) {
        rows.add(Padding(
          padding: const EdgeInsets.only(left: 48, top: 6, bottom: 8),
          child: Text('${paid.isEmpty ? 'Knows' : 'Also knows'} ${rest.join(', ')}.', style: PhoebeText.label(t)),
        ));
      }
      rows.add(Padding(
        padding: const EdgeInsets.only(left: 48, top: 4, bottom: 12),
        child: GhostKey(label: 'Add a name', height: 44, onTap: () => _addName(c)),
      ));
    }
    if (rows.isEmpty) return const Center(child: EmptyState(message: 'Nothing matches.'));
    return ListView(
      padding: const EdgeInsets.fromLTRB(Dim.screenPad, 2, Dim.screenPad, 24),
      children: <Widget>[
        Text(
          _added ?? 'Your own rules come first. Names you add here appear under Yours.',
          style: PhoebeText.caption(t).copyWith(color: _added == null ? null : t.textPrimary),
        ),
        const SizedBox(height: 6),
        ...rows,
      ],
    );
  }
}

String _payments(int n) => n == 0 ? 'no payments' : '$n ${n == 1 ? 'payment' : 'payments'}';

class _Row extends StatelessWidget {
  const _Row({required this.title, this.caption, this.leading, this.trailing, this.onTap, this.indent = false, this.expanded});
  final Widget? leading;
  final String title;
  final String? caption;
  final IconData? trailing;
  final VoidCallback? onTap;
  final bool indent;
  final bool? expanded;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Semantics(
      container: true,
      button: onTap != null,
      expanded: expanded,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: onTap == null ? null : (_) => Haptics.light(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: indent ? Dim.minTouch : 58),
          child: Row(
            children: <Widget>[
              if (indent) const SizedBox(width: 48),
              if (leading != null) ...<Widget>[leading!, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: indent ? PhoebeText.body(t) : PhoebeText.headline(t).copyWith(fontSize: 15),
                    ),
                    if (caption != null)
                      Text(caption!, maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.caption(t)),
                  ],
                ),
              ),
              if (trailing != null) Icon(trailing, size: 16, color: t.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the user's rules: every payment it is about, to see that it is
/// right, and the ways to put it right.
class RulePage extends ConsumerWidget {
  const RulePage({super.key, required this.ruleId});
  final int ruleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RuleView? r = ref.watch(rulesProvider).value?.where((RuleView r) => r.rule.id == ruleId).firstOrNull;
    // Just removed, on its way out.
    if (r == null) return ColoredBox(color: context.tokens.bg);
    final CategorizationRepository repo = ref.read(categorizationRepositoryProvider);
    return TxnListPage(
      title: r.name,
      subtitle: 'Always ${r.category.name}',
      period: 'All payments',
      totalLabel: 'Spent',
      empty: 'No payments yet.',
      where: (TxnView v) => CategorizationRepository.isAbout(r.rule, v),
      amount: (TxnView v) => v.spendPaise,
      under: (_) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          children: <Widget>[
            Expanded(
              child: GhostKey(
                label: 'Change category',
                height: 48,
                onTap: () async {
                  final int? to = (await pickCategory(context, ref, selected: r.category.id))?.id;
                  if (to == null || to == r.category.id) return;
                  await repo.changeRule(r.rule, to);
                  await Haptics.success();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: GhostKey(label: 'Remove rule', height: 48, onTap: () => _remove(context, repo, r))),
          ],
        ),
      ),
    );
  }

  Future<void> _remove(BuildContext context, CategorizationRepository repo, RuleView r) async {
    Haptics.heavy();
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext c) => AlertDialog(
        title: const Text('Remove this rule?'),
        content: const Text('These payments keep their category. New ones are asked about again.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Remove')),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    Navigator.of(context).pop();
    await repo.removeRule(r.rule);
  }
}

/// The payments known by one built-in name.
class BuiltInPage extends StatelessWidget {
  const BuiltInPage({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) => TxnListPage(
        title: name,
        subtitle: 'Built in',
        period: 'All payments',
        totalLabel: 'Spent',
        empty: 'No payments yet.',
        where: (TxnView v) => Categorizer.builtInFor(v.txn.merchantRaw, v.txn.counterpartyVpa)?.pattern == name,
        amount: (TxnView v) => v.spendPaise,
      );
}
