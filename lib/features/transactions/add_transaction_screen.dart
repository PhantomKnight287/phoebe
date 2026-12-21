import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/enums.dart';
import '../../domain/money.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../../ui/widgets/sheet.dart';
import '../accounts/account_form_screen.dart';
import '../common/txn_format.dart';

/// Dime-style keypad entry (plan §9, mock add.html). With [existing] it edits
/// that transaction: amount, time, account, category and note (not direction).
class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key, this.existing});

  final TxnView? existing;

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  static const List<String> _types = <String>['Expense', 'Income', 'Transfer'];

  int _type = 0;
  String _amount = '';
  String _note = '';
  int? _categoryId;
  int? _accountId;
  int? _toAccountId;
  late int _occurredAt;
  bool _saving = false;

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
    }
  }

  static String _paiseToInput(int paise) {
    final int r = paise ~/ 100;
    final int p = paise % 100;
    return p == 0 ? '$r' : '$r.${p.toString().padLeft(2, '0')}';
  }

  int get _paise => parseRupeesToPaise(_amount) ?? 0;

  void _key(String k) {
    Haptics.light();
    setState(() {
      if (k == '⌫') {
        if (_amount.isNotEmpty) _amount = _amount.substring(0, _amount.length - 1);
        return;
      }
      if (k == '.') {
        if (_amount.contains('.')) return;
        _amount = _amount.isEmpty ? '0.' : '$_amount.';
        return;
      }
      final String next = (_amount == '0') ? k : '$_amount$k';
      // Keep it a valid amount: at most 9 whole digits and 2 decimals.
      if (parseRupeesToPaise(next) != null) _amount = next;
    });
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
        ));
      }
      await Haptics.success();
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
            PickerOption<int>(value: a.id, label: accountLabel(a)),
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

  Future<void> _editNote() async {
    final TextEditingController c = TextEditingController(text: _note);
    final String? result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SheetScaffold(
          title: 'Note',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              PhoebeTextField(
                controller: c,
                hint: 'What was it?',
                autofocus: true,
                maxLength: 120,
                textInputAction: TextInputAction.done,
                onSubmitted: (String v) => Navigator.of(ctx).pop(v),
              ),
              const SizedBox(height: 12),
              PrimaryKey(label: 'Done', onTap: () => Navigator.of(ctx).pop(c.text)),
            ],
          ),
        ),
      ),
    );
    c.dispose();
    if (result != null) setState(() => _note = result);
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final List<Account> accounts =
        ref.watch(activeAccountsProvider).asData?.value ?? const <Account>[];
    final bool accountsLoaded = ref.watch(activeAccountsProvider).hasValue;
    final List<Category> cats = ref.watch(categoriesProvider).asData?.value ?? const <Category>[];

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
                            label: 'Amount ${_amount.isEmpty ? '0' : _amount} rupees',
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: <Widget>[
                                Text('₹', style: PhoebeText.hero(t).copyWith(fontSize: 36, color: t.textSecondary)),
                                Text(
                                  _amount.isEmpty ? '0' : _amount,
                                  style: PhoebeText.hero(t).copyWith(
                                    fontSize: 64,
                                    height: 1.1,
                                    color: _amount.isEmpty ? t.textTertiary : t.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _editNote,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Text(
                                _note.isEmpty ? 'Add a note' : _note,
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
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  flex: 6,
                  child: _Keypad(onKey: _key),
                ),
                const SizedBox(height: 10),
                PrimaryKey(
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
  const _Keypad({required this.onKey});
  final void Function(String) onKey;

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
                  Expanded(child: _DigitKey(label: _rows[r][c], onKey: onKey)),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({required this.label, required this.onKey});
  final String label;
  final void Function(String) onKey;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Semantics(
      button: true,
      label: label == '⌫' ? 'Delete' : (label == '.' ? 'Decimal point' : label),
      excludeSemantics: true,
      child: RaisedSurface(
        radius: Dim.radiusKey,
        onTap: () => onKey(label),
        child: Center(
          child: label == '⌫'
              ? Icon(LucideIcons.delete, size: 24, color: t.textPrimary)
              : Text(label, style: PhoebeText.title(t).copyWith(fontSize: 24, fontWeight: FontWeight.w500)),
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
