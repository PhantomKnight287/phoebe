import 'package:material_ui/material_ui.dart';

import '../haptics.dart';
import '../icons.dart';
import '../theme/tokens.dart';
import 'raised.dart';

/// The raised lime key set into the bottom bar (plan §8.4).
class AddKey extends StatelessWidget {
  const AddKey({super.key, required this.onTap, this.size = 52});

  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return Semantics(
      button: true,
      label: 'Add transaction',
      child: RaisedSurface(
        width: size,
        height: size,
        radius: Dim.radiusKey,
        color: t.accentFill,
        edgeColor: t.accentFill,
        lowerEdgeColor: t.accentEdge,
        highlightColor: Colors.transparent,
        haptic: HapticKind.medium,
        onTap: onTap,
        child: Center(
          child: Icon(LucideIcons.plus, size: 26, color: t.onAccentFill),
        ),
      ),
    );
  }
}

/// Wide primary action: at most one per screen.
class PrimaryKey extends StatelessWidget {
  const PrimaryKey({
    super.key,
    required this.label,
    required this.onTap,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return RaisedSurface(
      height: height,
      radius: Dim.radiusKey,
      color: t.accentFill,
      edgeColor: t.accentFill,
      lowerEdgeColor: t.accentEdge,
      highlightColor: Colors.transparent,
      haptic: HapticKind.medium,
      onTap: onTap,
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Geist',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: t.onAccentFill,
          ),
        ),
      ),
    );
  }
}

/// Secondary action key.
class GhostKey extends StatelessWidget {
  const GhostKey({
    super.key,
    required this.label,
    required this.onTap,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    return RaisedSurface(
      height: height,
      radius: Dim.radiusKey,
      color: t.surfaceRaised,
      onTap: onTap,
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Geist',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: t.textPrimary,
          ),
        ),
      ),
    );
  }
}
