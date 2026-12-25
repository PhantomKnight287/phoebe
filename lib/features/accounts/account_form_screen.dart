import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/account_label.dart';
import '../../data/db/database.dart';
import '../../data/logos/photo_store.dart';
import '../../domain/brands.dart';
import '../../domain/enums.dart';
import '../../domain/vendor_image.dart';
import '../../domain/money.dart';
import '../../data/repositories/accounts_repository.dart';
import '../../data/repositories/credit_lines_repository.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/brand_tile.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/picker.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/sheet.dart';
import '../common/account_logo.dart';
import 'bank_picker.dart';
import 'day_picker.dart';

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
  final TextEditingController _lineName = TextEditingController();
  final TextEditingController _last4 = TextEditingController();
  final TextEditingController _cards = TextEditingController();
  final TextEditingController _opening = TextEditingController();
  final TextEditingController _limit = TextEditingController();
  String _institution = '';

  /// A logo chosen for that bank or wallet, stored with the account.
  String? _logo;
  PhotoStore? _photos;

  /// The other of bank and wallet provider, kept while its type is not chosen.
  String _otherInstitution = '';
  CardNetwork? _network;
  int? _statementDay;
  int? _dueDay;
  String? _error;
  bool _saving = false;

  /// The shared limit this card is on. While set, the limit and days on this
  /// screen are the line's (plan §6.2).
  CreditLine? _line;

  /// A new card's limit is shared with this one when it is saved.
  Account? _with;

  /// The limit and days given before sharing, to go back to.
  (String, int?, int?)? _own;
  String _lineHint = '';

  bool get _shared => _isCard && (_line != null || _with != null);
  bool get _editing => widget.existing != null;
  bool get _isCard => _type == AccountType.creditCard;

  @override
  void initState() {
    super.initState();
    _photos = ref.read(photoStoreProvider); // `dispose` cannot ask any more.
    final Account? a = widget.existing;
    _type = a?.type ?? AccountType.bank;
    if (a != null) {
      _name.text = nicknameOf(a);
      _institution = a.institution;
      _network = a.network;
      _last4.text = a.last4 ?? '';
      _opening.text = paiseToInput(a.openingBalancePaise);
      _limit.text = a.creditLimitPaise == null ? '' : paiseToInput(a.creditLimitPaise!);
      _statementDay = a.statementDay;
      _dueDay = a.dueDay;
      ref.read(accountsRepositoryProvider).linkedCards(a.id).then((List<String> c) {
        if (mounted && _cards.text.isEmpty) _cards.text = c.join(', ');
      });
      if (a.creditLineId != null) _loadLine(a.id);
    }
  }

  @override
  void dispose() {
    _dropLogo(); // Left without saving.
    for (final TextEditingController c in <TextEditingController>[
      _name, _lineName, _last4, _cards, _opening, _limit,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Forgets a logo that was chosen but not saved, and its file.
  void _dropLogo() {
    if (VendorImage.parse(_logo ?? '') case PhotoImage(file: final String name)) _photos?.delete(name).ignore();
    _logo = null;
  }

  Future<void> _saveLogo(String institution) async {
    final String? logo = _logo;
    if (logo == null) return;
    if (institution.isEmpty) return _dropLogo();
    _logo = null; // It is the bank's now.
    final String? before = await ref.read(bankLogosRepositoryProvider).set(institution, logo);
    if (VendorImage.parse(before ?? '') case PhotoImage(file: final String name)) await _photos?.delete(name);
  }

  Future<void> _loadLine(int cardId) async {
    final CreditLine? l = await ref.read(creditLinesRepositoryProvider).lineOf(cardId);
    final Account? a = await ref.read(accountsRepositoryProvider).byId(cardId);
    if (a == null) return;
    final List<Account> members = (await ref.read(accountsRepositoryProvider).watchActive().first)
        .where((Account x) => x.id == cardId || (l != null && x.creditLineId == l.id))
        .toList();
    if (!mounted) return;
    setState(() {
      if (_editing) _line = l;
      _showLine(a, l, members);
    });
  }

  /// Fills in the limit, days and name that [a] has, alone or on [l].
  void _showLine(Account a, CreditLine? l, List<Account> members) {
    final int? limit = l == null ? a.creditLimitPaise : l.limitPaise;
    final int? statement = l == null ? a.statementDay : l.statementDay;
    final int? due = l == null ? a.dueDay : l.dueDay;
    // On a new card, what was typed fills in what the other card lacks.
    final (String, int?, int?)? own = _editing ? null : _own;
    _limit.text = limit == null ? (own?.$1 ?? '') : paiseToInput(limit);
    _statementDay = statement ?? own?.$2;
    _dueDay = due ?? own?.$3;
    final CreditLine line = l ?? CreditLine(id: 0, name: '', institution: a.institution, createdAt: 0);
    _lineHint = lineName(line.copyWith(name: ''), members);
    final String name = lineName(line, members);
    _lineName.text = name == _lineHint ? '' : name;
  }

  Future<void> _share() async {
    final int? id = widget.existing?.id;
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
          PickerOption<int>(
            value: a.id,
            label: accountLabel(a),
            leading: AccountLogo(a),
          ),
      ],
    );
    if (other == null) return;
    if (id == null) {
      // Joined when the card is saved; until then only shown.
      _own = (_limit.text, _statementDay, _dueDay);
      _with = others.firstWhere((Account a) => a.id == other);
      return _loadLine(other);
    }
    // On a line already: the other card joins it. Otherwise join the other's.
    final CreditLinesRepository lines = ref.read(creditLinesRepositoryProvider);
    _line == null ? await lines.share(id, other) : await lines.share(other, id);
    await _loadLine(id);
    await Haptics.success();
  }

  Future<void> _stopSharing() async {
    if (!_editing) {
      return setState(() {
        _with = null;
        final (String limit, int? statement, int? due) = _own!;
        _limit.text = limit;
        _statementDay = statement;
        _dueDay = due;
      });
    }
    await ref.read(creditLinesRepositoryProvider).leave(widget.existing!.id);
    await _loadLine(widget.existing!.id);
    await Haptics.success();
  }

  Future<void> _save() async {
    // Untouched, it stays exactly as it was.
    final String inst = _type == AccountType.cash
        ? ''
        : (_institution == widget.existing?.institution ? _institution : institutionName(_institution));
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
    final String last4 = _type == AccountType.cash ? '' : _last4.text.trim();
    if (last4.isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(last4)) {
      return _fail('Last 4 digits must be exactly four numbers');
    }
    final List<String>? cards =
        _type == AccountType.bank ? AccountsRepository.parseLast4List(_cards.text) : <String>[];
    if (cards == null) return _fail('Debit card numbers must be four digits each');
    final Account? was = widget.existing;
    // Still without a nickname, and nothing its name is made of changed.
    final bool sameName = was != null &&
        nicknameOf(was).isEmpty &&
        (was.type, was.institution, was.last4 ?? '') == (_type, inst, last4);
    final String typed = _name.text.trim();
    final String name = typed.isNotEmpty ? typed : (sameName ? was.name : madeUpName(_type, inst, last4));
    if (name.isEmpty) {
      return _fail(_type == AccountType.cash ? 'Give the account a name' : 'Enter a bank or give the account a name');
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final repo = ref.read(accountsRepositoryProvider);
    final String? l4 = last4.isEmpty ? null : last4;
    final int id;
    if (_editing) {
      id = widget.existing!.id;
      // Fresh, because sharing changes the stored card while this is open.
      final Account now = (await repo.byId(id))!;
      final CreditLine? line = _isCard ? _line : null;
      if (line != null) {
        await _updateLine(line, limit);
      }
      if (!_isCard && now.creditLineId != null) await ref.read(creditLinesRepositoryProvider).leave(id);
      await repo.update(now.copyWith(
        creditLineId: Value<int?>(line?.id),
        name: name,
        type: _type,
        institution: inst,
        last4: Value<String?>(l4),
        network: Value<CardNetwork?>(_isCard ? _network : null),
        openingBalancePaise: opening,
        creditLimitPaise: Value<int?>(_isCard ? limit : null),
        statementDay: Value<int?>(_isCard ? _statementDay : null),
        dueDay: Value<int?>(_isCard ? _dueDay : null),
      ));
    } else {
      id = await repo.add(AccountsCompanion.insert(
        name: name,
        type: _type,
        institution: Value<String>(inst),
        last4: Value<String?>(l4),
        network: Value<CardNetwork?>(_isCard ? _network : null),
        openingBalancePaise: Value<int>(opening),
        creditLimitPaise: Value<int?>(_isCard ? limit : null),
        statementDay: Value<int?>(_isCard ? _statementDay : null),
        dueDay: Value<int?>(_isCard ? _dueDay : null),
      ));
      if (_isCard && _with != null) {
        final CreditLinesRepository lines = ref.read(creditLinesRepositoryProvider);
        await lines.share(id, _with!.id);
        await _updateLine((await lines.lineOf(id))!, limit);
      }
    }
    await repo.setLinkedCards(id, cards);
    await _saveLogo(inst);
    // A new or changed account may resolve messages that failed before.
    ref.read(inboxProcessorProvider).retryFailed().ignore();
    await Haptics.success();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _updateLine(CreditLine line, int? limit) => ref.read(creditLinesRepositoryProvider).update(line.copyWith(
        name: _lineName.text.trim(),
        limitPaise: Value<int?>(limit),
        statementDay: Value<int?>(_statementDay),
        dueDay: Value<int?>(_dueDay),
      ));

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
            leading: AccountLogo(b),
            subtitle: b.last4 == null ? b.institution : '${b.institution} ••${b.last4}'.trim(),
          ),
      ],
    );
    if (bankId == null) return;
    await repo.makeDebitCardOf(cardId: widget.existing!.id, bankId: bankId);
    ref.read(inboxProcessorProvider).retryFailed().ignore();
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
              onChanged: _changeType,
            ),
            const SizedBox(height: 20),
            for (final Widget w in _fields(t)) Padding(padding: const EdgeInsets.only(bottom: 18), child: w),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(_error!, style: PhoebeText.label(t).copyWith(color: t.caution)),
              ),
            PrimaryKey(label: _editing ? 'Save changes' : 'Add account', onTap: _saving ? null : _save),
            if (_editing) ...<Widget>[
              const SizedBox(height: 24),
              Divider(height: 1, color: t.edge),
              const SizedBox(height: 16),
              if (widget.existing!.type == AccountType.creditCard) ...<Widget>[
                GhostKey(label: 'This is a debit card', onTap: _makeDebitCard),
                const SizedBox(height: 6),
                Text('Moves its transactions to the bank account it draws from.', style: PhoebeText.caption(t)),
                const SizedBox(height: 16),
              ],
              GhostKey(label: 'Archive account', onTap: _archive),
              const SizedBox(height: 6),
              Text('Hides it. Its transactions stay.', style: PhoebeText.caption(t)),
            ],
          ],
        ),
      ),
    );
  }

  void _changeType(int i) {
    final AccountType to = _typeOrder[i];
    setState(() {
      // A bank is not a wallet; a card and an account can be of one bank.
      if ((to == AccountType.wallet) != (_type == AccountType.wallet)) {
        _dropLogo();
        final String left = _institution;
        _institution = _otherInstitution;
        _otherInstitution = left;
      }
      _type = to;
      _error = null;
    });
  }

  /// Only what this type needs, each with what it means.
  List<Widget> _fields(PhoebeTokens t) {
    final bool cash = _type == AccountType.cash;
    return <Widget>[
      if (!cash)
        BankPicker(
          key: ValueKey<bool>(_type == AccountType.wallet),
          wallets: _type == AccountType.wallet,
          value: _institution,
          onChanged: (String s) => setState(() => _institution = s),
          logo: _logo,
          onLogo: (String s) => setState(() {
            _dropLogo();
            _logo = s;
          }),
        ),
      PhoebeTextField(
        controller: _name,
        label: cash ? 'Name' : 'Nickname',
        hint: switch (_type) {
          AccountType.bank => 'e.g. Salary account',
          AccountType.creditCard => 'e.g. Regalia',
          AccountType.wallet => 'Optional',
          AccountType.cash => 'e.g. Cash',
        },
        maxLength: 40,
        help: 'What you call it. Shown everywhere in Phoebe.',
      ),
      if (!cash)
        PhoebeTextField(
          controller: _last4,
          label: 'Last 4 digits (optional)',
          hint: '1270',
          keyboardType: TextInputType.number,
          maxLength: 4,
          help: _isCard ? 'Matches bank messages to this card.' : 'Matches bank messages to this account.',
        ),
      if (_type == AccountType.bank)
        PhoebeTextField(
          controller: _cards,
          label: 'Debit card last 4 (optional)',
          hint: '9473, or several separated by commas',
          keyboardType: TextInputType.number,
          maxLength: 30,
          help: 'Spends on these cards come out of this account.',
        ),
      if (_isCard) ...<Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Network (optional)', style: PhoebeText.label(t)),
            const SizedBox(height: 4),
            BrandGrid(children: <Widget>[
              for (final CardNetwork n in CardNetwork.values)
                BrandTile(
                  label: networkBrand(n).name.replaceFirst(' Club', ''),
                  brand: networkBrand(n),
                  icon: LucideIcons.creditCard,
                  selected: n == _network,
                  onTap: () => setState(() => _network = n == _network ? null : n),
                ),
            ]),
          ],
        ),
        if (!_editing || widget.existing!.type == AccountType.creditCard) _sharing(t),
        if (_shared)
          PhoebeTextField(
            controller: _lineName,
            label: 'Name of the shared limit',
            hint: _lineHint,
            maxLength: 40,
            help: 'Shown in Accounts, with its cards under it.',
          ),
        PhoebeTextField.money(
          controller: _limit,
          label: _shared ? 'Shared credit limit' : 'Credit limit',
          help: 'The most the bank lets you owe.',
        ),
      ],
      PhoebeTextField.money(
        controller: _opening,
        label: switch ((_isCard, _editing)) {
          (true, false) => 'You owe right now',
          (true, true) => "Owed before Phoebe's first entry",
          (false, false) => 'Balance today',
          (false, true) => "Balance before Phoebe's first entry",
        },
        help: _editing
            ? 'Phoebe works out today from this and every transaction since.'
            : (_isCard ? 'Unbilled spends count too.' : 'What is in it now.'),
      ),
      if (_isCard)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: DayField(
                label: 'Bill made on',
                help: 'The day each month your statement is made.',
                day: _statementDay,
                onChanged: (int? d) => setState(() => _statementDay = d),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DayField(
                label: 'Pay by',
                help: 'The day each month the payment is due.',
                day: _dueDay,
                onChanged: (int? d) => setState(() => _dueDay = d),
              ),
            ),
          ],
        ),
    ];
  }

  Widget _sharing(PhoebeTokens t) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (_with != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text('Shares a limit with ${accountLabel(_with!)}', style: PhoebeText.headline(t)),
            )
          else
            GhostKey(label: _line == null ? 'Shares a limit with…' : 'Add another card to this limit', onTap: _share),
          if (_shared) ...<Widget>[
            const SizedBox(height: 10),
            GhostKey(label: 'Stop sharing', onTap: _stopSharing),
          ],
          const SizedBox(height: 6),
          Text(
            _shared
                ? 'The limit and days below belong to every card sharing it.'
                : 'For add-on, RuPay or virtual cards that use the same credit limit.',
            style: PhoebeText.caption(t),
          ),
        ],
      );
}
