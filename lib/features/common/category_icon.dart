import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/database.dart';
import '../../data/repositories/transactions_repository.dart';
import '../../domain/vendor_image.dart';
import '../../providers.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/rows.dart';
import 'txn_format.dart';

/// A category: the picture the user chose for it, else its icon. Round, where
/// shops are square, so that neither is taken for the other.
class CategoryIcon extends StatelessWidget {
  CategoryIcon(Category c, {super.key, this.size = 36, this.square = false})
      : icon = c.icon,
        color = c.colorToken,
        image = c.image;

  /// For one that is still being made.
  const CategoryIcon.of({super.key, required this.icon, required this.color, required this.image, this.size = 36})
      : square = false;

  final String icon;
  final String color;

  /// As `VendorImage` stores it; empty for the icon.
  final String image;
  final double size;

  /// Only the icon: a picture stays round.
  final bool square;

  @override
  Widget build(BuildContext context) => _Picture(
        image,
        size: size,
        fallback: CategoryIconButton(
            icon: categoryIcon(icon), color: context.tokens.category(color), size: size, square: square),
      );
}

/// The same without a disc behind the icon, for labels.
class CategoryGlyph extends StatelessWidget {
  const CategoryGlyph(this.category, {super.key, this.size = 16});
  final Category category;
  final double size;

  @override
  Widget build(BuildContext context) => _Picture(
        category.image,
        size: size,
        fallback: Icon(categoryIcon(category.icon), size: size, color: context.tokens.category(category.colorToken)),
      );
}

/// What stands in for a payment's shop: its category, or what kind it is.
class TxnIcon extends StatelessWidget {
  const TxnIcon(this.view, {super.key, this.size = 36, this.square = false});
  final TxnView view;
  final double size;
  final bool square;

  @override
  Widget build(BuildContext context) => view.category != null
      ? CategoryIcon(view.category!, size: size, square: square)
      : CategoryIconButton(icon: txnIcon(view), color: txnColor(context.tokens, view), size: size, square: square);
}

class _Picture extends ConsumerWidget {
  const _Picture(this.stored, {required this.size, required this.fallback});
  final String stored;
  final double size;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final File? file = switch (VendorImage.parse(stored)) {
      PhotoImage(file: final String name) => ref.watch(photoStoreProvider)?.file(name),
      BrandImage(brand: final b) => ref.watch(logoProvider(b)).value,
      NoImage() || AutomaticImage() => null,
    };
    if (file == null) return fallback;
    return Image.file(
      file,
      width: size,
      height: size,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
      // The name is always written beside it.
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => fallback,
      frameBuilder: (BuildContext context, Widget image, int? frame, bool now) => frame == null && !now
          ? fallback
          : ClipOval(child: ColoredBox(color: context.tokens.logoTile, child: image)),
    );
  }
}
