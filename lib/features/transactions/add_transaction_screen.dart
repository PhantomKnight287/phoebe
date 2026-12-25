import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/enums.dart';
import '../../domain/money.dart';
import '../../domain/spend/counts_in.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import 'note_sheet.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rolling_amount.dart';
import '../../ui/widgets/rows.dart';
import '../../ui/widgets/sheet.dart';
import '../accounts/account_form_screen.dart';
import '../common/account_logo.dart';
import '../common/counts_in_picker.dart';
import '../common/txn_format.dart';
import '../../ui/showcase.dart';

/// Dime-style keypad entry (plan §9, mock add.html). With [existing] it edits
/// that transaction: amount, time, account, category and note (not direction).
class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key, this.existing});

  final TxnView? existing;

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  /// How long the saved amount takes to fly off.
  static const Duration _sendOff = Duration(milliseconds: 320);

  static const List<String> _types = <String>['Expense', 'Income', 'Transfer'];

  int _type = 0;
  String _amount = '';

  /// Showing the app to someone, and this is the stored amount, not one just
  /// typed.
  bool get _hideAmount =>
      Showcase.on.value && _editing && _amount == _paiseToInput(widget.existing!.txn.amountPaise);

  /// Null: the month it is paid in.
  CountsIn? _countsIn;
  String _note = '';
  int? _categoryId;
  int? _accountId;
  int? _toAccountId;
  late int _occurredAt;
  bool _saving = false;

  /// Goes up each time a key is refused; the amount shakes its head.
  int _refused = 0;

  /// Saved: the amount is on its way out.
  bool _sent = false;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final TxnView? e = widget.existing;
    _occurredAt = ref.read(clockProvider)();
    if (e != null) {
      _type = e.txn.kind == TxnKind.transfer
          ? 2
          : (e.txn.direction == TxnDirection.credit ? 1 : 0);
      _amount = _paiseToInput(e.txn.amountPaise);
      _note = e.txn.note;
      _categoryId = e.txn.categoryId;
      _accountId = e.txn.accountId;
      _occurredAt = e.txn.occurredAt;
      _countsIn = e.countsIn;
    }
  }

  static String _paiseToInput(int paise) {
    final int r = paise ~/ 100;
    final int p = paise % 100;
    return p == 0 ? '$r' : '$r.${p.toString().padLeft(2, '0')}';
  }

  int get _paise => parseRupeesToPaise(_amount) ?? 0;

  void _key(String k) {
    if (_saving) return;
    final String before = _amount;
    String next = before;
    if (k == '⌫') {
      next = before.isEmpty ? '' : before.substring(0, before.length - 1);
    } else if (k == '.') {
      if (!before.contains('.')) next = before.isEmpty ? '0.' : '$before.';
    } else {
      final String longer = before == '0' ? k : '$before$k';
      // Keep it a valid amount: at most 9 whole digits and 2 decimals.
      if (parseRupeesToPaise(longer) != null) next = longer;
    }
    final bool refused = next == before && !(k == '0' && before == '0');
    refused ? Haptics.heavy() : Haptics.light();
    setState(() {
      _amount = next;
      if (refused) _refused++;
    });
  }

  void _clear() {
    if (_saving || _amount.isEmpty) return;
    Haptics.medium();
    setState(() => _amount = '');
  }

  bool get _canSave {
    if (_paise <= 0 || _saving) return false;
    if (_accountId == null) return false;
    if (_type == 2 && !_editing) return _toAccountId != null && _toAccountId != _accountId;
    return true;
  }

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    final TransactionsRepository repo = ref.read(transactionsRepositoryProvider);
    try {
      if (_editing) {
        await repo.updateFields(
          widget.existing!.txn.id,
          amountPaise: _paise,
          occurredAt: _occurredAt,
          accountId: _accountId,
          categoryId: _categoryId,
          clearCategory: _categoryId == null,
          note: _note.trim(),
        );
        if (_type == 0) await repo.setCountsIn(widget.existing!.txn.id, _countsIn);
      } else if (_type == 2) {
        await repo.addTransfer(
          fromId: _accountId!,
          toId: _toAccountId!,
          amountPaise: _paise,
          occurredAt: _occurredAt,
          note: _note.trim(),
        );
      } else {
        await repo.add(NewTransaction(
          accountId: _accountId!,
          direction: _type == 1 ? TxnDirection.credit : TxnDirection.debit,
          amountPaise: _paise,
          occurredAt: _occurredAt,
          kind: _type == 1 ? TxnKind.income : TxnKind.expense,
          categoryId: _categoryId,
          note: _note.trim(),
          countsIn: _type == 0 ? _countsIn : null,
        ));
      }
      if (mounted) refreshTransactions(ProviderScope.containerOf(context, listen: false));
      if (!mounted) return;
      final bool still = MediaQuery.disableAnimationsOf(context);
      setState(() => _sent = true);
      await Future.wait(<Future<void>>[
        Haptics.success(),
        if (!still) Future<void>.delayed(_sendOff),
      ]);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      Haptics.heavy();
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickCategory(List<Category> cats) async {
    final PhoebeTokens t = context.tokens;
    final int? picked = await showPicker<int>(
      context,
      title: 'Category',
      selected: _categoryId,
      options: <PickerOption<int>>[
        for (final Category c in cats)
          PickerOption<int>(
            value: c.id,
            label: c.name,
            leading: CategoryIconButton(
              icon: categoryIcon(c.icon),
              color: t.category(c.colorToken),
              size: 36,
            ),
          ),
      ],
    );
    if (picked != null) setState(() => _categoryId = picked);
  }

  Future<void> _pickAccount(List<Account> accounts, {required bool to}) async {
    final int? picked = await showPicker<int>(
      context,
      title: to ? 'To account' : (_type == 2 ? 'From account' : 'Account'),
      selected: to ? _toAccountId : _accountId,
      options: <PickerOption<int>>[
        for (final Account a in accounts)
          if (!to || a.id != _accountId)
            PickerOption<int>(value: a.id, label: accountLabel(a), leading: AccountLogo(a)),
      ],
    );
    if (picked != null) {
      setState(() {
        if (to) {
          _toAccountId = picked;
        } else {
          _accountId = picked;
          if (_toAccountId == picked) _toAccountId = null;
        }
      });
    }
  }

  Future<void> _pickTime() async {
    final DateTime w = istWall(_occurredAt);
    final DateTime? d = await showDatePicker(
      context: context,
      initialDate: DateTime(w.year, w.month, w.day),
      firstDate: DateTime(2020),
      lastDate: DateTime(w.year + 1),
    );
    if (d == null || !mounted) return;
    final TimeOfDay? tod = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: w.hour, minute: w.minute),
    );
    if (tod == null) return;
    setState(() => _occurredAt = fromIst(d.year, d.month, d.day, tod.hour, tod.minute));
  }

  Future<void> _pickCountsIn() async {
    final CountsInChoice? c = await pickCountsIn(
      context,
      paid: MonthRange.containing(_occurredAt),
      now: _countsIn,
      paise: _hideAmount ? 0 : _paise,
    );
    if (c != null && mounted) setState(() => _countsIn = c.value);
  }

  Future<void> _editNote() async {
    if (_editing && showText(_note) != _note) return Haptics.heavy();
    final String? result = await showNoteEditor(context, _note, saveLabel: 'Done');
    if (result != null && mounted) setState(() => _note = result);
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final List<Account> accounts =
        ref.watch(activeAccountsProvider).value ?? const <Account>[];
    final bool accountsLoaded = ref.watch(activeAccountsProvider).hasValue;
    final List<Category> cats = ref.watch(categoriesProvider).value ?? const <Category>[];

    // Default to the first account so a one-account user never has to pick.
    if (_accountId == null && accounts.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _accountId == null) setState(() => _accountId = accounts.first.id);
      });
    }

    final Account? from = _find(accounts, _accountId);
    final Account? to = _find(accounts, _toAccountId);
    final Category? cat = _find2(cats, _categoryId);

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dim.screenPad),
          child: Column(
            children: <Widget>[
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  _RoundButton(
                    icon: LucideIcons.x,
                    label: 'Close',
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _editing
                        ? Center(child: Text('Edit ${_types[_type].toLowerCase()}', style: PhoebeText.title(t)))
                        : PhoebeSegmented(
                            labels: _types,
                            selected: _type,
                            onChanged: (int i) => setState(() {
                              _type = i;
                              if (i == 2) _categoryId = null;
                            }),
                          ),
                  ),
                  const SizedBox(width: 52),
                ],
              ),
              if (accountsLoaded && accounts.isEmpty)
                Expanded(child: _NoAccounts(onAdd: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AccountFormScreen()),
                )))
              else ...<Widget>[
                Expanded(
                  flex: 3,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text('Amount', style: PhoebeText.label(t)),
                          Semantics(
                            label: _hideAmount ? 'Amount hidden' : 'Amount ${_amount.isEmpty ? '0' : _amount} rupees',
                            excludeSemantics: true,
                            // Money out leaves upwards, money in drops into the pocket.
                            child: AnimatedSlide(
                              duration: _sendOff,
                              curve: Curves.easeInBack,
                              offset: _sent ? Offset(0, _type == 1 ? 2.2 : -2.2) : Offset.zero,
                              child: AnimatedScale(
                                duration: _sendOff,
                                curve: Curves.easeInCubic,
                                scale: _sent ? 0.4 : 1,
                                child: AnimatedOpacity(
                                  duration: _sendOff,
                                  curve: const Interval(0.5, 1),
                                  opacity: _sent ? 0 : 1,
                                  child: _hideAmount
                                      ? Text(maskedAmount, style: PhoebeText.hero(t).copyWith(fontSize: 60, height: 1.1))
                                      : RollingAmount(
                                          raw: _amount,
                                          shakes: _refused,
                                          style: const TextStyle(fontSize: 60, height: 1.1),
                                        ),
                                ),
                              ),
                            ),
                          ),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _editNote,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Text(
                                _note.isEmpty ? 'Add a note' : showText(_note),
                                style: PhoebeText.body(t).copyWith(
                                  color: _note.isEmpty ? t.textTertiary : t.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    if (_type != 2)
                      RaisedPill(
                        label: cat?.name ?? 'Category',
                        accent: cat != null,
                        onTap: () => _pickCategory(cats),
                      ),
                    RaisedPill(
                      label: from == null
                          ? 'Account'
                          : (_type == 2 ? 'From ${accountLabel(from)}' : accountLabel(from)),
                      onTap: () => _pickAccount(accounts, to: false),
                    ),
                    if (_type == 2 && !_editing)
                      RaisedPill(
                        label: to == null ? 'To account' : 'To ${accountLabel(to)}',
                        accent: to != null,
                        onTap: () => _pickAccount(accounts, to: true),
                      ),
                    RaisedPill(
                      label: whenLabel(_occurredAt, ref.read(clockProvider)()),
                      onTap: _pickTime,
                    ),
                    if (_type == 0)
                      RaisedPill(
                        label: 'Counts in ${_countsIn?.label ?? MonthRange.containing(_occurredAt).label}',
                        accent: _countsIn != null,
                        onTap: _pickCountsIn,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  flex: 6,
                  child: _Keypad(onKey: _key, onClear: _clear),
                ),
                const SizedBox(height: 10),
                PrimaryKey(
                  done: _sent,
                  label: _editing
                      ? 'Save changes'
                      : (_type == 0 ? 'Add expense' : (_type == 1 ? 'Add income' : 'Add transfer')),
                  onTap: _canSave ? _save : null,
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static Account? _find(List<Account> l, int? id) {
    for (final Account a in l) {
      if (a.id == id) return a;
    }
    return null;
  }

  static Category? _find2(List<Category> l, int? id) {
    for (final Category c in l) {
      if (c.id == id) return c;
    }
    return null;
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onKey, required this.onClear});
  final void Function(String) onKey;

  /// Holding ⌫.
  final VoidCallback onClear;

  static const List<List<String>> _rows = <List<String>>[
    <String>['1', '2', '3'],
    <String>['4', '5', '6'],
    <String>['7', '8', '9'],
    <String>['.', '0', '⌫'],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        for (int r = 0; r < _rows.length; r++) ...<Widget>[
          if (r > 0) const SizedBox(height: 8),
          Expanded(
            child: Row(
              children: <Widget>[
                for (int c = 0; c < 3; c++) ...<Widget>[
                  if (c > 0) const SizedBox(width: 8),
                  Expanded(child: _DigitKey(label: _rows[r][c], onKey: onKey, onClear: onClear)),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// A key that squashes under the finger, lights up and springs back while the
/// light fades. The point and ⌫ have no tile, so the digits stand out. The
/// haptic comes with the digit, since a refused one feels different.
class _DigitKey extends StatefulWidget {
  const _DigitKey({required this.label, required this.onKey, required this.onClear});
  final String label;
  final void Function(String) onKey;
  final VoidCallback onClear;

  @override
  State<_DigitKey> createState() => _DigitKeyState();
}

class _DigitKeyState extends State<_DigitKey> {
  bool _down = false;
  void _press(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final bool delete = widget.label == '⌫';
    final bool digit = !delete && widget.label != '.';
    final Color ink = _down ? t.onAccentFill : (digit ? t.textPrimary : t.textSecondary);
    final bool still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: delete ? 'Delete' : (widget.label == '.' ? 'Decimal point' : widget.label),
      onTap: () => widget.onKey(widget.label),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        onTap: () => widget.onKey(widget.label),
        onLongPress: delete ? widget.onClear : null,
        child: AnimatedScale(
          // In fast, out with a little spring.
          scale: _down && !still ? 0.9 : 1,
          duration: Duration(milliseconds: _down ? 50 : 220),
          curve: _down ? Curves.easeOut : Curves.easeOutBack,
          child: AnimatedContainer(
            // A quick tap must still be seen, so the light outlasts the finger.
            duration: Duration(milliseconds: _down || still ? 0 : 380),
            curve: Curves.easeOut,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _down ? t.accentFill : (digit ? t.surface : t.surface.withValues(alpha: 0)),
              borderRadius: BorderRadius.circular(24),
            ),
            child: delete
                ? Icon(LucideIcons.delete, size: 26, color: ink)
                : Text(
                    widget.label,
                    style: PhoebeText.title(t).copyWith(fontSize: digit ? 30 : 34, fontWeight: FontWeight.w600, color: ink),
                  ),
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Semantics(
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
  }
}

class _NoAccounts extends StatelessWidget {
  const _NoAccounts({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: EmptyState(
        message: 'Add an account first, then you can record money in and out.',
        actionLabel: 'Add account',
        onAction: onAdd,
      ),
    );
  }
}
