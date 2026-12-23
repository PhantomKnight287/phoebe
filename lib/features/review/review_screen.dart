import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/categorization_repository.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../common/category_picker.dart';
import '../common/txn_format.dart';
import '../transactions/txn_detail_sheet.dart';

/// Review queue (plan §9.7, mock review.html): one card per merchant that
/// needs a category, each answered with one tap. Bill matches and new
/// accounts join it in M5.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, this.askAbout});

  /// Opens the category picker for this transaction straight away (from a
  /// notification), if it still needs one.
  final int? askAbout;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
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

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final List<TxnView>? waiting = ref.watch(needsCategoryProvider).asData?.value;
    final List<ReviewItem> items = groupForReview(waiting ?? const <TxnView>[]);
    final List<Category> top = ref.watch(_topProvider).asData?.value ?? const <Category>[];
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
                  : items.isEmpty
                      ? const Center(child: EmptyState(message: 'Nothing to review.'))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(Dim.screenPad, 4, Dim.screenPad, 24),
                          itemCount: items.length,
                          itemBuilder: (_, int i) => Padding(
                            key: ValueKey<int>(items[i].newest.txn.id),
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _ReviewCard(items[i], top),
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

class _ReviewCard extends ConsumerWidget {
  const _ReviewCard(this.item, this.top);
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
