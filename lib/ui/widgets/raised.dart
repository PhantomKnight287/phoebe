import 'package:material_ui/material_ui.dart';

import '../haptics.dart';
import '../theme/tokens.dart';

/// The CRED-style raised surface (plan §8.1): a 1px edge, a lighter top
/// highlight and a hard darker lower edge. Presses in on touch-down and fires
/// its haptic at the same moment (plan §8.9).
class RaisedSurface extends StatefulWidget {
  const RaisedSurface({
    super.key,
    required this.child,
    this.onTap,
    this.radius = Dim.radiusCard,
    this.color,
    this.edgeColor,
    this.lowerEdgeColor,
    this.highlightColor,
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
  final Color? lowerEdgeColor;
  final Color? highlightColor;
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
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final double lift = (!tappable || _down) ? 0 : 3;
    final Duration d = reduce
        ? Duration.zero
        : const Duration(milliseconds: 90);
    final double inner = widget.radius - 1;
    final Widget surface = AnimatedContainer(
      duration: d,
      curve: Curves.easeOutCubic,
      width: widget.width,
      height: widget.height,
      transform: Matrix4.translationValues(0, (tappable && _down) ? 2 : 0, 0),
      padding: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        color: widget.edgeColor ?? t.edge,
        borderRadius: BorderRadius.circular(widget.radius),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: widget.lowerEdgeColor ?? t.edgeDark,
            offset: Offset(0, lift),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(inner),
        child: Stack(
          fit: StackFit.passthrough,
          children: <Widget>[
            Container(
              color: widget.color ?? t.surface,
              padding: widget.padding,
              child: widget.child,
            ),
            Positioned(
              top: 0,
              left: widget.radius * 0.6,
              right: widget.radius * 0.6,
              height: 1,
              child: ColoredBox(color: widget.highlightColor ?? t.edgeLight),
            ),
          ],
        ),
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
