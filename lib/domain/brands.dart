/// Brands Phoebe can show a logo for. The addresses are fixed: nothing from a
/// message or a transaction is ever put in one. Pure Dart.
library;

import 'categorize/normalize.dart';

/// Whose rails a card runs on.
enum CardNetwork { visa, mastercard, rupay, amex, diners }

class Brand {
  const Brand._(this.id, this.name, this._path);

  /// Also the logo's file name on the phone.
  final String id;
  final String name;
  final String _path;

  Uri get logo => Uri.parse(_path);

  @override
  bool operator ==(Object other) => other is Brand && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

const String _pg = 'https://cashfreelogo.cashfree.com/assets_images/pg';
const String _icons = 'https://www.google.com/s2/favicons?sz=128&domain=';

/// Institutions, with the words an account's bank name may start with.
final Map<Brand, List<String>> _banks = <Brand, List<String>>{
  const Brand._('hdfc', 'HDFC Bank', '$_pg/nb/128/hdfc.png'): const <String>['hdfc'],
  const Brand._('axis', 'Axis Bank', '$_pg/nb/128/axis.png'): const <String>['axis'],
  const Brand._('icici', 'ICICI Bank', '$_pg/nb/128/icici.png'): const <String>['icici'],
  const Brand._('sbi', 'SBI', '$_pg/nb/128/sbi.png'): const <String>['sbi', 'state bank of india'],
  const Brand._('kotak', 'Kotak Bank', '$_pg/nb/128/kotak.png'): const <String>['kotak'],
  const Brand._('idfc', 'IDFC First Bank', '$_pg/nb/128/idfc.png'): const <String>['idfc'],
  const Brand._('indusind', 'IndusInd Bank', '$_pg/nb/128/indusind.png'): const <String>['indusind'],
  const Brand._('yes', 'Yes Bank', '$_pg/nb/128/yes.png'): const <String>['yes'],
  const Brand._('federal', 'Federal Bank', '$_pg/nb/128/federal.png'): const <String>['federal'],
};

final Map<Brand, List<String>> _wallets = <Brand, List<String>>{
  const Brand._('paytm', 'Paytm', '$_pg/wallet/128/paytm.png'): const <String>['paytm'],
  const Brand._('phonepe', 'PhonePe', '$_pg/wallet/128/phonepe.png'): const <String>['phonepe'],
  const Brand._('gpay', 'Google Pay', '$_pg/upi/128/gpay.png'): const <String>['google pay', 'gpay'],
};

const Map<CardNetwork, Brand> _networks = <CardNetwork, Brand>{
  CardNetwork.visa: Brand._('visa', 'Visa', '$_pg/card/128/visa.png'),
  CardNetwork.mastercard: Brand._('mastercard', 'Mastercard', '$_pg/card/128/mastercard.png'),
  CardNetwork.rupay: Brand._('rupay', 'RuPay', '$_pg/card/128/rupay.png'),
  CardNetwork.amex: Brand._('amex', 'Amex', '$_pg/card/128/amex.png'),
  CardNetwork.diners: Brand._('diners', 'Diners Club', '$_pg/card/128/diners.png'),
};

class _Shop {
  const _Shop(this.brand, this.names, this.handles);
  final Brand brand;

  /// How its name starts. Only [_shopWords] may follow.
  final List<String> names;

  /// How its UPI ids start. Only [_handleWords] may follow.
  final List<String> handles;
}

/// What companies add to their name. Anything else after a brand's name
/// ("Amazon Traders", "Swiggy Kumar") is somebody else.
const Set<String> _shopWords = <String>{
  'india', 'pay', 'payments', 'instamart', 'marketplace', 'marketplaces', 'internet', 'systems', 'seller', 'services',
  'service', 'retail', 'now', 'money', 'food', 'online', 'order', 'orders', 'technologies', 'technology', 'entertainment',
  'private', 'limited', 'ltd', 'pvt', 'designs', 'commerce', 'media', 'com', 'in', 'co', 'www', 'dineout', 'genie',
  'grocery', 'groceries', 'minutes', 'fresh', 'prime', 'web', 'upi', 'autopay', 'trip', 'trips', 'help', 'rides',
};

final RegExp _handleWords = RegExp(
    r'^(?:[.\-_]|\d|upi|pay|orders?|online|food|india|systems|instamart|stores?|now|payu|rzp|razorpay|esbz|jkb|bbps|cf|payments?'
    r'|com|in|grocery|retail|marketplace|internet|seller|services|autopay)*$');

/// Look at an icon before adding its shop: some sites only have a blurry one.
const List<_Shop> _shops = <_Shop>[
  _Shop(Brand._('blinkit', 'Blinkit', '${_icons}blinkit.com'), <String>['blinkit', 'grofers', 'blink commerce'], <String>['blinkit', 'grofers']),
  _Shop(Brand._('zepto', 'Zepto', '${_icons}zeptonow.com'), <String>['zepto', 'zeptonow'], <String>['zepto']),
  _Shop(Brand._('swiggy', 'Swiggy', '${_icons}swiggy.com'), <String>['swiggy'], <String>['swiggy']),
  _Shop(Brand._('zomato', 'Zomato', '${_icons}zomato.com'), <String>['zomato'], <String>['zomato', 'payzomato']),
  _Shop(Brand._('flipkart', 'Flipkart', '${_icons}flipkart.com'), <String>['flipkart'], <String>['flipkart']),
  _Shop(Brand._('myntra', 'Myntra', '${_icons}myntra.com'), <String>['myntra'], <String>['myntra']),
  _Shop(Brand._('amazon', 'Amazon', '${_icons}amazon.in'), <String>['amazon', 'amazonpay'], <String>['amazon']),
  _Shop(Brand._('uber', 'Uber', '${_icons}uber.com'), <String>['uber'], <String>['uber']),
  _Shop(Brand._('netflix', 'Netflix', '${_icons}netflix.com'), <String>['netflix'], <String>['netflix']),
  _Shop(Brand._('bigbasket', 'BigBasket', '${_icons}bigbasket.com'), <String>['bigbasket', 'big basket'], <String>['bigbasket']),
  _Shop(Brand._('actfibernet', 'ACT Fibernet', '${_icons}actcorp.in'), <String>['act fibernet', 'atria convergence'], <String>[]),
  _Shop(Brand._('airbnb', 'Airbnb', '${_icons}airbnb.com'), <String>['airbnb'], <String>[]),
  _Shop(Brand._('airindia', 'Air India', '${_icons}airindia.com'), <String>['air india'], <String>[]),
  _Shop(Brand._('anthropic', 'Claude', '${_icons}claude.ai'), <String>['anthropic', 'claude', 'claude ai', 'anthropic claude sub'], <String>[]),
  _Shop(Brand._('apple', 'Apple', '${_icons}apple.com'), <String>['apple', 'apple services', 'itunes'], <String>[]),
  _Shop(Brand._('booking', 'Booking.com', '${_icons}booking.com'), <String>['booking com'], <String>[]),
  _Shop(Brand._('bookmyshow', 'BookMyShow', '${_icons}bookmyshow.com'), <String>['bookmyshow', 'book my show', 'bigtree entertainment'], <String>[]),
  _Shop(Brand._('burgerking', 'Burger King', '${_icons}burgerking.in'), <String>['burger king'], <String>[]),
  _Shop(Brand._('cleartrip', 'Cleartrip', '${_icons}cleartrip.com'), <String>['cleartrip'], <String>[]),
  _Shop(Brand._('countrydelight', 'Country Delight', '${_icons}countrydelight.in'), <String>['country delight'], <String>[]),
  _Shop(Brand._('cred', 'CRED', '${_icons}cred.club'), <String>['cred', 'cred club'], <String>[]),
  _Shop(Brand._('croma', 'Croma', '${_icons}croma.com'), <String>['croma', 'infiniti retail'], <String>[]),
  _Shop(Brand._('decathlon', 'Decathlon', '${_icons}decathlon.in'), <String>['decathlon', 'decathlon sports'], <String>[]),
  _Shop(Brand._('delhimetro', 'Delhi Metro', '${_icons}delhimetrorail.com'), <String>['delhi metro', 'dmrc', 'delhi metro rail', 'delhi metro rail corporation'], <String>[]),
  _Shop(Brand._('dmart', 'DMart', '${_icons}dmart.in'), <String>['dmart', 'd mart', 'avenue supermarts'], <String>[]),
  _Shop(Brand._('dominos', "Domino's", '${_icons}dominos.co.in'), <String>['dominos', 'dominos pizza'], <String>[]),
  _Shop(Brand._('goibibo', 'Goibibo', '${_icons}goibibo.com'), <String>['goibibo'], <String>[]),
  _Shop(Brand._('google', 'Google', '${_icons}google.com'), <String>['google', 'google play', 'google cloud', 'google workspace', 'google one'], <String>[]),
  _Shop(Brand._('haldirams', "Haldiram's", '${_icons}haldirams.com'), <String>['haldiram', 'haldirams'], <String>[]),
  _Shop(Brand._('hamleys', 'Hamleys', '${_icons}hamleys.in'), <String>['hamleys', 'hamley'], <String>[]),
  _Shop(Brand._('hotstar', 'JioHotstar', '${_icons}hotstar.com'), <String>['hotstar', 'jiohotstar', 'disney hotstar'], <String>[]),
  _Shop(Brand._('indigo', 'IndiGo', '${_icons}goindigo.in'), <String>['indigo airlines', 'interglobe aviation'], <String>[]),
  _Shop(Brand._('jiomart', 'JioMart', '${_icons}jiomart.com'), <String>['jiomart'], <String>[]),
  _Shop(Brand._('lenskart', 'Lenskart', '${_icons}lenskart.com'), <String>['lenskart', 'lenskart solutions'], <String>[]),
  _Shop(Brand._('linkedin', 'LinkedIn', '${_icons}linkedin.com'), <String>['linkedin'], <String>[]),
  _Shop(Brand._('makemytrip', 'MakeMyTrip', '${_icons}makemytrip.com'), <String>['makemytrip', 'make my trip'], <String>[]),
  _Shop(Brand._('mcd', "McDonald's", '${_icons}mcdelivery.co.in'), <String>['mcdonalds', 'mc donalds', 'mcdonald', 'mcdelivery'], <String>[]),
  _Shop(Brand._('nike', 'Nike', '${_icons}nike.com'), <String>['nike'], <String>[]),
  _Shop(Brand._('nykaa', 'Nykaa', '${_icons}nykaa.com'), <String>['nykaa', 'nykaa e retail', 'nykaa fashion'], <String>[]),
  _Shop(Brand._('openai', 'OpenAI', '${_icons}openai.com'), <String>['openai', 'openai chatgpt', 'chatgpt', 'chatgpt subscription'], <String>[]),
  _Shop(Brand._('oyo', 'OYO', '${_icons}oyorooms.com'), <String>['oyo', 'oyo rooms', 'oravel stays'], <String>[]),
  _Shop(Brand._('pharmeasy', 'PharmEasy', '${_icons}pharmeasy.in'), <String>['pharmeasy'], <String>[]),
  _Shop(Brand._('pizzahut', 'Pizza Hut', '${_icons}pizzahut.co.in'), <String>['pizza hut'], <String>[]),
  _Shop(Brand._('playstation', 'PlayStation', '${_icons}playstation.com'), <String>['playstation', 'playstation network', 'sony playstation'], <String>[]),
  _Shop(Brand._('primevideo', 'Prime Video', '${_icons}primevideo.com'), <String>['prime video', 'amazon prime video'], <String>[]),
  _Shop(Brand._('puma', 'Puma', '${_icons}in.puma.com'), <String>['puma', 'puma sports'], <String>[]),
  _Shop(Brand._('pvr', 'PVR', '${_icons}pvrcinemas.com'), <String>['pvr', 'pvr inox', 'pvr cinemas', 'inox'], <String>[]),
  _Shop(Brand._('rapido', 'Rapido', '${_icons}rapido.bike'), <String>['rapido', 'roppen transportation'], <String>[]),
  _Shop(Brand._('samsung', 'Samsung', '${_icons}samsung.com'), <String>['samsung', 'samsung electronics'], <String>[]),
  _Shop(Brand._('shell', 'Shell', '${_icons}shell.in'), <String>['shell', 'shell petrol pump'], <String>[]),
  _Shop(Brand._('sonyliv', 'SonyLIV', '${_icons}sonyliv.com'), <String>['sonyliv', 'sony liv'], <String>[]),
  _Shop(Brand._('starbucks', 'Starbucks', '${_icons}starbucks.in'), <String>['starbucks', 'starbucks coffee', 'tata starbucks'], <String>[]),
  _Shop(Brand._('steam', 'Steam', '${_icons}steampowered.com'), <String>['steam', 'steam games', 'steampowered', 'valve'], <String>[]),
  _Shop(Brand._('tatacliq', 'Tata CLiQ', '${_icons}tatacliq.com'), <String>['tata cliq', 'tatacliq'], <String>[]),
  _Shop(Brand._('thirdwave', 'Third Wave Coffee', '${_icons}thirdwavecoffeeroasters.com'), <String>['third wave', 'third wave coffee', 'third wave coffee roasters'], <String>[]),
  _Shop(Brand._('uniqlo', 'Uniqlo', '${_icons}uniqlo.com'), <String>['uniqlo'], <String>[]),
  _Shop(Brand._('urbancompany', 'Urban Company', '${_icons}urbancompany.com'), <String>['urban company', 'urbancompany', 'urbanclap'], <String>[]),
  _Shop(Brand._('vi', 'Vi', '${_icons}myvi.in'), <String>['vodafone idea', 'vi prepaid', 'vi postpaid'], <String>[]),
  _Shop(Brand._('youtube', 'YouTube', '${_icons}youtube.com'), <String>['youtube', 'youtube premium', 'google youtube'], <String>[]),
  _Shop(Brand._('zara', 'Zara', '${_icons}zara.com'), <String>['zara'], <String>[]),
];

List<Brand> get allBrands =>
    <Brand>[..._banks.keys, ..._wallets.keys, ..._networks.values, for (final _Shop s in _shops) s.brand];

/// Banks offered by logo when adding an account.
final List<Brand> pickerBanks = _banks.keys.toList(growable: false);
final List<Brand> pickerWallets = _wallets.keys.toList(growable: false);

/// Shops to choose an image from, by name.
final List<Brand> pickerShops = <Brand>[for (final _Shop s in _shops) s.brand]
  ..sort((Brand a, Brand b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

final Map<String, Brand> _byId = <String, Brand>{for (final Brand b in allBrands) b.id: b};
Brand? brandById(String id) => _byId[id];

Brand networkBrand(CardNetwork n) => _networks[n]!;

/// The bank or wallet an account's institution names.
Brand? bankBrand(String institution) {
  final String s = '${institution.trim().toLowerCase()} ';
  for (final MapEntry<Brand, List<String>> e in <MapEntry<Brand, List<String>>>[..._banks.entries, ..._wallets.entries]) {
    if (e.value.any((String w) => s.startsWith('$w '))) return e.key;
  }
  return null;
}

/// The shop behind a payment. Its UPI id is only asked when there is no
/// name: a name says who it is, brand or not.
Brand? merchantBrand(String merchantRaw, String? vpa) {
  final bool isId = merchantRaw.contains('@');
  if (!isId && displayMerchant(merchantRaw).isNotEmpty) {
    final String name = normalizeMerchant(merchantRaw);
    // Whole names before beginnings: "Amazon Prime Video" is Prime Video.
    for (final _Shop s in _shops) {
      if (s.names.contains(name)) return s.brand;
    }
    for (final _Shop s in _shops) {
      for (final String n in s.names) {
        if (name.startsWith('$n ') &&
            name.substring(n.length + 1).split(' ').every((String w) => w == n || _shopWords.contains(w))) {
          return s.brand;
        }
      }
    }
    return null;
  }
  final String? handle = vpaHandle(isId ? merchantRaw : vpa);
  if (handle == null) return null;
  for (final _Shop s in _shops) {
    for (final String h in s.handles) {
      if (handle.startsWith(h) && _handleWords.hasMatch(handle.substring(h.length))) return s.brand;
    }
  }
  return null;
}
