import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/brands.dart';
import '../../providers.dart';
import '../theme/tokens.dart';

/// A brand's logo on a white tile. [fallback] stands in, at the same size,
/// until the logo is on the phone and whenever there is none.
class BrandLogo extends ConsumerWidget {
  const BrandLogo({super.key, required this.brand, required this.fallback, this.size = 36});
  final Brand? brand;
  final Widget fallback;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Brand? b = brand;
    final File? file = b == null ? null : ref.watch(logoProvider(b)).value;
    return file == null ? fallback : LogoImage(file: file, label: b!.name, size: size, fallback: fallback);
  }
}

/// An image file as a rounded tile. A logo is shown whole on white, a
/// [photo] fills the tile.
class LogoImage extends StatelessWidget {
  const LogoImage({
    super.key,
    required this.file,
    required this.label,
    required this.fallback,
    this.size = 36,
    this.photo = false,
  });
  final File file;
  final String label;
  final Widget fallback;
  final double size;
  final bool photo;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        image: true,
        child: Image.file(
          file,
          width: size,
          height: size,
          fit: photo ? BoxFit.cover : BoxFit.contain,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => fallback,
          frameBuilder: (BuildContext context, Widget image, int? frame, bool now) => frame == null && !now
              ? fallback
              : Container(
                  width: size,
                  height: size,
                  padding: photo ? null : EdgeInsets.all(size * 0.08),
                  decoration: BoxDecoration(
                    color: context.tokens.logoTile,
                    borderRadius: BorderRadius.circular(size * 0.28),
                  ),
                  child: ClipRRect(borderRadius: BorderRadius.circular(size * (photo ? 0.28 : 0.2)), child: image),
                ),
        ),
      );
}
