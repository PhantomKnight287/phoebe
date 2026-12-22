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
  // Extra choices for custom categories.
  'coffee': LucideIcons.coffee,
  'pizza': LucideIcons.pizza,
  'beer': LucideIcons.beer,
  'car': LucideIcons.car,
  'train-front': LucideIcons.trainFront,
  'bike': LucideIcons.bike,
  'hotel': LucideIcons.hotel,
  'gift': LucideIcons.gift,
  'shirt': LucideIcons.shirt,
  'scissors': LucideIcons.scissors,
  'dumbbell': LucideIcons.dumbbell,
  'pill': LucideIcons.pill,
  'baby': LucideIcons.baby,
  'dog': LucideIcons.dog,
  'book': LucideIcons.book,
  'music': LucideIcons.music,
  'gamepad-2': LucideIcons.gamepad2,
  'tv': LucideIcons.tv,
  'smartphone': LucideIcons.smartphone,
  'laptop': LucideIcons.laptop,
  'wrench': LucideIcons.wrench,
  'briefcase': LucideIcons.briefcase,
  'landmark': LucideIcons.landmark,
  'piggy-bank': LucideIcons.piggyBank,
  'heart': LucideIcons.heart,
  'tag': LucideIcons.tag,
  'users': LucideIcons.users,
  'cloud': LucideIcons.cloud,
};

/// Icons offered when creating or editing a category, in display order.
List<String> get categoryIconChoices => _byName.keys.toList();
