import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../domain/enums.dart';
import '../../domain/money.dart';
import '../../data/repositories/accounts_repository.dart';
import '../../data/repositories/credit_lines_repository.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/sheet.dart';

/// Add or edit an account. Editing keeps history: "Archive" hides the account
/// but never deletes its transactions.
class AccountFormScreen extends ConsumerStatefulWidget {
  const AccountFormScreen({super.key, this.existing});
  final Account? existing;

  @override
  ConsumerState<AccountFormScreen> createState() => _AccountFormScreenState();
}

const List<AccountType> _typeOrder = <AccountType>[
  AccountType.bank,
  AccountType.creditCard,
  AccountType.wallet,
  AccountType.cash,
];

class _AccountFormScreenState extends ConsumerState<AccountFormScreen> {
  late AccountType _type;
  final TextEditingController _name = TextEditingController();
  final TextEditingController _institution = TextEditingController();
  final TextEditingController _last4 = TextEditingController();
  final TextEditingController _cards = TextEditingController();
  final TextEditingController _opening = TextEditingController();
  final TextEditingController _limit = TextEditingController();
  final TextEditingController _statementDay = TextEditingController();
  final TextEditingController _dueDay = TextEditingController();
  String? _error;
  bool _saving = false;

  /// The shared limit this card is on. While set, the limit and days on this
  /// screen are the line's (plan §6.2).
  CreditLine? _line;

  bool get _editing => widget.existing != null;
  bool get _isCard => _type == AccountType.creditCard;

  @override
  void initState() {
    super.initState();
    final Account? a = widget.existing;
    _type = a?.type ?? AccountType.bank;
    if (a != null) {
      _name.text = a.name;
      _institution.text = a.institution;
      _last4.text = a.last4 ?? '';
      _opening.text = _rupees(a.openingBalancePaise);
      _limit.text = a.creditLimitPaise == null ? '' : _rupees(a.creditLimitPaise!);
      _statementDay.text = a.statementDay?.toString() ?? '';
      _dueDay.text = a.dueDay?.toString() ?? '';
      ref.read(accountsRepositoryProvider).linkedCards(a.id).then((List<String> c) {
        if (mounted && _cards.text.isEmpty) _cards.text = c.join(', ');
      });
      if (a.creditLineId != null) _loadLine(a.id);
    }
  }

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _name, _institution, _last4, _cards, _opening, _limit, _statementDay, _dueDay,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadLine(int cardId) async {
    final CreditLine? l = await ref.read(creditLinesRepositoryProvider).lineOf(cardId);
    final Account? a = await ref.read(accountsRepositoryProvider).byId(cardId);
    if (!mounted || a == null) return;
    setState(() {
      _line = l;
      final int? limit = l == null ? a.creditLimitPaise : l.limitPaise;
      _limit.text = limit == null ? '' : _rupees(limit);
      _statementDay.text = (l == null ? a.statementDay : l.statementDay)?.toString() ?? '';
      _dueDay.text = (l == null ? a.dueDay : l.dueDay)?.toString() ?? '';
    });
  }

  Future<void> _share() async {
    final int id = widget.existing!.id;
    final List<Account> others = (await ref.read(accountsRepositoryProvider).watchActive().first)
        .where((Account a) =>
            a.type == AccountType.creditCard && a.id != id && (_line == null || a.creditLineId != _line!.id))
        .toList();
    if (!mounted) return;
    if (others.isEmpty) return _fail('Add the other card first');
    final int? other = await showPicker<int>(
      context,
      title: 'Shares a limit with',
      options: <PickerOption<int>>[
        for (final Account a in others)
          PickerOption<int>(value: a.id, label: a.name, subtitle: a.last4 == null ? a.institution : '••${a.last4}'),
      ],
    );
    if (other == null) return;
    // On a line already: the other card joins it. Otherwise join the other's.
    final CreditLinesRepository lines = ref.read(creditLinesRepositoryProvider);
    _line == null ? await lines.share(id, other) : await lines.share(other, id);
    await _loadLine(id);
    await Haptics.success();
  }

  Future<void> _stopSharing() async {
    await ref.read(creditLinesRepositoryProvider).leave(widget.existing!.id);
    await _loadLine(widget.existing!.id);
    await Haptics.success();
  }

  static String _rupees(int paise) {
    if (paise == 0) return '';
    final int p = paise % 100;
    return p == 0 ? '${paise ~/ 100}' : '${paise ~/ 100}.${p.toString().padLeft(2, '0')}';
  }

  int? _day(TextEditingController c) {
    final int? d = int.tryParse(c.text.trim());
    return (d != null && d >= 1 && d <= 31) ? d : null;
  }

  Future<void> _save() async {
    final String name = _name.text.trim();
    int opening = 0;
    if (_opening.text.trim().isNotEmpty) {
      final int? p = parseRupeesToPaise(_opening.text);
      if (p == null) return _fail('Check the balance amount');
      opening = p;
    }
    int? limit;
    if (_isCard && _limit.text.trim().isNotEmpty) {
      limit = parseRupeesToPaise(_limit.text);
      if (limit == null) return _fail('Check the credit limit');
    }
    if (name.isEmpty) return _fail('Give the account a name');
    final String last4 = _last4.text.trim();
    if (last4.isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(last4)) {
      return _fail('Last 4 digits must be exactly four numbers');
    }
    final List<String>? cards =
        _type == AccountType.bank ? AccountsRepository.parseLast4List(_cards.text) : <String>[];
    if (cards == null) return _fail('Debit card numbers must be four digits each');
    if (_isCard) {
      if (_statementDay.text.trim().isNotEmpty && _day(_statementDay) == null) {
        return _fail('Statement day must be 1 to 31');
      }
      if (_dueDay.text.trim().isNotEmpty && _day(_dueDay) == null) {
        return _fail('Due day must be 1 to 31');
      }
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final repo = ref.read(accountsRepositoryProvider);
    final String? l4 = last4.isEmpty ? null : last4;
    final String inst = _type == AccountType.cash ? '' : _institution.text.trim();
    final int id;
    if (_editing) {
      id = widget.existing!.id;
      // Fresh, because sharing changes the stored card while this is open.
      final Account now = (await repo.byId(id))!;
      final CreditLine? line = _isCard ? _line : null;
      if (line != null) {
        await ref.read(creditLinesRepositoryProvider).update(line.copyWith(
              limitPaise: Value<int?>(limit),
              statementDay: Value<int?>(_day(_statementDay)),
              dueDay: Value<int?>(_day(_dueDay)),
            ));
      }
      if (!_isCard && now.creditLineId != null) await ref.read(creditLinesRepositoryProvider).leave(id);
      await repo.update(now.copyWith(
        creditLineId: Value<int?>(line?.id),
        name: name,
        type: _type,
        institution: inst,
        last4: Value<String?>(_type == AccountType.cash ? null : l4),
        openingBalancePaise: opening,
        creditLimitPaise: Value<int?>(_isCard ? limit : null),
        statementDay: Value<int?>(_isCard ? _day(_statementDay) : null),
        dueDay: Value<int?>(_isCard ? _day(_dueDay) : null),
      ));
    } else {
      id = await repo.add(AccountsCompanion.insert(
        name: name,
        type: _type,
        institution: Value<String>(inst),
        last4: Value<String?>(_type == AccountType.cash ? null : l4),
        openingBalancePaise: Value<int>(opening),
        creditLimitPaise: Value<int?>(_isCard ? limit : null),
        statementDay: Value<int?>(_isCard ? _day(_statementDay) : null),
        dueDay: Value<int?>(_isCard ? _day(_dueDay) : null),
      ));
    }
    await repo.setLinkedCards(id, cards);
    // A new or changed account may resolve messages that failed before.
    ref.read(inboxProcessorProvider).reprocess(from: 0).ignore();
    await Haptics.success();
    if (mounted) Navigator.of(context).pop();
  }

  void _fail(String msg) {
    Haptics.heavy();
    setState(() => _error = msg);
  }

  /// A card that is really a debit card: link it to its bank account, move
  /// its transactions there and remove the card.
  Future<void> _makeDebitCard() async {
    final AccountsRepository repo = ref.read(accountsRepositoryProvider);
    final List<Account> banks = (await repo.watchActive().first)
        .where((Account a) => a.type == AccountType.bank)
        .toList();
    if (!mounted) return;
    if (banks.isEmpty) return _fail('Add the bank account first, then link this card to it');
    final int? bankId = await showPicker<int>(
      context,
      title: 'Debit card of which account?',
      options: <PickerOption<int>>[
        for (final Account b in banks)
          PickerOption<int>(
            value: b.id,
            label: b.name,
            subtitle: b.last4 == null ? b.institution : '${b.institution} ••${b.last4}'.trim(),
          ),
      ],
    );
    if (bankId == null) return;
    await repo.makeDebitCardOf(cardId: widget.existing!.id, bankId: bankId);
    ref.read(inboxProcessorProvider).reprocess(from: 0).ignore();
    await Haptics.success();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _archive() async {
    await ref.read(accountsRepositoryProvider).archive(widget.existing!.id);
    Haptics.medium();
    if (mounted) Navigator.of(context).pop();
  }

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
                Text(_editing ? 'Edit account' : 'New account', style: PhoebeText.title(t)),
              ],
            ),
            const SizedBox(height: 20),
            PhoebeSegmented(
              labels: const <String>['Bank', 'Card', 'Wallet', 'Cash'],
              selected: _typeOrder.indexOf(_type),
              onChanged: (int i) => setState(() => _type = _typeOrder[i]),
            ),
            const SizedBox(height: 16),
            PhoebeTextField(
              controller: _name,
              label: 'Name',
              hint: _isCard ? 'e.g. HDFC Regalia' : 'e.g. HDFC Savings',
              maxLength: 40,
            ),
            if (_type != AccountType.cash) ...<Widget>[
              const SizedBox(height: 14),
              PhoebeTextField(
                controller: _institution,
                label: _type == AccountType.wallet ? 'Provider' : 'Bank',
                hint: _type == AccountType.wallet ? 'e.g. Paytm' : 'e.g. HDFC Bank',
                maxLength: 40,
              ),
              const SizedBox(height: 14),
              PhoebeTextField(
                controller: _last4,
                label: 'Last 4 digits (optional)',
                hint: '1270',
                keyboardType: TextInputType.number,
                maxLength: 4,
              ),
            ],
            if (_type == AccountType.bank) ...<Widget>[
              const SizedBox(height: 14),
              PhoebeTextField(
                controller: _cards,
                label: 'Debit card last 4 (optional)',
                hint: '9473, or several separated by commas',
                keyboardType: TextInputType.number,
                maxLength: 30,
              ),
            ],
            const SizedBox(height: 14),
            PhoebeTextField(
              controller: _opening,
              label: _isCard ? 'Amount already owed today' : 'Balance today',
              hint: '0',
              prefixText: '₹ ',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            if (_isCard) ...<Widget>[
              const SizedBox(height: 14),
              PhoebeTextField(
                controller: _limit,
                label: _line == null ? 'Credit limit' : 'Shared credit limit',
                hint: '0',
                prefixText: '₹ ',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: PhoebeTextField(
                      controller: _statementDay,
                      label: 'Statement day',
                      hint: '1 to 31',
                      keyboardType: TextInputType.number,
                      maxLength: 2,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PhoebeTextField(
                      controller: _dueDay,
                      label: 'Due day',
                      hint: '1 to 31',
                      keyboardType: TextInputType.number,
                      maxLength: 2,
                    ),
                  ),
                ],
              ),
            ],
            if (_editing && _isCard && widget.existing!.type == AccountType.creditCard) ...<Widget>[
              const SizedBox(height: 14),
              GhostKey(label: _line == null ? 'Shares a limit with…' : 'Add another card to this limit', onTap: _share),
              if (_line != null) ...<Widget>[
                const SizedBox(height: 10),
                GhostKey(label: 'Stop sharing', onTap: _stopSharing),
              ],
              const SizedBox(height: 6),
              Text(
                _line == null
                    ? 'For add-on, RuPay or virtual cards that use the same credit limit.'
                    : 'The limit and days above belong to every card sharing it.',
                style: PhoebeText.caption(t),
                textAlign: TextAlign.center,
              ),
            ],
            if (_error != null) ...<Widget>[
              const SizedBox(height: 14),
              Text(_error!, style: PhoebeText.label(t).copyWith(color: t.caution)),
            ],
            const SizedBox(height: 24),
            PrimaryKey(label: _editing ? 'Save changes' : 'Add account', onTap: _saving ? null : _save),
            if (_editing) ...<Widget>[
              const SizedBox(height: 12),
              GhostKey(label: 'Archive account', onTap: _archive),
            ],
            if (_editing && widget.existing!.type == AccountType.creditCard) ...<Widget>[
              const SizedBox(height: 12),
              GhostKey(label: 'This is a debit card', onTap: _makeDebitCard),
              const SizedBox(height: 6),
              Text(
                'Moves its transactions to the bank account it draws from.',
                style: PhoebeText.caption(t),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
