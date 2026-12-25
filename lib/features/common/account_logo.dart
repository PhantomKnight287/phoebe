import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../domain/brands.dart';
import '../../domain/enums.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/brand_logo.dart';
import '../../ui/widgets/rows.dart';

IconData accountIcon(AccountType type) => switch (type) {
  AccountType.bank => LucideIcons.landmark,
  AccountType.creditCard => LucideIcons.creditCard,
  AccountType.wallet => LucideIcons.wallet,
  AccountType.cash => LucideIcons.banknote,
};

/// An account's bank, by its logo. With [network], a card's own network
/// instead, for lists where the bank is already said.
class AccountLogo extends StatelessWidget {
  const AccountLogo(this.account, {super.key, this.size = 36, this.network = false});
  final Account account;
  final double size;
  final bool network;

  @override
  Widget build(BuildContext context) => BrandLogo(
    brand: network && account.network != null ? networkBrand(account.network!) : bankBrand(account.institution),
    size: size,
    fallback: CategoryIconButton(icon: accountIcon(account.type), color: context.tokens.textSecondary, size: size),
  );
}
