import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/seed.dart';
import 'package:phoebe/domain/categorize/categorizer.dart';
import 'package:phoebe/domain/categorize/seed_rules.dart';
import 'package:phoebe/domain/enums.dart';

final List<String> names = <String>[for (final SeedCategory c in seedCategories) c.name];
final Map<String, int> ids = <String, int>{for (int i = 0; i < names.length; i++) names[i]: i + 1};

Categorizer make({List<UserRule> rules = const <UserRule>[], Map<String, int> learned = const <String, int>{}, Map<String, int>? categories}) =>
    Categorizer(categoryIds: categories ?? ids, userRules: rules, learned: learned);

void main() {
  (String?, int) guess(String merchant, {String? vpa}) {
    final Guess g = make().guess(merchant: merchant, vpa: vpa);
    return (g.categoryId == null ? null : names[g.categoryId! - 1], g.confidence);
  }

  group('seed dictionary', () {
    const Map<String, (String?, int)> cases = <String, (String?, int)>{
      'ZOMATO': ('Food & Dining', 85),
      'Zomato Online Order': ('Food & Dining', 85),
      'zomato-orderpaytm': ('Food & Dining', 85),
      'The Zomato Store': ('Food & Dining', 70),
      'BLINKIT': ('Groceries', 85),
      'Swiggy Instamart': ('Groceries', 85),
      'SWIGGY': ('Food & Dining', 85),
      'WWW AMAZON IN': ('Shopping', 85),
      'Amazon India': ('Shopping', 85),
      'AMAZON PAY': (null, 0),
      'Samsung Pay': (null, 0),
      'TPDDL': ('Electricity', 90),
      'BSES Rajdhani Power': ('Electricity', 90),
      'IGL': ('Gas (piped)', 90),
      'MNGL': ('Gas (piped)', 90),
      'Delhi Jal Board': ('Water', 90),
      'NETFLIX COM': ('Subscriptions', 85),
      'GOOGLE PLAY APP CYBS SI': ('Subscriptions', 85),
      'GOOGLEPLAY': ('Subscriptions', 85),
      'APPLE.COM/BILL': ('Subscriptions', 85),
      'Jio Prepaid Recharges': ('Mobile & Internet', 85),
      'JIOMART': ('Groceries', 85),
      'AIR INDIA': ('Travel', 85),
      'Indian Oil': ('Fuel', 85),
      'Uber India': ('Transport', 85),
      'PUNE MAHANAGAR PARIVAHAN': ('Transport', 85),
      'Zerodha Broking': ('Investments', 85),
      'Vi': ('Mobile & Internet', 85),
      'IRCTC': ('Transport', 85),
      'Annual Fee': ('Fees & Charges', 85),
      // Short names must not match inside other words or names.
      'COLA SHOP': (null, 0),
      'VI JAY STORES': (null, 0),
      'SHELLY FASHIONS': (null, 0),
      'RAVI KUMAR': (null, 0),
      'XYZ ENTERPRISES': (null, 0),
      '': (null, 0),
    };
    cases.forEach((String m, (String?, int) want) {
      test('"$m" -> ${want.$1} ${want.$2}', () => expect(guess(m), want));
    });
  });

  group('VPA', () {
    test('a known handle prefix is 90', () {
      expect(guess('payzomato@hdfcbank'), ('Food & Dining', 90));
      expect(guess('Some Name', vpa: 'swiggy.stores@axb'), ('Food & Dining', 90));
    });
    test('a person is not matched', () => expect(guess('user8356@hdfcbank'), (null, 0)));
    test('Google Pay itself is not Google Play', () => expect(guess('googlepay@axisbank'), (null, 0)));
  });

  group('resolution order', () {
    UserRule rule(String pattern, String cat, {RuleMatchType type = RuleMatchType.exact, int priority = 0}) =>
        UserRule(matchType: type, pattern: pattern, categoryId: ids[cat]!, priority: priority);

    test('a user rule beats every other source, at 100', () {
      final Guess g = make(rules: <UserRule>[rule('zomato', 'Travel')], learned: <String, int>{'zomato': ids['Rent']!})
          .guess(merchant: 'Zomato Pvt Ltd');
      expect((g.categoryId, g.confidence), (ids['Travel'], 100));
    });
    test('the higher priority user rule wins', () {
      final Guess g = make(rules: <UserRule>[
        rule('xyz', 'Travel', type: RuleMatchType.prefix),
        rule('xyz shop', 'Rent', priority: 5),
      ]).guess(merchant: 'XYZ Shop');
      expect(g.categoryId, ids['Rent']);
    });
    test('what a payee is known by', () {
      String? by(String m, {String? vpa}) => Categorizer.builtInFor(m, vpa)?.pattern;
      expect(by('ZOMATO LTD'), 'zomato');
      expect(by('Swiggy Instamart'), 'swiggy instamart');
      expect(by('payzomato@hdfcbank'), isNotNull);
      expect(by('Sharma Stores'), isNull);
    });
    test('match types', () {
      int? of(RuleMatchType t, String p, String m, {String? vpa}) =>
          make(rules: <UserRule>[rule(p, 'Rent', type: t)]).guess(merchant: m, vpa: vpa).categoryId;
      expect(of(RuleMatchType.exact, 'qq', 'QQ'), ids['Rent']);
      expect(of(RuleMatchType.exact, 'qq', 'QQ two'), isNull);
      expect(of(RuleMatchType.prefix, 'qq', 'QQ two'), ids['Rent']);
      expect(of(RuleMatchType.contains, 'wo', 'QQ two'), ids['Rent']);
      expect(of(RuleMatchType.words, 'two', 'QQ two'), ids['Rent']);
      expect(of(RuleMatchType.words, 'wo', 'QQ two'), isNull, reason: 'whole words only');
      expect(of(RuleMatchType.regex, r'^q+ t', 'QQ two'), ids['Rent']);
      expect(of(RuleMatchType.regex, r'(', 'QQ two'), isNull, reason: 'a broken pattern is skipped');
      expect(of(RuleMatchType.vpa, 'landlord@ybl', 'Mr L', vpa: 'Landlord@ybl'), ids['Rent']);
    });
    test('a learned merchant is 95', () {
      final Guess g = make(learned: <String, int>{'xyz': ids['Rent']!}).guess(merchant: 'XYZ Pvt Ltd');
      expect((g.categoryId, g.confidence), (ids['Rent'], 95));
    });
    test('a seed category the user deleted gives no guess', () {
      expect(make(categories: <String, int>{}).guess(merchant: 'ZOMATO').categoryId, isNull);
    });
  });

  group('seed list', () {
    test('has at least 250 entries, each used once, pointing at real categories', () {
      final List<SeedRule> all = seedRules;
      expect(all.length, greaterThanOrEqualTo(250));
      expect(all.map((SeedRule r) => r.pattern).toSet().length, all.length);
      for (final SeedRule r in all) {
        expect(r.category == null || names.contains(r.category), isTrue, reason: r.pattern);
        expect(make().guess(merchant: r.pattern).categoryId, r.category == null ? isNull : ids[r.category], reason: 'unreachable: ${r.pattern}');
      }
    });
  });
}
