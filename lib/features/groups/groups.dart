import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/groups_repository.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/budget/budget.dart';
import '../../domain/enums.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/amounts.dart';
import '../../ui/widgets/charts.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/rows.dart';
import '../../ui/widgets/sheet.dart';
import '../common/budget_line.dart';
import '../transactions/txn_list_page.dart';
import 'group_form_screen.dart';

/// "1 Mar to 5 Mar 2027".
String tripDates(Group g) =>
    '${dayMonthLabel(g.startsAt!)} to ${dayMonthLabel(g.endsAt! - dayMs)} ${istWall(g.endsAt! - dayMs).year}';

/// The Groups side of Insights. Each group has its own total; they overlap,
/// so none is ever shown as a share of anything (plan §7A.1).
class GroupList extends ConsumerWidget {
  const GroupList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final GroupBook? book = ref.watch(groupsProvider).value;
    final List<TxnView>? month = ref.watch(monthTransactionsProvider).value;
    if (book == null || month == null) return const SizedBox.shrink();
    final bool trips = book.groups.any((Group g) => g.kind == GroupKind.event);
    final List<TxnView> all = trips ? ref.watch(allTransactionsProvider).value ?? const <TxnView>[] : const <TxnView>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (book.groups.isEmpty)
          const EmptyState(message: 'A group adds up several categories, or everything from a trip.'),
        for (final Group g in book.groups)
          _GroupRow(
            g,
            total: book.total(g, g.kind == GroupKind.event ? all : month),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => GroupScreen(groupId: g.id)),
            ),
          ),
        const SizedBox(height: 12),
        GhostKey(
          label: 'New group',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const GroupFormScreen()),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'A payment can be in more than one group, so these do not add up to your total.',
          style: PhoebeText.caption(t),
        ),
      ],
    );
  }
}

class _GroupRow extends ConsumerWidget {
  const _GroupRow(this.group, {required this.total, required this.onTap});
  final Group group;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final int? amount = ref.watch(budgetsProvider).value?.ofGroup(group.id);
    final bool trip = group.kind == GroupKind.event;
    final BudgetStatus? b = amount == null || trip
        ? null
        : BudgetStatus(
            budget: amount,
            spent: total,
            month: ref.watch(selectedMonthProvider),
            now: ref.watch(clockProvider)(),
          );
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => Haptics.light(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Row(
            children: <Widget>[
              CategoryIconButton(icon: categoryIcon(group.icon), color: t.category(group.colorToken), size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(group.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.headline(t)),
                        ),
                        const SizedBox(width: 8),
                        AmountText(total, whole: true),
                        const SizedBox(width: 4),
                        Icon(LucideIcons.chevronRight, size: 16, color: t.textTertiary),
                      ],
                    ),
                    if (trip) Text(tripDates(group), style: PhoebeText.caption(t)),
                    if (b != null) ...<Widget>[
                      const SizedBox(height: 6),
                      ProgressBar(fraction: b.fraction, color: b.over ? t.caution : t.category(group.colorToken)),
                      const SizedBox(height: 2),
                      Text(
                        budgetLabel(b),
                        style: PhoebeText.caption(t).copyWith(color: b.over ? t.caution : null),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One group: its total, budget, what it is made of, and its payments.
class GroupScreen extends ConsumerWidget {
  const GroupScreen({super.key, required this.groupId});
  final int groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GroupBook? book = ref.watch(groupsProvider).value;
    final Group? g = book?.byId(groupId);
    if (book == null || g == null) return Scaffold(backgroundColor: context.tokens.bg);
    final bool trip = g.kind == GroupKind.event;
    return TxnListPage(
      title: g.name,
      period: trip ? tripDates(g) : null,
      totalLabel: 'Spent',
      empty: trip ? 'Nothing spent on these days yet.' : 'Nothing in this group this month.',
      where: (TxnView v) => book.contains(g, v),
      amount: (TxnView v) => v.spendPaise,
      under: (int total) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!trip) BudgetLine(groupId: g.id, name: g.name, spent: total, color: context.tokens.category(g.colorToken)),
          _Breakdown(g, book),
        ],
      ),
      editLabel: 'Edit group',
      onEdit: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => GroupFormScreen(existing: g, categories: book.categoriesOf(g.id)),
        ),
      ),
    );
  }
}

/// The group's spending by category, largest first.
class _Breakdown extends ConsumerWidget {
  const _Breakdown(this.group, this.book);
  final Group group;
  final GroupBook book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final List<TxnView> rows = (ref
                .watch(group.kind == GroupKind.event ? allTransactionsProvider : monthTransactionsProvider)
                .value ??
            const <TxnView>[])
        .where((TxnView v) => book.contains(group, v))
        .toList();
    final Map<int?, (Category?, int)> by = <int?, (Category?, int)>{};
    for (final TxnView v in rows) {
      by.update(v.category?.id, ((Category?, int) x) => (x.$1, x.$2 + v.spendPaise),
          ifAbsent: () => (v.category, v.spendPaise));
    }
    final List<(Category?, int)> parts = by.values.where(((Category?, int) x) => x.$2 > 0).toList()
      ..sort(((Category?, int) a, (Category?, int) b) => b.$2.compareTo(a.$2));
    if (parts.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        children: <Widget>[
          for (final (Category? c, int paise) in parts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 120,
                    child: Text(c?.name ?? 'Uncategorised', maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.label(t)),
                  ),
                  Expanded(
                    child: ProgressBar(
                      fraction: paise / parts.first.$2,
                      color: c == null ? t.textTertiary : t.category(c.colorToken),
                    ),
                  ),
                  SizedBox(
                    width: 84,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: AmountText(paise, whole: true, style: PhoebeText.label(t).copyWith(color: t.textPrimary)),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Which groups a payment is in, each with a switch to put it in or take it
/// out by hand.
Future<void> showGroupsFor(BuildContext context, TxnView v) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.8),
        child: SheetScaffold(title: 'Groups', child: Flexible(child: _GroupSwitches(v))),
      ),
    );

class _GroupSwitches extends ConsumerWidget {
  const _GroupSwitches(this.view);
  final TxnView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final GroupBook? book = ref.watch(groupsProvider).value;
    if (book == null) return const SizedBox.shrink();
    return ListView(
      shrinkWrap: true,
      children: <Widget>[
        if (book.groups.isEmpty) const EmptyState(message: 'No groups yet. Make one in Insights.'),
        for (final Group g in book.groups)
          Row(
            children: <Widget>[
              CategoryIconButton(icon: categoryIcon(g.icon), color: t.category(g.colorToken), size: 36),
              const SizedBox(width: 12),
              Expanded(child: Text(g.name, style: PhoebeText.headline(t))),
              Switch(
                value: book.contains(g, view),
                activeThumbColor: t.onAccentFill,
                activeTrackColor: t.accentFill,
                onChanged: (bool v) {
                  Haptics.selection();
                  // Back to what the group would do by itself needs no note.
                  ref.read(groupsRepositoryProvider).setOverride(
                        g.id,
                        view.txn.id,
                        v == book.byItself(g, view) ? null : (v ? GroupOverrideMode.include : GroupOverrideMode.exclude),
                      );
                },
              ),
            ],
          ),
      ],
    );
  }
}
