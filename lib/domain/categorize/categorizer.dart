import '../enums.dart';
import 'normalize.dart';
import 'seed_rules.dart';

/// A `merchant_rules` row the user made.
class UserRule {
  const UserRule({required this.matchType, required this.pattern, required this.categoryId, this.priority = 0});
  final RuleMatchType matchType;

  /// Normalised text (see [merchantKey]), a VPA, or a regular expression.
  final String pattern;
  final int categoryId;
  final int priority;
}

class Guess {
  const Guess(this.categoryId, this.confidence);
  static const Guess none = Guess(null, 0);
  final int? categoryId;
  final int confidence;
}

/// Below this a guess is not trusted and the user is asked (plan §7.4).
const int minConfidence = 60;

/// Confidence of a category that came with the message itself (an imported
/// export the user had already sorted). Same as a learned merchant.
const int sourceConfidence = 95;

/// Picks a category for a merchant (plan §7.2 order, §7.3 confidence).
/// Pure: no database, no network.
class Categorizer {
  Categorizer({required this.categoryIds, required List<UserRule> userRules, required this.learned})
      : userRules = userRules.toList()..sort((UserRule a, UserRule b) => b.priority.compareTo(a.priority));

  /// Category name -> id, for the seed rules.
  final Map<String, int> categoryIds;
  final List<UserRule> userRules;

  /// Merchant key -> the category the user gave that merchant.
  final Map<String, int> learned;

  Guess guess({required String merchant, String? vpa}) {
    final String key = merchantKey(merchant, vpa);
    final String address =
        (merchant.contains('@') ? merchant : vpa ?? '').trim().toLowerCase().replaceFirst(RegExp(r'^\*+'), '');
    for (final UserRule r in userRules) {
      if (_matches(r, key, address)) return Guess(r.categoryId, 100);
    }
    final Guess seeded = _seed(key, address);
    if (seeded.categoryId != null && seeded.confidence >= 90) return seeded;
    // Kept ahead of the dictionary: it is the user's own choice and the more
    // confident of the two.
    final int? known = learned[key];
    if (key.isNotEmpty && known != null) return Guess(known, 95);
    return seeded;
  }

  /// The built-in name [merchant] is known by, or null.
  static SeedRule? builtInFor(String merchant, String? vpa) {
    final String key = merchantKey(merchant, vpa);
    final String? handle = vpaHandle(merchant.contains('@') ? merchant : vpa)?.replaceFirst(RegExp(r'^\*+'), '');
    if (handle != null) {
      for (final MapEntry<String, String> e in seedVpaPrefixes.entries) {
        // "payzomato@..." is shown under the shop's plain name.
        if (handle.startsWith(e.key)) return _best(normalizeMerchant(e.key)) ?? SeedRule(e.key, e.value);
      }
    }
    return _best(key.contains('@') ? normalizeMerchant(vpaHandle(key) ?? '') : key);
  }

  /// The longest matching name wins: "swiggy instamart" over "swiggy".
  static SeedRule? _best(String text) {
    if (text.isEmpty) return null;
    SeedRule? best;
    for (final SeedRule r in seedRules) {
      if ((best == null || r.pattern.length > best.pattern.length) && _phraseIn(r, text)) best = r;
    }
    return best;
  }

  /// Whether a rule of [type] for [pattern] is about this payee.
  static bool applies(RuleMatchType type, String pattern, {required String merchant, String? vpa}) => _matches(
        UserRule(matchType: type, pattern: pattern, categoryId: 0),
        merchantKey(merchant, vpa),
        (merchant.contains('@') ? merchant : vpa ?? '').trim().toLowerCase().replaceFirst(RegExp(r'^\*+'), ''),
      );

  static bool _matches(UserRule r, String key, String address) {
    if (r.pattern.isEmpty) return false;
    if (r.matchType == RuleMatchType.vpa) return address == r.pattern.toLowerCase();
    if (key.isEmpty) return false;
    switch (r.matchType) {
      case RuleMatchType.exact:
        return key == r.pattern;
      case RuleMatchType.prefix:
        return key.startsWith(r.pattern);
      case RuleMatchType.contains:
        return key.contains(r.pattern);
      case RuleMatchType.words:
        final String text = key.contains('@') ? normalizeMerchant(vpaHandle(key) ?? '') : key;
        return ' $text '.contains(' ${r.pattern} ');
      case RuleMatchType.regex:
        try {
          return RegExp(r.pattern).hasMatch(key);
        } on FormatException {
          return false;
        }
      case RuleMatchType.vpa:
        return false;
    }
  }

  Guess _seed(String key, String address) {
    final String? handle = vpaHandle(address);
    if (handle != null) {
      for (final MapEntry<String, String> e in seedVpaPrefixes.entries) {
        if (handle.startsWith(e.key)) return _named(e.value, 90);
      }
    }
    final String text = key.contains('@') ? normalizeMerchant(vpaHandle(key) ?? '') : key;
    final SeedRule? best = _best(text);
    if (best == null || best.category == null) return Guess.none;
    final bool atStart = text == best.pattern || text.startsWith('${best.pattern} ');
    return _named(best.category!, best.biller ? 90 : (atStart ? 85 : 70));
  }

  /// Whole words only, so "ola" never matches "cola".
  static bool _phraseIn(SeedRule r, String text) => switch (r.at) {
        SeedMatch.whole => text == r.pattern,
        SeedMatch.start => text == r.pattern || text.startsWith('${r.pattern} '),
        SeedMatch.anywhere => ' $text '.contains(' ${r.pattern} '),
      };

  Guess _named(String category, int confidence) {
    final int? id = categoryIds[category];
    return id == null ? Guess.none : Guess(id, confidence);
  }
}
