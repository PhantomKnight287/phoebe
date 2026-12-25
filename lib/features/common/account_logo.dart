import 'dart:io';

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
import '../../ui/widgets/brand_logo.dart';
import '../../ui/widgets/rows.dart';

IconData accountIcon(AccountType type) => switch (type) {
  AccountType.bank => LucideIcons.landmark,
  AccountType.creditCard => LucideIcons.creditCard,
  AccountType.wallet => LucideIcons.wallet,
  AccountType.cash => LucideIcons.banknote,
};

/// A bank's or wallet's logo: what the user chose, else the built-in one.
class InstitutionLogo extends ConsumerWidget {
  const InstitutionLogo(this.institution, {super.key, required this.fallback, this.size = 36, this.chosen});
  final String institution;
  final Widget fallback;
  final double size;

  /// Chosen but not saved yet, in place of the stored one.
  final String? chosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String stored = chosen ?? ref.watch(bankLogosProvider).value?[BankLogosRepository.keyOf(institution)] ?? '';
    Brand? brand = bankBrand(institution);
    switch (VendorImage.parse(stored)) {
      case PhotoImage(file: final String name):
        final File? file = ref.watch(photoStoreProvider)?.file(name);
        if (file != null) return LogoImage(file: file, label: institution, size: size, photo: true, fallback: fallback);
      case BrandImage(brand: final Brand b):
        brand = b;
      case NoImage() || AutomaticImage():
        break;
    }
    return BrandLogo(brand: brand, size: size, fallback: fallback);
  }
}

/// An account's bank, by its logo. With [network], a card's own network
/// instead, for lists where the bank is already said.
class AccountLogo extends StatelessWidget {
  const AccountLogo(this.account, {super.key, this.size = 36, this.network = false});
  final Account account;
  final double size;
  final bool network;

  @override
  Widget build(BuildContext context) {
    final Widget fallback =
        CategoryIconButton(icon: accountIcon(account.type), color: context.tokens.textSecondary, size: size);
    return network && account.network != null
        ? BrandLogo(brand: networkBrand(account.network!), size: size, fallback: fallback)
        : InstitutionLogo(account.institution, size: size, fallback: fallback);
  }
}
