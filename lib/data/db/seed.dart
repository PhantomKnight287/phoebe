class SeedCategory {
  const SeedCategory(this.name, this.icon, this.colorToken, {this.countsAsSpend = true});
  final String name;

  /// Lucide icon name; mapped to an `IconData` in `lib/ui/icons.dart`.
  final String icon;

  /// Key into `PhoebeTokens.categories`.
  final String colorToken;
  final bool countsAsSpend;
}

/// Plan §4 seed categories, in display order.
const List<SeedCategory> seedCategories = <SeedCategory>[
  SeedCategory('Food & Dining', 'utensils', 'orange'),
  SeedCategory('Groceries', 'shopping-basket', 'green'),
  SeedCategory('Shopping', 'shopping-bag', 'pink'),
  SeedCategory('Transport', 'bus', 'sky'),
  SeedCategory('Fuel', 'fuel', 'amber'),
  SeedCategory('Electricity', 'zap', 'amber'),
  SeedCategory('Gas (piped)', 'flame', 'orange'),
  SeedCategory('Water', 'droplets', 'cyan'),
  SeedCategory('Mobile & Internet', 'wifi', 'periwinkle'),
  SeedCategory('Rent', 'house', 'sand'),
  SeedCategory('Subscriptions', 'repeat', 'purple'),
  SeedCategory('Health', 'heart-pulse', 'rose'),
  SeedCategory('Entertainment', 'clapperboard', 'purple'),
  SeedCategory('Travel', 'plane', 'teal'),
  SeedCategory('Personal Care', 'sparkles', 'rose'),
  SeedCategory('Education', 'graduation-cap', 'periwinkle'),
  SeedCategory('Fees & Charges', 'receipt', 'slate'),
  // Counts: the money is gone until who knows when (the user, 2026-12-25).
  SeedCategory('Investments', 'trending-up', 'teal'),
  // Money moved between own accounts has the kind Transfer and no category.
  // An expense filed here went to someone, so it counts.
  SeedCategory('Transfers', 'arrow-left-right', 'slate'),
  SeedCategory('Income', 'banknote', 'green', countsAsSpend: false),
  SeedCategory('Other', 'circle-ellipsis', 'slate'),
];

