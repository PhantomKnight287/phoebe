/// Rupees for a foreign card payment whose message gives none. Pure Dart.
library;

/// Roughly what one unit costs, in paise (late 2026, with a card's markup).
/// Only a sanity check and a last resort; the card's own limit decides.
const Map<String, int> _roughPaise = <String, int>{
  'USD': 9300, 'EUR': 10500, 'GBP': 12200, 'AED': 2530, 'SGD': 7100, 'THB': 280, 'AUD': 6100, 'CAD': 6700,
};

/// [dropPaise] is how far the available limit fell, once other payments are
/// taken out. It is the price if the rate it implies is believable; null
/// means something else moved the limit too.
int? rupeesFromDrop(String currency, int foreignMinor, int? dropPaise) {
  if (dropPaise == null || dropPaise <= 0 || foreignMinor <= 0) return null;
  final int? rough = _roughPaise[currency];
  if (rough == null) return dropPaise;
  final double rate = dropPaise * 100 / foreignMinor;
  return rate > rough * 0.8 && rate < rough * 1.25 ? dropPaise : null;
}

/// An estimate from the [lastRate] seen (paise per unit), else the rough
/// table; null for a currency we know nothing about.
int? estimateRupees(String currency, int foreignMinor, {int? lastRate}) {
  final int? rate = lastRate ?? _roughPaise[currency];
  return rate == null ? null : (rate * foreignMinor / 100).round();
}
