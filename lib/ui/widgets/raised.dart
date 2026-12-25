import 'package:material_ui/material_ui.dart';

import '../haptics.dart';
import '../theme/tokens.dart';

/// A flat filled surface that dims while pressed and fires its haptic on
/// touch-down (plan §8.9). It was raised, with bevels, until the user found
/// that heavy (2026-12-25); [edgeColor] draws a border only where one means
/// something.
class RaisedSurface extends StatefulWidget {
  const RaisedSurface({
    super.key,
    required this.child,
    this.onTap,
    this.radius = Dim.radiusCard,
    this.color,
    this.edgeColor,
    this.padding = EdgeInsets.zero,
    this.width,
    this.height,
    this.haptic = HapticKind.light,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final Color? color;
  final Color? edgeColor;
  final EdgeInsetsGeometry padding;
  final double? width;
  final double? height;
  final HapticKind haptic;

  @override
  State<RaisedSurface> createState() => _RaisedSurfaceState();
}

class _RaisedSurfaceState extends State<RaisedSurface> {
  bool _down = false;

  void _setDown(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final bool tappable = widget.onTap != null;
    final Duration d = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 90);
    final BorderRadius radius = BorderRadius.circular(widget.radius);
    final Widget surface = AnimatedOpacity(
      duration: d,
      opacity: _down ? 0.7 : 1,
      child: Container(
        width: widget.width,
        height: widget.height,
        padding: widget.padding,
        decoration: BoxDecoration(
          color: widget.color ?? t.surface,
          borderRadius: radius,
          border: widget.edgeColor == null ? null : Border.all(color: widget.edgeColor!),
        ),
        clipBehavior: Clip.antiAlias,
        child: widget.child,
      ),
    );
    if (!tappable) return surface;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        _setDown(true);
        fireHaptic(widget.haptic);
      },
      onTapUp: (_) => _setDown(false),
      onTapCancel: () => _setDown(false),
      onTap: widget.onTap,
      child: surface,
    );
  }
}

/// A card: raised surface with the large radius.
class RaisedCard extends StatelessWidget {
  const RaisedCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
    this.accentEdge = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  /// Lime outline used for "needs attention" rows such as Review.
  final bool accentEdge;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return RaisedSurface(
      onTap: onTap,
      padding: padding,
      edgeColor: accentEdge ? t.accent.withValues(alpha: 0.35) : null,
      child: child,
    );
  }
}

/// Small raised pill: month picker, filters.
class RaisedPill extends StatelessWidget {
  const RaisedPill({
    super.key,
    required this.label,
    this.onTap,
    this.leading,
    this.accent = false,
  });

  final String label;
  final VoidCallback? onTap;
  final Widget? leading;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return RaisedSurface(
      radius: Dim.radiusPill,
      color: t.surfaceInset,
      onTap: onTap,
      haptic: HapticKind.selection,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (leading != null) ...<Widget>[leading!, const SizedBox(width: 8)],
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Geist',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: accent ? t.accent : t.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
