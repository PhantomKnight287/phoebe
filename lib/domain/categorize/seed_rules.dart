/// Built-in merchant dictionary (plan §7.2). Pure data. Patterns are written
/// the way `normalizeMerchant` leaves a name: lower case, words separated by
/// one space, no punctuation. Bump [seedRulesVersion] after any change, so
/// uncategorised transactions are looked at again.
library;

const int seedRulesVersion = 2;

enum SeedMatch {
  /// The name is exactly this. For very short or everyday words.
  whole,

  /// The name starts with this.
  start,

  /// These words appear anywhere in the name.
  anywhere,
}

class SeedRule {
  const SeedRule(this.pattern, this.category, {this.at = SeedMatch.anywhere, this.biller = false});
  final String pattern;

  /// Null: known, but it says nothing about what was bought (a wallet), so
  /// ask the user instead of falling through to a shorter match.
  final String? category;
  final SeedMatch at;

  /// A utility biller name, which arrives clean through BBPS (confidence 90).
  final bool biller;
}

/// UPI handle prefixes of large merchants. Long, distinctive names only:
/// people's handles start with ordinary words.
const Map<String, String> seedVpaPrefixes = <String, String>{
  'zomato': 'Food & Dining',
  'payzomato': 'Food & Dining',
  'swiggyinstamart': 'Groceries',
  'swiggy': 'Food & Dining',
  'blinkit': 'Groceries',
  'grofers': 'Groceries',
  'zeptonow': 'Groceries',
  'bigbasket': 'Groceries',
  'flipkart': 'Shopping',
  'myntra': 'Shopping',
  'uberindia': 'Transport',
  'olacabs': 'Transport',
  'rapido': 'Transport',
  'irctc': 'Transport',
  'netflix': 'Subscriptions',
  'spotify': 'Subscriptions',
  'airtel': 'Mobile & Internet',
  'makemytrip': 'Travel',
  'pharmeasy': 'Health',
  'zerodha': 'Investments',
};

final List<SeedRule> seedRules = <SeedRule>[
  // Wallets and payment apps: the payee is hidden, so never guess.
  for (final String p in const <String>['amazon pay', 'amazonpay', 'google pay', 'samsung pay', 'airtel payments bank', 'jio payments bank'])
    SeedRule(p, null),

  for (final MapEntry<String, List<String>> e in _billers.entries)
    for (final String p in e.value) SeedRule(p, e.key, biller: true),
  for (final MapEntry<String, List<String>> e in _anywhere.entries)
    for (final String p in e.value) SeedRule(p, e.key),
  for (final MapEntry<String, List<String>> e in _start.entries)
    for (final String p in e.value) SeedRule(p, e.key, at: SeedMatch.start),
  for (final MapEntry<String, List<String>> e in _whole.entries)
    for (final String p in e.value) SeedRule(p, e.key, at: SeedMatch.whole),
];

const Map<String, List<String>> _billers = <String, List<String>>{
  'Electricity': <String>[
    'tpddl', 'tata power', 'bses', 'bses rajdhani', 'bses yamuna', 'msedcl', 'mahavitaran', 'mahadiscom', 'bescom',
    'adani electricity', 'torrent power', 'cesc', 'uppcl', 'pspcl', 'dhbvn', 'uhbvn', 'tneb', 'tangedco', 'kseb',
    'tsspdcl', 'apspdcl', 'jvvnl', 'wbsedcl', 'pgvcl', 'mgvcl', 'dgvcl', 'ugvcl', 'hescom', 'mescom', 'noida power',
  ],
  'Gas (piped)': <String>[
    'igl', 'indraprastha gas', 'mngl', 'maharashtra natural gas', 'adani total gas', 'adani gas', 'gujarat gas',
    'mahanagar gas', 'gail gas', 'sabarmati gas', 'indane gas', 'bharat gas', 'hp gas',
  ],
  'Water': <String>['delhi jal board', 'djb', 'bwssb', 'hmwssb', 'jal board', 'jal kal', 'water board'],
};

/// What is built in, for showing: category to the names it is known by.
Map<String, List<String>> builtInNames() {
  final Map<String, List<String>> out = <String, List<String>>{};
  for (final Map<String, List<String>> m in <Map<String, List<String>>>[_anywhere, _start, _whole, _billers]) {
    m.forEach((String c, List<String> names) => (out[c] ??= <String>[]).addAll(names));
  }
  for (final List<String> l in out.values) {
    l.sort();
  }
  return out;
}

const Map<String, List<String>> _anywhere = <String, List<String>>{
  'Food & Dining': <String>[
    'zomato', 'swiggy', 'eatsure', 'dominos', 'dominos pizza', 'mcdonalds', 'mc donalds', 'kfc', 'burger king', 'starbucks', 'third wave',
    'blue tokai', 'chaayos', 'pizza hut', 'cafe coffee day', 'barista', 'faasos', 'behrouz', 'haldiram', 'haldirams',
    'bikanervala', 'wow momo', 'barbeque nation', 'baskin robbins', 'naturals ice cream', 'theobroma', 'chai point',
    'taco bell', 'tim hortons', 'costa coffee', 'freshmenu', 'box8', 'magicpin', 'dineout', 'eazydiner', 'la pinoz',
    'biryani by kilo', 'social offline', 'sagar ratna', 'restaurant', 'cafe', 'dhaba', 'bakery',
  ],
  'Groceries': <String>[
    'blinkit', 'grofers', 'zepto', 'zeptonow', 'instamart', 'swiggy instamart', 'bigbasket', 'big basket', 'bbnow', 'bb now', 'bbdaily', 'dmart', 'd mart',
    'avenue supermarts', 'jiomart', 'reliance fresh', 'reliance smart', 'more retail', 'natures basket', 'spencers',
    'star bazaar', 'big bazaar', 'country delight', 'milkbasket', 'mother dairy', 'licious', 'freshtohome', 'modern bazaar',
    'metro cash and carry', 'supermarket', 'kirana',
  ],
  'Shopping': <String>[
    'amazon', 'flipkart', 'myntra', 'ajio', 'nykaa', 'meesho', 'croma', 'reliance digital', 'decathlon', 'ikea', 'tata cliq',
    'tatacliq', 'vijay sales', 'pepperfry', 'urban ladder', 'lenskart', 'zudio', 'westside', 'pantaloons', 'shoppers stop',
    'max fashion', 'reliance trends', 'uniqlo', 'zara', 'bewakoof', 'snapdeal', 'firstcry', 'miniso', 'levis', 'fabindia',
    'boat lifestyle', 'samsung', 'home centre', 'souled store',
  ],
  'Transport': <String>[
    'uber', 'rapido', 'namma yatri', 'irctc', 'dmrc', 'delhi metro', 'mumbai metro', 'pune metro', 'metro rail', 'fastag',
    'redbus', 'blusmart', 'olacabs', 'ola cabs', 'ola money', 'pune mahanagar parivahan', 'pmpml', 'msrtc', 'ksrtc', 'bmtc', 'chalo',
    'yulu', 'uts', 'parking',
  ],
  'Fuel': <String>[
    'iocl', 'indian oil', 'indianoil', 'hpcl', 'hindustan petroleum', 'bpcl', 'bharat petroleum', 'nayara', 'jio bp',
    'petrol', 'filling station', 'fuel station',
  ],
  'Mobile & Internet': <String>[
    'airtel', 'vodafone', 'vodafone idea', 'bsnl', 'mtnl', 'act fibernet', 'hathway', 'excitel', 'jiofiber',
    'reliance jio', 'tata play fiber', 'tikona', 'myvi',
  ],
  'Subscriptions': <String>[
    'netflix', 'spotify', 'youtube premium', 'youtube', 'google play', 'googleplay', 'google one', 'google cloud', 'apple com bill', 'hotstar',
    'jiohotstar', 'prime video', 'amazon prime', 'sony liv', 'sonyliv', 'zee5', 'openai', 'chatgpt', 'github', 'figma', 'anthropic', 'claude ai',
    'icloud', 'dropbox', 'audible', 'proton ag', 'adobe', 'canva', 'tata play', 'linkedin', 'microsoft 365',
  ],
  'Health': <String>[
    'apollo pharmacy', 'apollo', '1mg', 'tata 1mg', 'pharmeasy', 'netmeds', 'practo', 'medplus', 'cult fit', 'cultfit', 'curefit', 'lal pathlabs',
    'dr lal', 'thyrocare', 'metropolis', 'fortis', 'max healthcare', 'manipal hospital', 'pharmacy', 'chemist', 'hospital',
    'clinic', 'diagnostics', 'medicos', 'medical store',
  ],
  'Entertainment': <String>[
    'bookmyshow', 'pvr', 'inox', 'cinepolis', 'steamgames', 'steam purchase', 'playstation', 'xbox', 'nintendo',
    'epic games', 'dream11', 'wonderla', 'smaaash',
  ],
  'Travel': <String>[
    'makemytrip', 'goibibo', 'cleartrip', 'ixigo', 'air india', 'akasa', 'akasa air', 'spicejet', 'vistara', 'oyo', 'oyo rooms', 'airbnb', 'booking com',
    'agoda', 'easemytrip', 'yatra', 'zostel', 'treebo', 'fabhotels', 'taj hotels', 'marriott', 'expedia', 'interglobe aviation',
  ],
  'Personal Care': <String>['urban company', 'urbanclap', 'lakme salon', 'looks salon', 'naturals salon', 'salon', 'barber', 'geetanjali salon'],
  'Education': <String>[
    'udemy', 'coursera', 'unacademy', 'byjus', 'physics wallah', 'vedantu', 'duolingo', 'upgrad', 'simplilearn',
    'indiragandhinationalopnew', 'ignou',
  ],
  'Fees & Charges': <String>[
    'annual fee', 'late fee', 'gst on', 'finance charge', 'finance charges', 'surcharge', 'forex markup', 'card charges', 'joining fee', 'processing fee',
  ],
  'Investments': <String>[
    'zerodha', 'groww', 'kuvera', 'indian clearing corp', 'nps', 'nps trust', 'ppf', 'indmoney', 'upstox', 'angel one', 'smallcase', 'etmoney',
    'paytm money', 'mutual fund', 'nippon india mutual', 'icici prudential amc', 'bse star mf', 'dhan',
  ],
  'Rent': <String>['nobroker', 'nobroker rent', 'house rent', 'stanza living', 'zolostays'],
};

/// Safe only as the first word: they are ordinary words or short.
const Map<String, List<String>> _start = <String, List<String>>{
  'Transport': <String>['ola'],
  'Fuel': <String>['shell'],
  'Mobile & Internet': <String>['jio'],
  'Subscriptions': <String>['notion', 'claude'],
  'Travel': <String>['indigo'],
};

const Map<String, List<String>> _whole = <String, List<String>>{
  'Mobile & Internet': <String>['vi', 'vi postpaid', 'vi prepaid', 'act'],
  'Investments': <String>['coin'],
  'Transport': <String>['metro'],
};
