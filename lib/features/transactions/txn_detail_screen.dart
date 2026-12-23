import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../data/repositories/transfers_repository.dart';
import '../../domain/categorize/normalize.dart';
import '../../domain/enums.dart';
import '../../domain/money.dart';
import '../../domain/parsing/extract.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/amounts.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/widgets/privacy.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../common/category_picker.dart';
import '../common/txn_format.dart';
import '../privacy/reveal.dart';
import 'add_transaction_screen.dart';
import 'note_sheet.dart';

/// Opens a transaction (plan §9.4), a full page after Axio's.
Future<void> showTxnDetail(BuildContext context, int txnId) async {
  final ProviderContainer container = ProviderScope.containerOf(context, listen: false);
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TxnDetailScreen(txnId: txnId)));
  refreshTransactions(container);
}

class TxnDetailScreen extends ConsumerStatefulWidget {
  const TxnDetailScreen({super.key, required this.txnId});
  final int txnId;

  @override
  ConsumerState<TxnDetailScreen> createState() => _TxnDetailScreenState();
}

class _TxnDetailScreenState extends ConsumerState<TxnDetailScreen> {
  bool _closing = false;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final AsyncValue<TxnView?> async = ref.watch(_txnProvider(widget.txnId));
    final TxnView? v = async.asData?.value;
    if (v == null) {
      // Deleted: leave once. Still loading: an empty page for a moment.
      if (async.hasValue && !_closing) {
        _closing = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) Navigator.of(context).pop();
        });
      }
      return Scaffold(backgroundColor: t.bg);
    }
    final LinkedSide? link = ref.watch(_linkProvider(widget.txnId)).asData?.value;
    final List<RawEvent> messages = ref.watch(sourceMessagesProvider(widget.txnId)).asData?.value ?? const <RawEvent>[];
    final bool transfer = v.txn.kind == TxnKind.transfer;
    final int? shown = isPrivateAmount(v) ? null : v.txn.amountPaise;
    // Something here is private: the income itself, or a balance in an SMS.
    final bool hasPrivate =
        isPrivateAmount(v) || messages.any((RawEvent e) => maskAmounts(e.body, keepPaise: shown) != e.body);

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 8),
              child: Row(
                children: <Widget>[
                  _RoundKey(icon: LucideIcons.arrowLeft, label: 'Back', onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      transfer ? 'Transfer' : (v.txn.direction == TxnDirection.debit ? 'Money out' : 'Money in'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PhoebeText.title(t),
                    ),
                  ),
                  if (hasPrivate) ...<Widget>[
                    EyeButton(onRequestReveal: () => requestReveal(context, ref)),
                    const SizedBox(width: 10),
                  ],
                  _RoundKey(icon: LucideIcons.ellipsisVertical, label: 'More', onTap: () => _more(context, ref, v)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Dim.screenPad, 6, Dim.screenPad, 24),
                children: <Widget>[
                  _Hero(view: v, onCategory: transfer ? null : () => _pickCategory(context, ref, v)),
                  const SizedBox(height: 14),
                  _AccountCard(view: v, link: link, onKind: link != null ? null : () => _pickKind(context, ref, v)),
                  if (link != null) ...<Widget>[
                    const SizedBox(height: 14),
                    RaisedCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(mainAxisSize: MainAxisSize.min, children: _linkRows(context, ref, v, link)),
                    ),
                  ],
                  if (!transfer &&
                      v.category != null &&
                      merchantKey(v.txn.merchantRaw, v.txn.counterpartyVpa).isNotEmpty) ...<Widget>[
                    const SizedBox(height: 14),
                    _AlwaysToggle(v),
                  ],
                  const SizedBox(height: 14),
                  _NoteCard(note: v.txn.note.trim(), onTap: () => _editNote(context, ref, v)),
                  const SizedBox(height: 14),
                  _InfoCard(view: v, messages: messages, shownPaise: shown),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _more(BuildContext context, WidgetRef ref, TxnView v) async {
    final String? what = await showPicker<String>(
      context,
      title: txnTitle(v),
      options: <PickerOption<String>>[
        if (v.txn.kind != TxnKind.transfer)
          const PickerOption<String>(value: 'edit', label: 'Edit', leading: Icon(LucideIcons.pencil, size: 20)),
        const PickerOption<String>(value: 'delete', label: 'Delete', leading: Icon(LucideIcons.trash2, size: 20)),
      ],
    );
    if (!context.mounted) return;
    if (what == 'edit') {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AddTransactionScreen(existing: v)));
    } else if (what == 'delete') {
      await _confirmDelete(context, ref, v);
    }
  }

  List<Widget> _linkRows(BuildContext context, WidgetRef ref, TxnView v, LinkedSide link) {
    final TxnView? o = link.other;
    final bool out = v.txn.direction == TxnDirection.debit;
    final bool refund = link.type == TransferType.refund;
    final String label = switch (link.type) {
      TransferType.refund => out ? 'Refunded' : 'Refund of',
      TransferType.ccBill => out ? 'Card bill for' : 'Paid from',
      _ => out ? 'Transfer to' : 'Transfer from',
    };
    final String value = o == null
        ? 'Other side not seen yet'
        : refund
            ? '${txnTitle(o)}, ${dayMonthLabel(o.txn.occurredAt)}'
            : accountLabel(o.account);
    return <Widget>[
      _Kv(
        label: label,
        value: value,
        muted: o == null,
        onTap: o == null
            ? null
            : () => showTxnDetail(context, o.txn.id),
      ),
      _Kv(
        label: refund ? 'Not its refund' : (link.type == TransferType.ccBill ? 'Not a bill payment' : 'Not a transfer'),
        value: 'Undo',
        onTap: () async {
          await ref.read(transfersRepositoryProvider).unlink(v.txn.id);
          await Haptics.success();
        },
      ),
    ];
  }

  Future<void> _pickKind(BuildContext context, WidgetRef ref, TxnView v) async {
    final List<TxnKind> kinds = v.txn.direction == TxnDirection.debit
        ? const <TxnKind>[TxnKind.expense, TxnKind.fee, TxnKind.transfer]
        : const <TxnKind>[TxnKind.income, TxnKind.refund, TxnKind.cashback, TxnKind.transfer];
    final TxnKind? k = await showPicker<TxnKind>(
      context,
      title: 'Kind',
      selected: v.txn.kind,
      options: <PickerOption<TxnKind>>[
        for (final TxnKind k in kinds) PickerOption<TxnKind>(value: k, label: kindLabel(k)),
      ],
    );
    if (k == null || k == v.txn.kind) return;
    await ref.read(transfersRepositoryProvider).setKind(v.txn.id, k);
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

final _linkProvider = StreamProvider.family<LinkedSide?, int>(
  (Ref ref, int id) => ref.watch(transfersRepositoryProvider).watchLinked(id),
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

class _RoundKey extends StatelessWidget {
  const _RoundKey({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: RaisedSurface(
          radius: 24,
          width: Dim.minTouch,
          height: Dim.minTouch,
          haptic: HapticKind.selection,
          onTap: onTap,
          child: Center(child: Icon(icon, size: 20, color: context.tokens.textPrimary)),
        ),
      );
}

/// Who, how much, what for and when. The category's icon stands large and
/// faint behind, over the slightest tint of its colour (plan §8.1).
class _Hero extends StatelessWidget {
  const _Hero({required this.view, this.onCategory});
  final TxnView view;
  final VoidCallback? onCategory;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final Txn txn = view.txn;
    final bool transfer = txn.kind == TxnKind.transfer;
    final bool credit = txn.direction == TxnDirection.credit;
    final bool unsorted = view.category == null && !transfer;
    final Color colour = txnColor(t, view);
    // Room to breathe on the inner screen, compact on the cover.
    final double gap = (MediaQuery.sizeOf(context).height * 0.045).clamp(12, 40);
    final int refunded = view.spendPaise > 0 ? txn.amountPaise - view.spendPaise : 0;
    return RaisedSurface(
      color: Color.lerp(t.surface, colour, 0.10),
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -24,
            bottom: -28,
            child: ExcludeSemantics(child: Icon(txnIcon(view), size: 190, color: colour.withValues(alpha: 0.09))),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(txnTitle(view), maxLines: 2, overflow: TextOverflow.ellipsis, style: PhoebeText.title(t)),
                SizedBox(height: gap),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      DirectionMark(credit: credit, transfer: transfer, size: 30),
                      const SizedBox(width: 12),
                      AmountText(
                        txn.amountPaise,
                        sensitive: isPrivateAmount(view),
                        credit: credit && !transfer,
                        style: PhoebeText.hero(t).copyWith(fontSize: 48, height: 56 / 48),
                      ),
                    ],
                  ),
                ),
                if (refunded > 0) ...<Widget>[
                  const SizedBox(height: 4),
                  Text('${formatRupees(refunded)} refunded', textAlign: TextAlign.center, style: PhoebeText.label(t)),
                ],
                if (!transfer) ...<Widget>[
                  const SizedBox(height: 12),
                  Center(
                    child: RaisedPill(
                      label: view.category?.name ?? 'Choose category',
                      accent: unsorted,
                      leading: Icon(
                        unsorted ? LucideIcons.tag : txnIcon(view),
                        size: 16,
                        color: unsorted ? t.accent : colour,
                      ),
                      onTap: onCategory,
                    ),
                  ),
                ],
                SizedBox(height: gap),
                Text(
                  '${DateFormat('EEE, d MMM y').format(istWall(txn.occurredAt))}, ${timeLabel(txn.occurredAt)}',
                  textAlign: TextAlign.center,
                  style: PhoebeText.label(t),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The account, and whether this counts. Off means the money only moved.
class _AccountCard extends ConsumerWidget {
  const _AccountCard({required this.view, required this.link, this.onKind});
  final TxnView view;
  final LinkedSide? link;
  final VoidCallback? onKind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final Txn txn = view.txn;
    final bool debit = txn.direction == TxnDirection.debit;
    final bool transfer = txn.kind == TxnKind.transfer;
    // A refund or cashback is neither spending nor income; its kind says so.
    final bool canSwitch = txn.kind != TxnKind.refund && txn.kind != TxnKind.cashback;
    Future<void> count(bool on) async {
      Haptics.selection();
      final TransfersRepository repo = ref.read(transfersRepositoryProvider);
      if (on && link != null) {
        await repo.unlink(txn.id);
      } else {
        await repo.setKind(txn.id, on ? (debit ? TxnKind.expense : TxnKind.income) : TxnKind.transfer);
      }
    }

    return RaisedCard(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      child: Row(
        children: <Widget>[
          CategoryIconButton(
            icon: switch (view.account.type) {
              AccountType.bank => LucideIcons.landmark,
              AccountType.creditCard => LucideIcons.creditCard,
              AccountType.wallet => LucideIcons.wallet,
              AccountType.cash => LucideIcons.banknote,
            },
            color: t.category('sky'),
            square: true,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(view.account.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.headline(t)),
                if ((view.account.last4 ?? '').isNotEmpty)
                  Text('••${view.account.last4}', style: PhoebeText.caption(t)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: onKind != null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: onKind == null ? null : (_) => Haptics.selection(),
              onTap: onKind,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Dim.minTouch),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(kindLabel(txn.kind), style: PhoebeText.label(t)),
                    if (onKind != null) Icon(LucideIcons.chevronDown, size: 14, color: t.textTertiary),
                  ],
                ),
              ),
            ),
          ),
          if (canSwitch) ...<Widget>[
            const SizedBox(width: 8),
            Semantics(
              label: debit ? 'Counts as spending' : 'Counts as income',
              child: Switch(
                value: !transfer,
                activeThumbColor: t.onAccentFill,
                activeTrackColor: t.accentFill,
                onChanged: count,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Row(
      children: <Widget>[
        Icon(icon, size: 18, color: t.textSecondary),
        const SizedBox(width: 10),
        Text(text, style: PhoebeText.headline(t).copyWith(color: t.textSecondary)),
      ],
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.note, required this.onTap});
  final String note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return RaisedCard(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const _CardTitle(LucideIcons.notebookPen, 'Notes'),
          const SizedBox(height: 8),
          Text(
            note.isEmpty ? 'Add a note' : note,
            style: PhoebeText.body(t).copyWith(color: note.isEmpty ? t.textTertiary : null),
          ),
        ],
      ),
    );
  }
}

/// The reference number and the messages this was read from, word for word.
class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.view, required this.messages, required this.shownPaise});
  final TxnView view;
  final List<RawEvent> messages;

  /// The one amount that may show while the rest is hidden.
  final int? shownPaise;

  @override
  Widget build(BuildContext context) {
    final bool revealed = PrivacyScope.of(context).revealed;
    final String? ref = view.txn.refNo;
    return RaisedCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const _CardTitle(LucideIcons.list, 'Other info'),
          const SizedBox(height: 4),
          if (ref != null) _Info(label: 'Reference number', value: ref),
          if (messages.isEmpty)
            _Info(
              label: 'Source',
              value: view.txn.kind == TxnKind.transfer && !view.txn.userEdited ? 'Added by Phoebe' : 'Entered by hand',
              last: true,
            )
          else
            for (final RawEvent e in messages)
              _Info(
                label: _from(e),
                value: _text(e, revealed),
                last: identical(e, messages.last),
              ),
        ],
      ),
    );
  }

  static String _from(RawEvent e) => e.source == RawSource.statement
      ? 'Axio import'
      : 'SMS from ${e.origin}, ${dayMonthLabel(e.receivedAt)}, ${timeLabel(e.receivedAt)}';

  String _text(RawEvent e, bool revealed) {
    String body = e.body.trim();
    if (e.source == RawSource.statement) {
      // Stored as the CSV row's fields: date, time, place, amount, DR/CR,
      // account, expense, income, category, tags, note.
      final List<String> f = (jsonDecode(body) as List<dynamic>).cast<String>();
      body = '${f[2]}\n₹${f[3]} ${f[4]} · ${f[5]}\n${f[8]}'.trim();
    }
    return revealed ? body : maskAmounts(body, keepPaise: shownPaise);
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value, this.last = false});
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: last ? null : BoxDecoration(border: Border(bottom: BorderSide(color: t.edge))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: PhoebeText.caption(t)),
          const SizedBox(height: 4),
          SelectableText(value, style: PhoebeText.body(t)),
        ],
      ),
    );
  }
}
