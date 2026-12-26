import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/account_label.dart';
import '../../data/db/database.dart';
import '../../domain/enums.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/raised.dart';
import '../common/account_logo.dart';
import 'account_form_screen.dart';

/// What is being added, asked first so that each form is short.
class AddAccountScreen extends StatelessWidget {
  const AddAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget form) =>
        Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => form));
    return _Page(
      title: 'What are you adding?',
      children: <Widget>[
        for (final (IconData icon, String name, String what, Widget form) in <(IconData, String, String, Widget)>[
          (LucideIcons.landmark, 'Bank account', 'Savings, salary or current', const AccountFormScreen()),
          (LucideIcons.creditCard, 'Credit card', 'You spend now and pay a bill later',
              const AccountFormScreen(type: AccountType.creditCard)),
          (LucideIcons.nfc, 'Debit card', 'Spends straight from a bank account', const DebitCardScreen()),
          (LucideIcons.wallet, 'Wallet', 'Paytm, Amazon Pay, UPI Lite', const AccountFormScreen(type: AccountType.wallet)),
          (LucideIcons.banknote, 'Cash', 'Notes and coins you carry', const AccountFormScreen(type: AccountType.cash)),
        ])
          _Choice(
            leading: _Tile(icon),
            title: name,
            subtitle: what,
            onTap: () => open(form),
          ),
      ],
    );
  }
}

/// A debit card is only a number that spends from a bank account: no limit,
/// no bill, nothing owed.
class DebitCardScreen extends ConsumerStatefulWidget {
  const DebitCardScreen({super.key});

  @override
  ConsumerState<DebitCardScreen> createState() => _DebitCardScreenState();
}

class _DebitCardScreenState extends ConsumerState<DebitCardScreen> {
  final TextEditingController _last4 = TextEditingController();
  int? _bank;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _last4.dispose();
    super.dispose();
  }

  void _fail(String why) {
    Haptics.heavy();
    setState(() => _error = why);
  }

  Future<void> _save(List<Account> banks) async {
    final String last4 = _last4.text.trim();
    if (!RegExp(r'^\d{4}$').hasMatch(last4)) return _fail('Enter the last 4 digits on the card');
    final int? bank = _bank ?? (banks.length == 1 ? banks.single.id : null);
    if (bank == null) return _fail('Choose its bank account');
    setState(() => _saving = true);
    await ref.read(accountsRepositoryProvider).addDebitCard(last4: last4, bankId: bank);
    ref.read(inboxProcessorProvider).retryFailed().ignore();
    await Haptics.success();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final List<Account>? banks = ref
        .watch(activeAccountsProvider)
        .value
        ?.where((Account a) => a.type == AccountType.bank)
        .toList();
    return _Page(
      title: 'New debit card',
      children: <Widget>[
        if (banks != null && banks.isEmpty) ...<Widget>[
          Text('A debit card spends from a bank account, so add that first.', style: PhoebeText.body(t)),
          const SizedBox(height: 16),
          PrimaryKey(
            label: 'Add bank account',
            onTap: () => Navigator.of(context)
                .pushReplacement(MaterialPageRoute<void>(builder: (_) => const AccountFormScreen())),
          ),
        ] else if (banks != null) ...<Widget>[
          PhoebeTextField(
            controller: _last4,
            label: 'Last 4 digits',
            hint: '9473',
            keyboardType: TextInputType.number,
            maxLength: 4,
            autofocus: true,
          ),
          const SizedBox(height: 18),
          Text('Spends from', style: PhoebeText.label(t)),
          for (final Account b in banks)
            _Choice(
              leading: AccountLogo(b),
              title: accountLabel(b),
              selected: banks.length == 1 || b.id == _bank,
              onTap: () => setState(() => _bank = b.id),
            ),
          const SizedBox(height: 18),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(_error!, style: PhoebeText.label(t).copyWith(color: t.caution)),
            ),
          PrimaryKey(label: 'Add card', onTap: _saving ? null : () => _save(banks)),
        ],
      ],
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 24),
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
                Expanded(child: Text(title, style: PhoebeText.title(t))),
              ],
            ),
            const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: t.surfaceInset, borderRadius: BorderRadius.circular(Dim.radiusInput)),
      child: Icon(icon, size: 20, color: t.textPrimary),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.leading, required this.title, required this.onTap, this.subtitle, this.selected = false});
  final Widget leading;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => Haptics.light(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 62),
          child: Row(
            children: <Widget>[
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: PhoebeText.headline(t).copyWith(fontSize: 15)),
                    if (subtitle != null) Text(subtitle!, style: PhoebeText.caption(t)),
                  ],
                ),
              ),
              if (selected) Icon(LucideIcons.check, size: 18, color: t.accent),
            ],
          ),
        ),
      ),
    );
  }
}
