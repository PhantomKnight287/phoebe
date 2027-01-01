import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/account_label.dart';
import '../../data/db/database.dart';
import '../../data/repositories/accounts_repository.dart';
import '../../data/repositories/transit_repository.dart';
import '../../domain/credit/limits.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/amounts.dart';
import '../../ui/widgets/header.dart';
import '../../ui/widgets/privacy.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../../ui/widgets/sheet.dart';
import '../transactions/txn_list_page.dart';
import '../funds/funds.dart';
import '../privacy/reveal.dart';
import '../common/account_logo.dart';
import 'add_account_screen.dart';

/// Tab 4: Accounts | Funds.
class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  int _segment = 0;

  void _add() => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AddAccountScreen()),
      );

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final AsyncValue<List<AccountSummary>> summaries = ref.watch(accountSummariesProvider);
    final int now = ref.watch(clockProvider)();

    return SafeArea(
      bottom: false,
      child: Column(
        children: <Widget>[
          ScreenHeader(
            title: 'Accounts',
            trailing: <Widget>[
              EyeButton(onRequestReveal: () => requestReveal(context, ref)),
              Semantics(
                button: true,
                label: 'Add account',
                child: RaisedSurface(
                  radius: 24,
                  width: Dim.minTouch,
                  height: Dim.minTouch,
                  haptic: HapticKind.selection,
                  onTap: _add,
                  child: Center(child: Icon(LucideIcons.plus, size: 20, color: t.textPrimary)),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Dim.screenPad, 10, Dim.screenPad, 8),
            child: PhoebeSegmented(
              labels: const <String>['Accounts', 'Funds'],
              selected: _segment,
              onChanged: (int i) => setState(() => _segment = i),
            ),
          ),
          Expanded(
            child: _segment == 1
                ? const FundsTab()
                : summaries.when(
                    skipLoadingOnReload: true,
                    loading: () => const SizedBox.shrink(),
                    error: (Object e, StackTrace s) =>
                        const Center(child: EmptyState(message: 'Could not load accounts.')),
                    data: (List<AccountSummary> all) {
                      final List<AccountEntry> list = groupEntries(all);
                      if (list.isEmpty) {
                        return Center(
                          child: EmptyState(
                            message: 'No accounts yet. Add your bank, card, wallet or cash.',
                            actionLabel: 'Add account',
                            onAction: _add,
                          ),
                        );
                      }
                      return _list(t, list, now);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  /// Unused for this long, an account folds away.
  static const int _quietMs = 90 * dayMs;
  bool _showQuiet = false;

  /// Shared limits whose cards are showing.
  final Set<int> _openLines = <int>{};

  Widget _list(PhoebeTokens t, List<AccountEntry> all, int now) {
    bool quiet(AccountEntry e) {
      final int? last = e.members
          .map((AccountSummary m) => m.lastUsedAt)
          .nonNulls
          .fold<int?>(null, (int? a, int b) => a == null || b > a ? b : a);
      return last != null && last < now - _quietMs;
    }

    final List<AccountEntry> used = all.where((AccountEntry e) => !quiet(e)).toList();
    final List<AccountEntry> old = all.where(quiet).toList();
    Widget row(AccountEntry e) => _AccountRow(
          e,
          now: now,
          open: e.line != null && _openLines.contains(e.line!.id),
          onToggle: () => setState(() {
            if (!_openLines.remove(e.line!.id)) _openLines.add(e.line!.id);
          }),
          onOpen: (int id) => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => AccountScreen(accountId: id)),
          ),
        );
    List<Widget> section(String title, Iterable<AccountEntry> entries) => entries.isEmpty
        ? const <Widget>[]
        : <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 2),
              child: Text(title, style: PhoebeText.label(t).copyWith(fontWeight: FontWeight.w600)),
            ),
            for (final AccountEntry e in entries) row(e),
          ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(Dim.screenPad, 0, Dim.screenPad, 24),
      children: <Widget>[
        ...section('Money you have', used.where((AccountEntry e) => !e.isCard)),
        ...section('Credit cards', used.where((AccountEntry e) => e.isCard)),
        if (old.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => Haptics.selection(),
              onTap: () => setState(() => _showQuiet = !_showQuiet),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Dim.minTouch),
                child: Row(
                  children: <Widget>[
                    Text('Not used lately (${old.length})', style: PhoebeText.label(t).copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(width: 4),
                    Icon(_showQuiet ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 16, color: t.textSecondary),
                  ],
                ),
              ),
            ),
          ),
          if (_showQuiet) ...old.map(row),
        ],
      ],
    );
  }
}

/// "updated today", "updated 5 days ago": when a metro card was last read.
String updatedLabel(int at, int now) => switch ((istStartOfDay(now) - istStartOfDay(at)) ~/ dayMs) {
      <= 0 => 'updated today',
      1 => 'updated yesterday',
      final int n => 'updated $n days ago',
    };

/// One account, or one shared credit limit that opens into its cards.
class _AccountRow extends StatelessWidget {
  const _AccountRow(this.entry, {required this.now, required this.onOpen, required this.open, required this.onToggle});
  final AccountEntry entry;
  final int now;
  final ValueChanged<int> onOpen;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final bool shared = entry.members.length > 1;
    final Account a = entry.first.account;
    final CardStanding card = entry.standing;
    final int? due = entry.dueDay == null ? null : daysUntilDayOfMonth(now, entry.dueDay!);
    final bool paid = due != null && entry.billPaid(now);
    final String dueText = switch (due) {
      null => '',
      _ when paid => 'bill paid',
      0 => 'due today',
      1 => 'due in 1 day',
      final int n => 'due in $n days',
    };
    final Color? dueColour = due != null && due <= 5 && !paid ? t.caution : null;
    final int spent = entry.members.fold<int>(0, (int s, AccountSummary m) => s + m.spentThisMonthPaise);
    final TextStyle small = PhoebeText.caption(t);
    final TransitCard? transit = entry.first.transit;
    return Column(
      children: <Widget>[
        _tappable(
          onTap: shared ? onToggle : () => onOpen(a.id),
          expanded: shared ? open : null,
          child: Row(
            children: <Widget>[
              AccountLogo(a),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            shared
                                ? lineName(entry.line!, <Account>[for (final AccountSummary m in entry.members) m.account])
                                : accountLabel(a),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PhoebeText.headline(t).copyWith(fontSize: 15),
                          ),
                        ),
                        if (shared) ...<Widget>[
                          const SizedBox(width: 4),
                          Icon(open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 16, color: t.textSecondary),
                        ],
                      ],
                    ),
                    Wrap(
                      children: <Widget>[
                        if (shared) Text('${entry.members.length} cards · ', style: small),
                        AmountText(spent, whole: true, style: small),
                        Text(' this month', style: small),
                        if (transit != null) Text(' · ${updatedLabel(transit.readAt, now)}', style: small),
                        if (due != null && !shared)
                          Text(
                            ' · $dueText',
                            style: small.copyWith(color: dueColour),
                          ),
                      ],
                    ),
                    // The line above is full with the number of cards.
                    if (due != null && shared)
                      Text(
                        '${dueText[0].toUpperCase()}${dueText.substring(1)}',
                        style: small.copyWith(color: dueColour),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  if (entry.isCard && card.owed == null && card.left == null)
                    // No number rather than a wrong one.
                    Text('Not known yet', style: small)
                  else ...<Widget>[
                    AmountText(
                      entry.isCard ? card.owed ?? card.left! : entry.first.balancePaise,
                      sensitive: true,
                      whole: true,
                      style: PhoebeText.amount(t).copyWith(fontSize: 15),
                    ),
                    if (!entry.isCard && a.reservePaise > 0)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          AmountText(
                            entry.first.usablePaise,
                            sensitive: true,
                            whole: true,
                            style: small.copyWith(color: entry.first.belowReserve ? t.caution : null),
                          ),
                          Text(' usable', style: small),
                        ],
                      )
                    else if (!entry.isCard)
                      Text('balance', style: small)
                    else if (card.owed == null)
                      Text('left', style: small)
                    else if (card.left == null)
                      Text('owed', style: small)
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text('owed · ', style: small),
                          AmountText(card.left!, sensitive: true, whole: true, style: small),
                          Text(' left', style: small),
                        ],
                      ),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (shared && open)
          for (final AccountSummary m in entry.members)
            _tappable(
              onTap: () => onOpen(m.account.id),
              minHeight: Dim.minTouch,
              child: Padding(
                padding: const EdgeInsets.only(left: 48),
                child: Row(
                  children: <Widget>[
                    AccountLogo(m.account, size: 28, network: true),
                    const SizedBox(width: 10),
                    // Together, so a long name gets all the room there is.
                    Expanded(
                      child: Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              cardName(m.account),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: PhoebeText.body(t),
                            ),
                          ),
                          if ((m.account.last4 ?? '').isNotEmpty) ...<Widget>[
                            const SizedBox(width: 6),
                            Text('••${m.account.last4}', style: small),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // One bill covers them all, so only spending is per card.
                    AmountText(m.spentThisMonthPaise, whole: true, style: PhoebeText.body(t)),
                    Text(' this month', style: small),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  static Widget _tappable({required VoidCallback onTap, required Widget child, double minHeight = 58, bool? expanded}) => Semantics(
        button: true,
        expanded: expanded,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => Haptics.light(),
          onTap: onTap,
          child: ConstrainedBox(constraints: BoxConstraints(minHeight: minHeight), child: child),
        ),
      );
}
