import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repositories/transactions_repository.dart';
import '../../domain/brands.dart';
import '../../domain/enums.dart';
import '../../domain/vendor_image.dart';
import '../../providers.dart';
import '../../ui/widgets/brand_logo.dart';

/// Who a payment went to, as a picture: the user's choice for them, else the
/// shop's logo, else [fallback]. Moving money between accounts is not a
/// purchase, whoever carried it.
class VendorLogo extends ConsumerWidget {
  const VendorLogo(this.view, {super.key, required this.fallback, this.size = 36});
  final TxnView view;
  final Widget fallback;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Brand? brand;
    switch (view.txn.kind == TxnKind.transfer ? const NoImage() : VendorImage.parse(view.logo)) {
      case PhotoImage(file: final String name):
        final File? file = ref.watch(photoStoreProvider)?.file(name);
        if (file == null) return fallback;
        return LogoImage(file: file, label: view.name, size: size, photo: true, fallback: fallback);
      case BrandImage(brand: final Brand b):
        brand = b;
      case NoImage():
        brand = null;
      case AutomaticImage():
        brand = merchantBrand(view.txn.merchantRaw, view.txn.counterpartyVpa);
    }
    return BrandLogo(brand: brand, size: size, fallback: fallback);
  }
}
