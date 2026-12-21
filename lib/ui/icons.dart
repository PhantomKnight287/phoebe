import 'package:flutter/widgets.dart' show IconData;
import 'package:lucide_icons_flutter/lucide_icons.dart';

export 'package:lucide_icons_flutter/lucide_icons.dart' show LucideIcons;

/// Seed categories store a Lucide icon *name*; this maps it to the glyph.
/// Unknown names fall back to a neutral dot icon, never a crash.
IconData categoryIcon(String? name) => _byName[name] ?? LucideIcons.circleEllipsis;

final Map<String, IconData> _byName = <String, IconData>{
  'utensils': LucideIcons.utensils,
  'shopping-basket': LucideIcons.shoppingBasket,
  'shopping-bag': LucideIcons.shoppingBag,
  'bus': LucideIcons.bus,
  'fuel': LucideIcons.fuel,
  'zap': LucideIcons.zap,
  'flame': LucideIcons.flame,
  'droplets': LucideIcons.droplets,
  'wifi': LucideIcons.wifi,
  'house': LucideIcons.house,
  'repeat': LucideIcons.repeat,
  'heart-pulse': LucideIcons.heartPulse,
  'clapperboard': LucideIcons.clapperboard,
  'plane': LucideIcons.plane,
  'sparkles': LucideIcons.sparkles,
  'graduation-cap': LucideIcons.graduationCap,
  'receipt': LucideIcons.receipt,
  'trending-up': LucideIcons.trendingUp,
  'arrow-left-right': LucideIcons.arrowLeftRight,
  'banknote': LucideIcons.banknote,
  'circle-ellipsis': LucideIcons.circleEllipsis,
};
