import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/accounts_repository.dart';
import '../../data/repositories/funds_repository.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/enums.dart';
import '../../domain/funds/funds.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/amounts.dart';
import '../../ui/widgets/charts.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/widgets/privacy.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../common/budget_line.dart';
import '../common/txn_format.dart';
import '../privacy/reveal.dart';
import '../transactions/txn_detail_screen.dart';
import 'fund_form_screen.dart';

Future<void> _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

int? _needed(Fund f, int balance, int now) =>
    monthlyNeeded(balance: balance, target: f.targetPaise, by: f.targetDate, now: now);

/// The Funds side of Accounts: "Your money, split" (mock funds-b.html).
/// Every amount here is private (plan §8.11).
class FundsTab extends ConsumerWidget {
  const FundsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final FundBook? book = ref.watch(fundsProvider).value;
    final List<AccountSummary>? accounts = ref.watch(accountSummariesProvider).value;
    if (book == null || accounts == null) return const SizedBox.shrink();
    final int usable = moneyYouCanUse(accounts);
    final int reserved = moneyReserved(accounts);
    final int free = usable - book.setAside;
    final TextStyle small = PhoebeText.label(t);
    return ListView(
      padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 24),
      children: <Widget>[
        Text(reserved > 0 ? 'Money you can use' : 'Money you have', style: small),
        HeroAmount(usable, sensitive: true),
        if (reserved > 0)
          Wrap(
            children: <Widget>[
              Text('Without ', style: small),
              AmountText(reserved, sensitive: true, whole: true, style: small.copyWith(color: t.textPrimary)),
              Text(' reserved in your accounts', style: small),
            ],
          ),
        const SizedBox(height: 8),
        if (book.funds.isEmpty)
          const EmptyState(
            message: 'A fund sets part of your money aside, for a trip or an emergency. '
                'Nothing moves between accounts.',
          )
        else ...<Widget>[
          StackedColourBar(
            segments: <ColourSegment>[
              for (final Fund f in book.funds)
                ColourSegment(t.category(f.colorToken), book.balanceOf(f.id).toDouble(), f.name),
              ColourSegment(t.surfaceRaised, free.toDouble(), 'Free'),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Text('Set aside ', style: small),
              AmountText(book.setAside, sensitive: true, whole: true, style: small.copyWith(color: t.textPrimary)),
              const Spacer(),
              Text('Free ', style: small),
              AmountText(
                free,
                sensitive: true,
                whole: true,
                style: small.copyWith(color: free < 0 ? t.caution : t.textPrimary),
              ),
            ],
          ),
          if (free < 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('You have set aside more than you ${reserved > 0 ? 'can use' : 'have'}.', style: small.copyWith(color: t.caution)),
            ),
          const SizedBox(height: 12),
          for (final Fund f in book.funds) _FundRow(f, balance: book.balanceOf(f.id)),
          const SizedBox(height: 12),
          PrimaryKey(label: 'Set money aside', onTap: () => _push(context, const AllocateScreen())),
        ],
        const SizedBox(height: 12),
        GhostKey(label: 'New fund', onTap: () => _push(context, const FundFormScreen())),
      ],
    );
  }
}

class _FundRow extends ConsumerWidget {
  const _FundRow(this.fund, {required this.balance});
  final Fund fund;
  final int balance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final TextStyle small = PhoebeText.caption(t);
    final int? monthly = _needed(fund, balance, ref.watch(clockProvider)());
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => Haptics.light(),
        onTap: () => _push(context, FundScreen(fundId: fund.id)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Row(
            children: <Widget>[
              CategoryIconButton(icon: categoryIcon(fund.icon), color: t.category(fund.colorToken), size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(fund.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.headline(t).copyWith(fontSize: 15)),
                    if (fund.targetPaise == null)
                      Text('No target', style: small)
                    else if (balance >= fund.targetPaise!)
                      Text('Target reached', style: small)
                    else
                      Row(
                        children: <Widget>[
                          AmountText(monthly ?? fund.targetPaise!, sensitive: true, whole: true, style: small),
                          Text(monthly == null ? ' target' : ' a month', style: small),
                        ],
                      ),
                  ],
                ),
              ),
              AmountText(balance, sensitive: true, whole: true),
              if (fund.targetPaise != null) ...<Widget>[
                const SizedBox(width: 10),
                _Ring(balance / fund.targetPaise!, t.category(fund.colorToken), size: 26, stroke: 4),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring(this.fraction, this.color, {required this.size, required this.stroke});
  final double fraction;
  final Color color;
  final double size;
  final double stroke;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CircularProgressIndicator(
          value: fraction.clamp(0.0, 1.0),
          strokeWidth: stroke,
          strokeCap: StrokeCap.round,
          color: color,
          backgroundColor: context.tokens.surfaceRaised,
        ),
      );
}

/// One fund: what is in it, what it needs, and its history.
class FundScreen extends ConsumerWidget {
  const FundScreen({super.key, required this.fundId});
  final int fundId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final FundBook? book = ref.watch(fundsProvider).value;
    final Fund? f = book?.byId(fundId);
    if (book == null || f == null) return Scaffold(backgroundColor: t.bg);
    final int balance = book.balanceOf(f.id);
    final int? monthly = _needed(f, balance, ref.watch(clockProvider)());
    final FundsRepository repo = ref.read(fundsRepositoryProvider);
    final TextStyle small = PhoebeText.label(t);

    Future<void> run(Future<void> Function() change) async {
      try {
        await change();
        await Haptics.success();
      } on ArgumentError catch (e) {
        Haptics.heavy();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${e.message}')));
        }
      }
    }

    Future<void> add() async {
      final int? p = await askAmount(context, title: 'Add to ${f.name}', save: 'Add money', now: monthly);
      if (p != null && p > 0) await run(() => repo.add(f.id, p));
    }

    Future<void> takeOut() async {
      final int? p = await askAmount(context, title: 'Take out of ${f.name}', save: 'Take out');
      if (p != null && p > 0) await run(() => repo.takeOut(f.id, p));
    }

    Future<void> move() async {
      final List<Fund> others = book.funds.where((Fund x) => x.id != f.id).toList();
      final int? to = await showPicker<int>(
        context,
        title: 'Move to',
        options: <PickerOption<int>>[
          for (final Fund x in others)
            PickerOption<int>(
              value: x.id,
              label: x.name,
              leading: CategoryIconButton(icon: categoryIcon(x.icon), color: t.category(x.colorToken), size: 36),
            ),
        ],
      );
      if (to == null || !context.mounted) return;
      final int? p = await askAmount(context, title: 'Move to ${book.byId(to)!.name}', save: 'Move');
      if (p != null && p > 0) await run(() => repo.move(from: f.id, to: to, paise: p));
    }

    Widget round(IconData icon, String label, VoidCallback onTap) => Semantics(
          button: true,
          label: label,
          child: RaisedSurface(
            radius: 24,
            width: Dim.minTouch,
            height: Dim.minTouch,
            haptic: HapticKind.selection,
            onTap: onTap,
            child: Center(child: Icon(icon, size: 20, color: t.textPrimary)),
          ),
        );

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                round(LucideIcons.arrowLeft, 'Back', () => Navigator.of(context).pop()),
                const SizedBox(width: 12),
                Expanded(child: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.title(t))),
                EyeButton(onRequestReveal: () => requestReveal(context, ref)),
                const SizedBox(width: 8),
                round(LucideIcons.pencil, 'Edit fund', () => _push(context, FundFormScreen(existing: f))),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                if (f.targetPaise != null) ...<Widget>[
                  _Ring(balance / f.targetPaise!, t.category(f.colorToken), size: 72, stroke: 9),
                  const SizedBox(width: 18),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('In this fund', style: small),
                      FittedBox(fit: BoxFit.scaleDown, child: HeroAmount(balance, sensitive: true)),
                      if (f.targetPaise != null)
                        Wrap(
                          children: <Widget>[
                            Text('of ', style: small),
                            AmountText(f.targetPaise!, sensitive: true, whole: true, style: small),
                            Text(' · ${(balance * 100 / f.targetPaise!).clamp(0, 100).floor()}%', style: small),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (monthly != null && monthly > 0) ...<Widget>[
              const SizedBox(height: 8),
              Wrap(
                children: <Widget>[
                  AmountText(monthly, sensitive: true, whole: true, style: small.copyWith(color: t.textPrimary)),
                  Text(' a month reaches it by ${fullDateLabel(f.targetDate!)}', style: small),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(child: PrimaryKey(label: 'Add money', height: 46, onTap: add)),
                const SizedBox(width: 8),
                Expanded(child: GhostKey(label: 'Take out', height: 46, onTap: takeOut)),
                if (book.funds.length > 1) ...<Widget>[
                  const SizedBox(width: 8),
                  Expanded(child: GhostKey(label: 'Move', height: 46, onTap: move)),
                ],
              ],
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'History'),
            if (book.of(f.id).isEmpty) Text('Nothing yet.', style: small),
            for (final FundEntry e in book.of(f.id)) _EntryRow(e, book),
          ],
        ),
      ),
    );
  }
}

class _EntryRow extends ConsumerWidget {
  const _EntryRow(this.entry, this.book);
  final FundEntry entry;
  final FundBook book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhoebeTokens t = context.tokens;
    final bool into = entry.type == FundEntryType.deposit || entry.type == FundEntryType.transferIn;
    final String? other = entry.counterpartFundId == null ? null : book.byId(entry.counterpartFundId!)?.name;
    final TxnView? paid = entry.transactionId == null
        ? null
        : ref.watch(_paymentProvider(entry.transactionId!)).value;
    final String title = switch (entry.type) {
      FundEntryType.deposit => entry.note.isEmpty ? 'Added' : entry.note,
      FundEntryType.withdrawal => 'Taken out',
      FundEntryType.spend => paid == null ? 'Paid' : txnTitle(paid),
      FundEntryType.transferIn => other == null ? 'Moved in' : 'From $other',
      FundEntryType.transferOut => other == null ? 'Moved out' : 'To $other',
    };
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: paid == null ? null : (_) => Haptics.light(),
      onTap: paid == null ? null : () => showTxnDetail(context, paid.txn.id),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.headline(t).copyWith(fontSize: 15)),
                  Text(
                    '${entry.type == FundEntryType.spend ? 'Paid from this fund · ' : ''}${dayMonthLabel(entry.occurredAt)}',
                    style: PhoebeText.caption(t),
                  ),
                ],
              ),
            ),
            AmountText(entry.amountPaise, credit: into, sensitive: true, whole: true),
          ],
        ),
      ),
    );
  }
}

final _paymentProvider = StreamProvider.autoDispose.family<TxnView?, int>(
  (Ref ref, int id) => ref.watch(transactionsRepositoryProvider).watchOne(id),
);

/// Puts money into several funds at once, starting from what each needs this
/// month (mock fund-allocate.html). Nothing happens until Confirm.
class AllocateScreen extends ConsumerStatefulWidget {
  const AllocateScreen({super.key});

  @override
  ConsumerState<AllocateScreen> createState() => _AllocateScreenState();
}

class _AllocateScreenState extends ConsumerState<AllocateScreen> {
  static const int _step = 50000;
  final Map<int, int> _amounts = <int, int>{};

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final FundBook? book = ref.watch(fundsProvider).value;
    final List<AccountSummary>? accounts = ref.watch(accountSummariesProvider).value;
    if (book == null || accounts == null) return Scaffold(backgroundColor: t.bg);
    final int now = ref.watch(clockProvider)();
    for (final Fund f in book.funds) {
      _amounts.putIfAbsent(f.id, () => _needed(f, book.balanceOf(f.id), now) ?? 0);
    }
    final int sum = _amounts.values.fold<int>(0, (int a, int b) => a + b);
    final int left = moneyYouCanUse(accounts) - book.setAside - sum;

    Widget step(IconData icon, String label, VoidCallback onTap) => Semantics(
          button: true,
          label: label,
          child: RaisedSurface(
            radius: 24,
            width: Dim.minTouch,
            height: Dim.minTouch,
            haptic: HapticKind.selection,
            onTap: onTap,
            child: Center(child: Icon(icon, size: 18, color: t.textPrimary)),
          ),
        );

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                step(LucideIcons.arrowLeft, 'Back', () => Navigator.of(context).pop()),
                const SizedBox(width: 12),
                Expanded(child: Text('Set money aside', style: PhoebeText.title(t))),
                EyeButton(onRequestReveal: () => requestReveal(context, ref)),
              ],
            ),
            const SizedBox(height: 10),
            Text('Starts from what each fund needs this month. Change anything.', style: PhoebeText.label(t)),
            const SizedBox(height: 10),
            for (final Fund f in book.funds)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: <Widget>[
                    CategoryIconButton(icon: categoryIcon(f.icon), color: t.category(f.colorToken), size: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.headline(t).copyWith(fontSize: 15)),
                    ),
                    step(LucideIcons.minus, 'Less for ${f.name}',
                        () => setState(() => _amounts[f.id] = (_amounts[f.id]! - _step).clamp(0, 1 << 50))),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () async {
                        final int? p = await askAmount(context, title: f.name, save: 'Set', now: _amounts[f.id]);
                        if (p != null) setState(() => _amounts[f.id] = p);
                      },
                      child: SizedBox(
                        width: 84,
                        height: Dim.minTouch,
                        // What is typed here is not a balance, so it shows.
                        child: Center(
                          child: FittedBox(child: AmountText(_amounts[f.id]!, whole: true)),
                        ),
                      ),
                    ),
                    step(LucideIcons.plus, 'More for ${f.name}', () => setState(() => _amounts[f.id] = _amounts[f.id]! + _step)),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(child: Text('Still free after this', style: PhoebeText.label(t))),
                AmountText(left, sensitive: true, whole: true, color: left < 0 ? t.caution : null),
              ],
            ),
            const SizedBox(height: 16),
            PrimaryKey(
              label: 'Confirm',
              onTap: sum == 0
                  ? null
                  : () async {
                      await ref.read(fundsRepositoryProvider).allocate(_amounts);
                      await Haptics.success();
                      if (context.mounted) Navigator.of(context).pop();
                    },
            ),
          ],
        ),
      ),
    );
  }
}

/// On a payment: the fund that paid for it, or a way to choose one.
Future<void> pickFundFor(BuildContext context, WidgetRef ref, TxnView v) async {
  final PhoebeTokens t = context.tokens;
  final FundBook? book = ref.read(fundsProvider).value;
  if (book == null) return;
  final int? paid = book.paidFor(v.txn.id)?.fundId;
  final int? f = await showPicker<int>(
    context,
    title: 'Pay from a fund',
    selected: paid ?? 0,
    options: <PickerOption<int>>[
      const PickerOption<int>(value: 0, label: 'Not from a fund'),
      for (final Fund f in book.funds)
        PickerOption<int>(
          value: f.id,
          label: f.name,
          leading: CategoryIconButton(icon: categoryIcon(f.icon), color: t.category(f.colorToken), size: 36),
        ),
    ],
  );
  if (f == null) return;
  final FundsRepository repo = ref.read(fundsRepositoryProvider);
  f == 0 ? await repo.unpay(v.txn.id) : await repo.pay(f, v.txn.id);
  await Haptics.success();
}
