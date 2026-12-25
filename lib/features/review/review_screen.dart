import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/categorization_repository.dart';
import '../../data/repositories/credit_lines_repository.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../data/repositories/transfers_repository.dart';
import '../../domain/money.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../common/category_picker.dart';
import '../common/txn_format.dart';
import '../transactions/txn_detail_screen.dart';

/// Review queue (plan §9.7, mock review.html): one card per merchant that
/// needs a category and one per possible card bill, each answered with one
/// tap.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, this.askAbout});

  /// Opens the category picker for this transaction straight away (from a
  /// notification), if it still needs one.
  final int? askAbout;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  bool _older = false;

  @override
  void initState() {
    super.initState();
    if (widget.askAbout != null) WidgetsBinding.instance.addPostFrameCallback((_) => _ask(widget.askAbout!));
  }

  Future<void> _ask(int txnId) async {
    final List<TxnView> waiting = await ref.read(categorizationRepositoryProvider).watchNeedsCategory().first;
    if (!mounted || !waiting.any((TxnView v) => v.txn.id == txnId)) return;
    final CategoryChoice? c = await pickCategory(context, ref);
    if (c?.id == null || !mounted) return;
    await ref.read(categorizationRepositoryProvider).choose(txnId, c!.id!);
    await Haptics.success();
  }

  static Widget _padded(Widget child) => Padding(padding: const EdgeInsets.only(bottom: 12), child: child);

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final List<TxnView>? waiting = ref.watch(needsCategoryProvider).value;
    final List<ReviewItem> all = groupForReview(waiting ?? const <TxnView>[]);
    final int since = reviewSince(ref.watch(clockProvider)());
    final List<ReviewItem> items =
        _older ? all : all.where((ReviewItem i) => i.newest.txn.occurredAt >= since).toList();
    final int older = all.length - items.length;
    final List<BillAsk> bills = ref.watch(billQuestionsProvider).value ?? const <BillAsk>[];
    final List<ShareSuggestion> shares =
        ref.watch(shareSuggestionsProvider).value ?? const <ShareSuggestion>[];
    final List<Category> top = ref.watch(_topProvider).value ?? const <Category>[];
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 8),
              child: Row(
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
                  Text('Review', style: PhoebeText.title(t)),
                ],
              ),
            ),
            Expanded(
              child: waiting == null
                  ? const SizedBox.shrink()
                  : items.isEmpty && bills.isEmpty && shares.isEmpty
                      ? Center(
                          child: EmptyState(
                            message: older == 0 ? 'Nothing to review.' : 'Nothing recent to review.',
                            actionLabel: older == 0 ? null : 'Show $older older',
                            onAction: () => setState(() => _older = true),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(Dim.screenPad, 4, Dim.screenPad, 24),
                          itemCount: shares.length + bills.length + items.length + (older > 0 ? 1 : 0),
                          itemBuilder: (_, int i) => _padded(
                            i == shares.length + bills.length + items.length
                                ? GhostKey(label: 'Show $older older', onTap: () => setState(() => _older = true))
                                : i < shares.length
                                ? _ShareCard(shares[i], key: ValueKey<String>('s${shares[i].a.id}-${shares[i].b.id}'))
                                : i < shares.length + bills.length
                                    ? _BillCard(bills[i - shares.length],
                                        key: ValueKey<int>(bills[i - shares.length].debit.txn.id))
                                    : _ReviewCard(items[i - shares.length - bills.length], top,
                                        key: ValueKey<int>(items[i - shares.length - bills.length].newest.txn.id)),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Read once per visit, so the chips do not move while the user works
/// through the list.
final _topProvider = FutureProvider.autoDispose<List<Category>>(
  (Ref ref) => ref.watch(categorizationRepositoryProvider).topCategories(),
);

/// "These cards share a limit?" (plan §6.2). Never combined without a yes.
class _ShareCard extends ConsumerWidget {
  const _ShareCard(this.pair, {super.key});
  final ShareSuggestion pair;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final CreditLinesRepository repo = ref.read(creditLinesRepositoryProvider);
    return RaisedCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              CategoryIconButton(icon: LucideIcons.creditCard, color: t.category('periwinkle')),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text('Do these cards share a limit?', style: PhoebeText.headline(t)),
                    Text(
                      'Spending on ${accountLabel(pair.a)} and ${accountLabel(pair.b)} lowers the same available limit.',
                      style: PhoebeText.caption(t),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: GhostKey(
                  label: 'Not shared',
                  height: Dim.minTouch,
                  onTap: () async {
                    await repo.dismiss(pair);
                    await Haptics.success();
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GhostKey(
                  label: 'Combine',
                  height: Dim.minTouch,
                  onTap: () async {
                    await repo.share(pair.b.id, pair.a.id);
                    await Haptics.success();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Card bill payment?" (mock review.html). The bank side's amount is a
/// debit, so it is not masked.
class _BillCard extends ConsumerWidget {
  const _BillCard(this.ask, {super.key});
  final BillAsk ask;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final TxnView d = ask.debit;
    final TxnView? c = ask.credit;
    final String to = c == null ? 'a credit card' : accountLabel(c.account);
    Future<void> answer(bool yes) async {
      await ref.read(transfersRepositoryProvider).answerBill(ask, isBill: yes);
      await Haptics.success();
    }

    return RaisedCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => Haptics.light(),
            onTap: () => showTxnDetail(context, d.txn.id),
            child: Row(
              children: <Widget>[
                CategoryIconButton(icon: LucideIcons.arrowLeftRight, color: t.category('purple')),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text('Card bill payment?', style: PhoebeText.headline(t)),
                      Text(
                        '${formatRupees(d.txn.amountPaise)} from ${accountLabel(d.account)} on '
                        '${dayMonthLabel(d.txn.occurredAt)} to ${txnTitle(d)} looks like a payment to $to.',
                        style: PhoebeText.caption(t),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(child: GhostKey(label: 'Not a bill', height: Dim.minTouch, onTap: () => answer(false))),
              const SizedBox(width: 10),
              Expanded(child: GhostKey(label: c == null ? 'Yes, it is' : 'Yes, link it', height: Dim.minTouch, onTap: () => answer(true))),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends ConsumerWidget {
  const _ReviewCard(this.item, this.top, {super.key});
  final ReviewItem item;
  final List<Category> top;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final TxnView v = item.newest;
    final int now = ref.watch(clockProvider)();
    Future<void> choose(int categoryId) async {
      await ref.read(categorizationRepositoryProvider).choose(v.txn.id, categoryId);
      await Haptics.success();
    }

    return RaisedCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TxnRow(
            title: txnTitle(v),
            caption: '${whenLabel(v.txn.occurredAt, now)} · ${accountLabel(v.account)}',
            paise: v.txn.amountPaise,
            icon: txnIcon(v),
            iconColor: txnColor(t, v),
            onTap: () => showTxnDetail(context, v.txn.id),
          ),
          const SizedBox(height: 4),
          Text(
            item.count == 1 ? 'What was this?' : 'What was this? Also applies to ${item.count - 1} more from this merchant.',
            style: PhoebeText.caption(t),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: <Widget>[
              for (final Category c in top)
                RaisedPill(
                  label: c.name,
                  leading: Icon(categoryIcon(c.icon), size: 16, color: t.category(c.colorToken)),
                  onTap: () => choose(c.id),
                ),
              RaisedPill(
                label: 'Other…',
                onTap: () async {
                  final CategoryChoice? c = await pickCategory(context, ref);
                  if (c?.id != null) await choose(c!.id!);
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
