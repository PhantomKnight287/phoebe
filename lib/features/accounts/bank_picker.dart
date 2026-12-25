import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/bank_logos_repository.dart';
import '../../domain/brands.dart';
import '../../domain/enums.dart';
import '../../domain/vendor_image.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../common/account_logo.dart';
import '../common/image_sheet.dart';

/// Which bank, or wallet: typed, with its logo beside it. The logo comes by
/// itself for the ones Phoebe knows; a tap chooses any other.
class BankPicker extends ConsumerStatefulWidget {
  const BankPicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.logo,
    required this.onLogo,
    this.wallets = false,
  });

  /// The institution as it is stored, empty when none is given.
  final String value;
  final ValueChanged<String> onChanged;

  /// A logo chosen here but not saved yet, as `VendorImage` stores it.
  final String? logo;
  final ValueChanged<String> onLogo;
  final bool wallets;

  @override
  ConsumerState<BankPicker> createState() => _BankPickerState();
}

class _BankPickerState extends ConsumerState<BankPicker> {
  late final TextEditingController _name = TextEditingController(text: widget.value);
  String? _problem;

  static const int _maxSuggestions = 4;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _set(String name) {
    _name.value = TextEditingValue(text: name, selection: TextSelection.collapsed(offset: name.length));
    widget.onChanged(name);
  }

  /// The user's own banks, then known ones, that start a word with what is
  /// typed. None once the name is complete.
  List<String> _suggestions() {
    final String q = BankLogosRepository.keyOf(_name.text);
    if (q.isEmpty) return const <String>[];
    final Map<String, String> all = <String, String>{
      for (final Account a in ref.watch(activeAccountsProvider).value ?? const <Account>[])
        if (a.institution.isNotEmpty && (a.type == AccountType.wallet) == widget.wallets)
          BankLogosRepository.keyOf(a.institution): a.institution,
      for (final Brand b in widget.wallets ? pickerWallets : pickerBanks) BankLogosRepository.keyOf(b.name): b.name,
    };
    if (all.containsKey(q)) return const <String>[];
    return <String>[
      for (final MapEntry<String, String> e in all.entries)
        if (e.key.startsWith(q) || e.key.contains(' $q')) e.value,
    ].take(_maxSuggestions).toList();
  }

  Future<void> _chooseLogo() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final String name = _name.text.trim();
    final String stored = widget.logo ?? ref.read(bankLogosProvider).value?[BankLogosRepository.keyOf(name)] ?? '';
    final ImageChoice c = await chooseImage(
      context,
      ref,
      title: name.isEmpty ? 'Choose a logo' : 'Logo for $name',
      now: VendorImage.parse(stored),
      brands: <Brand>[...pickerBanks, ...pickerWallets],
      words: name,
    );
    if (!mounted) return;
    setState(() => _problem = c.problem);
    if (c.image == null) return;
    widget.onLogo(c.image!.stored);
    // The logo's name will do until the user gives a better one.
    final String? called = c.name ?? (c.image is BrandImage ? (c.image! as BrandImage).brand.name : null);
    if (name.isEmpty && called != null) _set(called);
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final bool canChoose = ref.watch(photoStoreProvider) != null;
    final List<String> suggestions = _suggestions();
    Widget logo(String name, double size, {String? chosen}) => InstitutionLogo(
          name,
          size: size,
          chosen: chosen,
          fallback: CategoryIconButton(
            icon: widget.wallets ? LucideIcons.wallet : LucideIcons.landmark,
            color: t.textSecondary,
            size: size,
            square: size > 30,
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Semantics(
              container: true, // Or the list folds it into the field.
              button: canChoose,
              label: 'Choose logo',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: canChoose ? (_) => Haptics.selection() : null,
                onTap: canChoose ? _chooseLogo : null,
                child: logo(_name.text, 48, chosen: widget.logo),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PhoebeTextField(
                controller: _name,
                label: widget.wallets ? 'Wallet provider' : 'Bank',
                hint: widget.wallets ? 'e.g. Paytm' : 'e.g. HDFC Bank',
                maxLength: 40,
                onChanged: (String s) => widget.onChanged(s.trim()),
              ),
            ),
          ],
        ),
        if (suggestions.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final String s in suggestions) RaisedPill(label: s, leading: logo(s, 20), onTap: () => _set(s)),
            ],
          ),
        ],
        const SizedBox(height: 6),
        Text(
          _problem ?? (canChoose ? 'Tap the picture to choose any logo.' : ''),
          style: PhoebeText.caption(t).copyWith(color: _problem == null ? null : t.caution),
        ),
      ],
    );
  }
}
