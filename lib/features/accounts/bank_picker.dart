import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/bank_logos_repository.dart';
import '../../domain/brands.dart';
import '../../domain/enums.dart';
import '../../domain/vendor_image.dart';
import '../../providers.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/brand_tile.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/rows.dart';
import '../common/account_logo.dart';
import '../common/image_sheet.dart';

/// Picks a bank, or a wallet, by its logo. "Other" takes any name, and a
/// logo to go with it; ones already used are offered too.
class BankPicker extends ConsumerStatefulWidget {
  const BankPicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.logo,
    required this.onLogo,
    this.wallets = false,
  });

  /// The institution as it is stored, empty when none is chosen.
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
  late final List<Brand> _brands = widget.wallets ? pickerWallets : pickerBanks;
  late bool _other = widget.value.isNotEmpty && !_brands.contains(bankBrand(widget.value));
  late final TextEditingController _name = TextEditingController(text: _other ? widget.value : '');
  String? _problem;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  static String _short(String name) => name.replaceFirst(RegExp(r' Bank$'), '');

  String get _stored =>
      widget.logo ?? ref.read(bankLogosProvider).value?[BankLogosRepository.keyOf(_name.text)] ?? '';

  Future<void> _chooseLogo() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final String name = _name.text.trim();
    final ImageChoice c = await chooseImage(
      context,
      ref,
      title: name.isEmpty ? 'Find a logo' : 'Logo for $name',
      now: _stored.isEmpty ? const NoImage() : VendorImage.parse(_stored),
      shops: false,
      words: name,
    );
    if (!mounted) return;
    setState(() => _problem = c.problem);
    final VendorImage? image = c.image;
    if (image == null) return;
    widget.onLogo(image is PhotoImage ? image.stored : '');
    // The app's name will do until the user gives a better one.
    if (name.isEmpty && c.name != null) {
      _name.text = c.name!;
      widget.onChanged(c.name!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final IconData icon = widget.wallets ? LucideIcons.wallet : LucideIcons.landmark;
    final Widget plain = CategoryIconButton(icon: icon, color: t.textSecondary, square: true);
    final Brand? now = _other ? null : bankBrand(widget.value);
    ref.watch(bankLogosProvider);
    // The user's other banks, each once.
    final Map<String, String> mine = <String, String>{
      for (final Account a in ref.watch(activeAccountsProvider).value ?? const <Account>[])
        if (a.institution.isNotEmpty &&
            (a.type == AccountType.wallet) == widget.wallets &&
            !_brands.contains(bankBrand(a.institution)))
          BankLogosRepository.keyOf(a.institution): a.institution,
    };
    final String typed = BankLogosRepository.keyOf(_name.text);
    final bool known = _other && mine.containsKey(typed);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(widget.wallets ? 'Wallet provider' : 'Bank', style: PhoebeText.label(t)),
        const SizedBox(height: 4),
        BrandGrid(children: <Widget>[
          for (final Brand b in _brands)
            BrandTile(
              label: _short(b.name),
              brand: b,
              icon: icon,
              selected: b == now,
              onTap: () {
                setState(() => _other = false);
                widget.onChanged(b.name);
              },
            ),
          for (final MapEntry<String, String> m in mine.entries)
            BrandTile(
              label: m.value,
              icon: icon,
              image: InstitutionLogo(m.value, size: 40, fallback: plain),
              selected: known && m.key == typed,
              onTap: () {
                setState(() => _other = true);
                _name.text = m.value;
                widget.onChanged(m.value);
              },
            ),
          BrandTile(
            label: 'Other',
            icon: LucideIcons.ellipsis,
            selected: _other && !known,
            onTap: () {
              if (known) _name.clear();
              setState(() => _other = true);
              widget.onChanged(_name.text.trim());
            },
          ),
        ]),
        if (_other) ...<Widget>[
          const SizedBox(height: 10),
          PhoebeTextField(
            controller: _name,
            label: widget.wallets ? 'Wallet name' : 'Bank name',
            hint: widget.wallets ? 'e.g. Mobikwik' : 'e.g. Canara Bank',
            maxLength: 40,
            onChanged: (String s) => widget.onChanged(s.trim()),
          ),
          if (ref.watch(photoStoreProvider) != null) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                InstitutionLogo(_name.text, chosen: widget.logo, size: 40, fallback: plain),
                const SizedBox(width: 12),
                Expanded(child: GhostKey(label: _stored.isEmpty ? 'Find its logo' : 'Change its logo', onTap: _chooseLogo)),
              ],
            ),
            if (_problem != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(_problem!, style: PhoebeText.caption(t).copyWith(color: t.caution)),
            ],
          ],
        ],
      ],
    );
  }
}
