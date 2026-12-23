import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/categorize/normalize.dart';
import '../../domain/enums.dart';
import '../../domain/money.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/amounts.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../../ui/widgets/sheet.dart';
import '../common/category_picker.dart';
import '../common/txn_format.dart';
import 'add_transaction_screen.dart';
import 'note_sheet.dart';

/// Transaction detail bottom sheet (plan §9.4, mock detail.html).
/// M1 scope: category, edit, delete, provenance. Groups, funds, rules and
/// real sources arrive with their milestones.
Future<void> showTxnDetail(BuildContext context, int txnId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) => _TxnDetail(txnId: txnId),
  );
}

class _TxnDetail extends ConsumerWidget {
  const _TxnDetail({required this.txnId});
  final int txnId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final AsyncValue<TxnView?> async = ref.watch(_txnProvider(txnId));
    final TxnView? v = async.asData?.value;
    if (v == null) {
      // Deleted or still loading: close if it is gone, else show nothing yet.
      if (async.hasValue) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
        });
      }
      return const SizedBox.shrink();
    }
    final int now = ref.watch(clockProvider)();
    final bool isTransfer = v.txn.kind == TxnKind.transfer;
    final int paise = v.txn.amountPaise;
    final bool credit = v.txn.direction == TxnDirection.credit;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.92),
      child: SheetScaffold(
        child: Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    CategoryIconButton(icon: txnIcon(v), color: txnColor(t, v), size: 52),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        txnTitle(v),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: PhoebeText.title(t).copyWith(fontSize: 19),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                AmountText(
                  paise,
                  sensitive: credit,
                  credit: credit,
                  forcePaise: true,
                  style: PhoebeText.hero(t).copyWith(fontSize: 46, height: 56 / 46, letterSpacing: -1.5),
                ),
                const SizedBox(height: 10),
                RaisedCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (!isTransfer)
                        _Kv(
                          label: 'Category',
                          value: v.category?.name ?? 'None',
                          onTap: () => _pickCategory(context, ref, v),
                        ),
                      _Kv(label: 'Account', value: accountLabel(v.account)),
                      _Kv(label: 'When', value: whenLabel(v.txn.occurredAt, now)),
                      _Kv(label: 'Kind', value: kindLabel(v.txn.kind)),
                      _Kv(
                        label: 'Note',
                        value: v.txn.note.trim().isEmpty ? 'Add a note' : v.txn.note.trim(),
                        muted: v.txn.note.trim().isEmpty,
                        onTap: () => _editNote(context, ref, v),
                      ),
                    ],
                  ),
                ),
                if (!isTransfer &&
                    v.category != null &&
                    merchantKey(v.txn.merchantRaw, v.txn.counterpartyVpa).isNotEmpty) ...<Widget>[
                  const SizedBox(height: 14),
                  _AlwaysToggle(v),
                ],
                const SizedBox(height: 14),
                Text('Source', style: PhoebeText.label(t).copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                RaisedCard(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    v.txn.userEdited && v.txn.confidence == 100
                        ? 'Entered by hand'
                        : 'Captured automatically',
                    style: PhoebeText.caption(t),
                  ),
                ),
                const SizedBox(height: 16),
                if (!isTransfer) ...<Widget>[
                  PrimaryKey(
                    label: 'Edit',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => AddTransactionScreen(existing: v),
                      ));
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                GhostKey(label: 'Delete', onTap: () => _confirmDelete(context, ref, v)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editNote(BuildContext context, WidgetRef ref, TxnView v) async {
    final String? note = await showNoteEditor(context, v.txn.note);
    if (note == null) return;
    await ref.read(transactionsRepositoryProvider).setNote(v.txn.id, note);
    await Haptics.success();
  }

  Future<void> _pickCategory(BuildContext context, WidgetRef ref, TxnView v) async {
    final CategoryChoice? c = await pickCategory(context, ref, selected: v.txn.categoryId, allowNone: true);
    if (c == null) return;
    await ref
        .read(transactionsRepositoryProvider)
        .updateFields(v.txn.id, categoryId: c.id, clearCategory: c.id == null);
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, TxnView v) async {
    Haptics.heavy();
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(v.txn.kind == TxnKind.transfer ? 'Delete this transfer?' : 'Delete this transaction?'),
        content: Text('${txnTitle(v)} · ${formatRupees(v.txn.amountPaise)}. This cannot be undone.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes == true) {
      await ref.read(transactionsRepositoryProvider).delete(v.txn.id);
    }
  }
}

final _txnProvider = StreamProvider.family<TxnView?, int>(
  (Ref ref, int id) => ref.watch(transactionsRepositoryProvider).watchOne(id),
);

final _ruleProvider = StreamProvider.family<int?, int>(
  (Ref ref, int id) => ref.watch(categorizationRepositoryProvider).watchRuleFor(id),
);

/// "Always categorise Blinkit as Groceries": a user rule for the merchant.
class _AlwaysToggle extends ConsumerWidget {
  const _AlwaysToggle(this.view);
  final TxnView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final Txn txn = view.txn;
    final bool on = ref.watch(_ruleProvider(txn.id)).asData?.value == txn.categoryId;
    Future<void> set(bool v) async {
      Haptics.selection();
      final repo = ref.read(categorizationRepositoryProvider);
      v ? await repo.choose(txn.id, txn.categoryId!) : await repo.forget(txn.id);
    }

    return RaisedCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: MergeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => set(!on),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Always categorise ${txnTitle(view)} as ${view.category!.name}',
                  style: PhoebeText.body(t),
                ),
              ),
              const SizedBox(width: 12),
              Switch(
                value: on,
                activeThumbColor: t.onAccentFill,
                activeTrackColor: t.accentFill,
                onChanged: set,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Kv extends StatelessWidget {
  const _Kv({required this.label, required this.value, this.onTap, this.muted = false});
  final String label;
  final String value;
  final VoidCallback? onTap;

  /// A placeholder value ("Add a note"), drawn quieter.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final Widget row = Container(
      constraints: const BoxConstraints(minHeight: Dim.minTouch),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.edge))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(label, style: PhoebeText.body(t).copyWith(color: t.textSecondary)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: PhoebeText.body(t).copyWith(
                fontWeight: muted ? FontWeight.w400 : FontWeight.w600,
                color: muted ? t.textTertiary : null,
              ),
            ),
          ),
          if (onTap != null) ...<Widget>[
            const SizedBox(width: 6),
            Icon(LucideIcons.chevronRight, size: 16, color: t.textTertiary),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => Haptics.selection(),
      onTap: onTap,
      child: row,
    );
  }
}
