import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/accounts_repository.dart';
import '../../domain/enums.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/accounts.dart';
import '../../ui/widgets/header.dart';
import '../../ui/widgets/privacy.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../../ui/widgets/sheet.dart';
import '../privacy/reveal.dart';
import 'account_form_screen.dart';

/// Tab 4: Accounts | Funds. Funds arrive with M7A, so that side is empty now.
class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  int _segment = 0;

  void _openForm([Account? a]) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => AccountFormScreen(existing: a)),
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
                  onTap: _openForm,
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
                ? const Center(
                    child: EmptyState(message: 'Funds, for money you set aside, are coming soon.'),
                  )
                : summaries.when(
                    loading: () => const SizedBox.shrink(),
                    error: (Object e, StackTrace s) =>
                        const Center(child: EmptyState(message: 'Could not load accounts.')),
                    data: (List<AccountSummary> list) {
                      if (list.isEmpty) {
                        return Center(
                          child: EmptyState(
                            message: 'No accounts yet. Add your bank, card, wallet or cash.',
                            actionLabel: 'Add account',
                            onAction: _openForm,
                          ),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 24),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (BuildContext c, int i) =>
                            _card(t, list[i], i, now),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _card(PhoebeTokens t, AccountSummary s, int index, int now) {
    final Account a = s.account;
    if (a.type == AccountType.creditCard) {
      final int limit = a.creditLimitPaise ?? 0;
      final double used = limit <= 0 ? 0 : (s.balancePaise / limit).clamp(0.0, 1.0);
      return CreditCardCard(
        name: a.name,
        last4: a.last4 ?? '',
        outstandingPaise: s.balancePaise,
        limitUsed: used,
        dueInDays: a.dueDay == null ? null : daysUntilDayOfMonth(now, a.dueDay!),
        onTap: () => _openForm(a),
      );
    }
    return AccountCard(
      name: a.name,
      last4: a.last4 == null || a.last4!.isEmpty ? _typeLabel(a.type) : '••${a.last4}',
      balancePaise: s.balancePaise,
      spentThisMonthPaise: s.spentThisMonthPaise,
      tint: t.bankTints[index % t.bankTints.length],
      onTap: () => _openForm(a),
    );
  }

  static String _typeLabel(AccountType t) => switch (t) {
    AccountType.bank => 'Bank',
    AccountType.creditCard => 'Card',
    AccountType.wallet => 'Wallet',
    AccountType.cash => 'Cash',
  };
}
