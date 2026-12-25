import 'package:material_ui/material_ui.dart';

import '../../domain/brands.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/brand_tile.dart';
import '../../ui/widgets/fields.dart';

/// Picks a bank, or a wallet, by its logo. "Other" takes any name.
class BankPicker extends StatefulWidget {
  const BankPicker({super.key, required this.value, required this.onChanged, this.wallets = false});

  /// The institution as it is stored, empty when none is chosen.
  final String value;
  final ValueChanged<String> onChanged;
  final bool wallets;

  @override
  State<BankPicker> createState() => _BankPickerState();
}

class _BankPickerState extends State<BankPicker> {
  late final List<Brand> _brands = widget.wallets ? pickerWallets : pickerBanks;
  late bool _other = widget.value.isNotEmpty && !_brands.contains(bankBrand(widget.value));
  late final TextEditingController _name = TextEditingController(text: _other ? widget.value : '');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  static String _short(String name) => name.replaceFirst(RegExp(r' Bank$'), '');

  @override
  Widget build(BuildContext context) {
    final IconData icon = widget.wallets ? LucideIcons.wallet : LucideIcons.landmark;
    final Brand? now = _other ? null : bankBrand(widget.value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(widget.wallets ? 'Wallet provider' : 'Bank', style: PhoebeText.label(context.tokens)),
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
          BrandTile(
            label: 'Other',
            icon: LucideIcons.ellipsis,
            selected: _other,
            onTap: () {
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
        ],
      ],
    );
  }
}
