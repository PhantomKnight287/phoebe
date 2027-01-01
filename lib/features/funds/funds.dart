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
                    if (fund.targetPaise != null && balance < fund.targetPaise!) ...<Widget>[
                      const SizedBox(height: 6),
                      ProgressBar(fraction: balance / fund.targetPaise!, color: t.category(fund.colorToken), height: 4),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AmountText(balance, sensitive: true, whole: true),
            ],
          ),
        ),
      ),
    );
  }
}

/// What a fund holds and how far along it is, in the fund's own colour.
class _FundCard extends StatelessWidget {
  const _FundCard(this.fund, {required this.balance});
  final Fund fund;
  final int balance;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final Color colour = t.category(fund.colorToken);
    final int? target = fund.targetPaise;
    // On a coloured ground the usual grey is too weak.
    final TextStyle on = PhoebeText.body(t);
    final TextStyle strong = on.copyWith(fontWeight: FontWeight.w600);
    return RaisedSurface(
      color: Color.alphaBlend(colour.withValues(alpha: 0.18), t.surface),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              CategoryIconButton(icon: categoryIcon(fund.icon), color: colour, size: 44),
              const SizedBox(width: 12),
              Expanded(child: Text(fund.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: PhoebeText.title(t))),
            ],
          ),
          const SizedBox(height: 20),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: HeroAmount(balance, sensitive: true),
          ),
          const SizedBox(height: 4),
          if (target == null)
            Text('Set aside', style: on)
          else ...<Widget>[
            if (balance >= target)
              Text('Target reached', style: strong)
            else
              Wrap(
                children: <Widget>[
                  AmountText(target - balance, sensitive: true, whole: true, style: strong),
                  Text(' to go', style: on),
                ],
              ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: ProgressBar(
                    fraction: balance / target,
                    color: colour,
                    trackColor: t.bg.withValues(alpha: 0.5),
                    height: 10,
                  ),
                ),
                const SizedBox(width: 12),
                Text('${(balance * 100 / target).clamp(0, 100).floor()}%', style: strong),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One fact about a fund; with [onTap], it can be changed.
class _FactRow extends StatelessWidget {
  const _FactRow(this.label, this.value, {this.onTap});
  final String label;
  final Widget value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Semantics(
      button: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: onTap == null ? null : (_) => Haptics.light(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: <Widget>[
              Text(label, style: PhoebeText.body(t).copyWith(color: t.textSecondary)),
              const SizedBox(width: 16),
              Expanded(child: Align(alignment: Alignment.centerRight, child: value)),
              if (onTap != null) ...<Widget>[
                const SizedBox(width: 6),
                Icon(LucideIcons.chevronRight, size: 16, color: t.textTertiary),
              ],
            ],
          ),
        ),
      ),
    );
  }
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
    final List<FundEntry> entries = book.of(f.id).toList();
    // Newest first, so each one's balance is the last less what came later.
    final List<int> after = <int>[];
    for (int i = 0, b = balance; i < entries.length; i++) {
      after.add(b);
      b -= fundBalance(<(FundEntryType, int)>[(entries[i].type, entries[i].amountPaise)]);
    }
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

    final TextStyle value = PhoebeText.body(t).copyWith(fontWeight: FontWeight.w600);
    Widget words(String s) => Text(s, maxLines: 1, overflow: TextOverflow.ellipsis, style: value);
    Widget unset(String s) => Text(s, style: value.copyWith(color: t.accent));
    void edit() => _push(context, FundFormScreen(existing: f));
    final String? group = f.linkedGroupId == null
        ? null
        : ref.watch(groupsProvider).value?.groups.where((Group g) => g.id == f.linkedGroupId).firstOrNull?.name;
    final List<Widget> facts = <Widget>[
      _FactRow(
        'Target',
        f.targetPaise == null ? unset('Set a target') : AmountText(f.targetPaise!, sensitive: true, whole: true, style: value),
        onTap: edit,
      ),
      if (f.targetPaise != null && balance < f.targetPaise!)
        _FactRow('Target date', f.targetDate == null ? unset('Set a date') : words(fullDateLabel(f.targetDate!)), onTap: edit),
      if (monthly != null && monthly > 0)
        _FactRow('Save each month', AmountText(monthly, sensitive: true, whole: true, style: value)),
      _FactRow('Pays for', group == null ? unset('Link a group') : words(group), onTap: edit),
      if (entries.isNotEmpty) _FactRow('Started', words(fullDateLabel(entries.last.occurredAt))),
    ];

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                round(LucideIcons.arrowLeft, 'Back', () => Navigator.of(context).pop()),
                const Spacer(),
                EyeButton(onRequestReveal: () => requestReveal(context, ref)),
                const SizedBox(width: 8),
                round(LucideIcons.pencil, 'Edit fund', edit),
              ],
            ),
            const SizedBox(height: 16),
            _FundCard(f, balance: balance),
            const SizedBox(height: 12),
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
            const SizedBox(height: 24),
            RaisedCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (final (int i, Widget row) in facts.indexed) ...<Widget>[if (i > 0) const HairlineDivider(), row],
                ],
              ),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'History'),
            const SizedBox(height: 4),
            if (entries.isEmpty)
              Text('No activity yet.', style: small)
            else
              RaisedCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (final (int i, FundEntry e) in entries.indexed) ...<Widget>[
                      if (i > 0) const HairlineDivider(),
                      // With one entry it is the number above.
                      _EntryRow(e, book, after: entries.length == 1 ? null : after[i]),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EntryRow extends ConsumerWidget {
  const _EntryRow(this.entry, this.book, {this.after});
  final FundEntry entry;
  final FundBook book;

  /// What the fund held after it.
  final int? after;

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
        constraints: const BoxConstraints(minHeight: 64),
        child: Row(
          children: <Widget>[
            CategoryIconButton(
              icon: switch (entry.type) {
                FundEntryType.deposit => LucideIcons.plus,
                FundEntryType.withdrawal => LucideIcons.minus,
                FundEntryType.spend => LucideIcons.receipt,
                FundEntryType.transferIn || FundEntryType.transferOut => LucideIcons.arrowLeftRight,
              },
              color: t.textPrimary,
            ),
            const SizedBox(width: 12),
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
            const SizedBox(width: 12),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                AmountText(entry.amountPaise, credit: into, sensitive: true, whole: true),
                if (after != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text('Balance ', style: PhoebeText.caption(t)),
                      AmountText(after!, sensitive: true, whole: true, style: PhoebeText.caption(t)),
                    ],
                  ),
              ],
            ),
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
