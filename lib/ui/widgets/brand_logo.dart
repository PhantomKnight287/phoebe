import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/brands.dart';
import '../../providers.dart';
import '../theme/tokens.dart';

/// A brand's logo on a white tile. [fallback] stands in, at the same size,
/// until the logo is on the phone and whenever there is none.
class BrandLogo extends ConsumerWidget {
  const BrandLogo({super.key, required this.brand, required this.fallback, this.size = 36, this.gap = 0});
  final Brand? brand;
  final Widget fallback;
  final double size;

  /// Space after the logo, but not after [fallback].
  final double gap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Brand? b = brand;
    final File? file = b == null ? null : ref.watch(logoProvider(b)).value;
    if (file == null) return fallback;
    return Semantics(
      label: b!.name,
      image: true,
      child: Image.file(
        file,
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallback,
        frameBuilder: (BuildContext context, Widget image, int? frame, bool now) => frame == null && !now
            ? fallback
            : Container(
                width: size,
                height: size,
                margin: EdgeInsets.only(right: gap),
                padding: EdgeInsets.all(size * 0.08),
                decoration: BoxDecoration(
                  color: context.tokens.logoTile,
                  borderRadius: BorderRadius.circular(size * 0.28),
                ),
                child: ClipRRect(borderRadius: BorderRadius.circular(size * 0.2), child: image),
              ),
      ),
    );
  }
}
