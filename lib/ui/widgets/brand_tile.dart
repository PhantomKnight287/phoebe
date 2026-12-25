import 'package:material_ui/material_ui.dart';

import '../../domain/brands.dart';
import '../haptics.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'brand_logo.dart';
import 'rows.dart';

/// A choice shown as a logo over a short name. Five fit across the page.
class BrandTile extends StatelessWidget {
  const BrandTile({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.brand,
    this.image,
  });

  /// In place of [brand], 40 wide.
  final Widget? image;
  final String label;
  final Brand? brand;

  /// Until the logo is on the phone, or when there is none.
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => Haptics.selection(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: selected ? t.accent : Colors.transparent, width: 2),
                ),
                child: image ?? BrandLogo(
                  brand: brand,
                  size: 40,
                  fallback: CategoryIconButton(icon: icon, color: t.textSecondary, square: true),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PhoebeText.caption(t).copyWith(color: selected ? t.accent : null),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [BrandTile]s in rows of five.
class BrandGrid extends StatelessWidget {
  const BrandGrid({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) => Wrap(
          runSpacing: 4,
          children: <Widget>[
            for (final Widget w in children) SizedBox(width: (c.maxWidth / 5).floorToDouble(), child: w),
          ],
        ),
      );
}
