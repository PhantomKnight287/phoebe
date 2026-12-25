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

/// App icons, found with Apple's search (itunes.apple.com/search, about 20 a
/// minute). Sharper than websites' icons, but look before adding one: the first
/// result can be another app, and some dress up for a festival.
const String _apps = 'https://is1-ssl.mzstatic.com/image/thumb/';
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
  const _Shop(this.brand, this.names, this.handles, {this.anywhere = false});
  final Brand brand;

  /// Nobody else is called this, so it counts wherever it stands in a name
  /// ("Reliance Jio Infocomm").
  final bool anywhere;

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
    r'|com|in|prepaid|postpaid|recharge|infocomm|fiber|broadband|rail|cabs|grocery|retail|marketplace|internet|seller|services|autopay)*$');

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
  _Shop(Brand._('jiomart', 'JioMart', '${_icons}jiomart.com'), <String>['jiomart'], <String>['jiomart']),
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
  _Shop(
    Brand._('acko', 'ACKO', '${_apps}Purple221/v4/d7/ae/1e/d7ae1e0f-07ea-2e3d-84ac-ee6a02614ec1/AppIcon-0-0-1x_U007emarketing-0-11-0-85-220.png/256x256bb.png'),
    <String>['acko'],
    <String>['acko'], anywhere: true,
  ),
  _Shop(
    Brand._('adidas', 'Adidas', '${_apps}Purple211/v4/0b/4c/2c/0b4c2ce6-6838-9a90-80be-fdce0909beb5/AppIcon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['adidas'],
    <String>['adidas'], anywhere: true,
  ),
  _Shop(
    Brand._('adobe', 'Adobe', '${_apps}Purple211/v4/9d/8d/6b/9d8d6ba6-f370-de26-ea09-5faa796f8523/ReleaseAppIcon-0-0-1x_U007emarketing-0-8-0-sRGB-85-220.png/256x256bb.png'),
    <String>['adobe'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('airtel', 'Airtel', '$_pg/wallet/128/airtel.png'),
    <String>['airtel'],
    <String>['airtel'], anywhere: true,
  ),
  _Shop(
    Brand._('ajio', 'AJIO', '${_apps}Purple221/v4/72/87/cb/7287cbb0-a56c-ae5e-68a2-3a7ce49eb6fe/AppIcon-0-0-1x_U007emarketing-0-10-0-sRGB-85-220.png/256x256bb.png'),
    <String>['ajio'],
    <String>['ajio'], anywhere: true,
  ),
  _Shop(
    Brand._('akasa', 'Akasa Air', '${_apps}Purple221/v4/8e/79/df/8e79dfd3-bf97-801d-3022-b54cfb782d63/AppIcon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['akasa air', 'snv aviation'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('apollo', 'Apollo Pharmacy', '${_apps}Purple211/v4/89/b2/53/89b2531c-441c-5bba-1ae1-0c127569945e/AppIcon-0-0-1x_U007emarketing-0-6-0-85-220.png/256x256bb.png'),
    <String>['apollo pharmacy', 'apollo 247', 'apollo pharmacies', 'apollo healthco'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('audible', 'Audible', '${_apps}Purple221/v4/bd/a9/97/bda997d5-5805-21dd-7023-946bdcbfc7bf/AppIcon-0-0-1x_U007emarketing-0-0-0-8-0-0-0-85-220.png/256x256bb.png'),
    <String>['audible'],
    <String>[],
  ),
  _Shop(
    Brand._('barbeque', 'Barbeque Nation', '${_apps}Purple221/v4/6d/19/b3/6d19b36e-347d-2678-3139-476037810b1c/AppIcon-0-0-1x_U007epad-0-1-85-220.png/256x256bb.png'),
    <String>['barbeque nation'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('bewakoof', 'Bewakoof', '${_apps}Purple211/v4/30/8c/58/308c5846-676d-f2d9-a725-5e73bb1f0fae/AppIcon-0-0-1x_U007emarketing-0-11-0-85-220.png/256x256bb.png'),
    <String>['bewakoof'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('bluetokai', 'Blue Tokai', '${_apps}Purple211/v4/a2/2c/09/a22c0974-5b51-b1e1-a647-993c52ae44d6/AppIcon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['blue tokai'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('bpcl', 'Bharat Petroleum', '${_apps}Purple211/v4/13/25/3b/13253bf8-2285-5ab6-68f1-2884b2ad4aa9/AppIcon-0-1x_U007ephone-0-1-0-sRGB-85-220-0.png/256x256bb.png'),
    <String>['bpcl', 'bharat petroleum'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('bses', 'BSES', '${_apps}Purple221/v4/05/94/78/05947888-f8f5-8e5a-3e99-809b4c6bb20c/AppIcon-0-0-1x_U007emarketing-0-11-0-85-220.png/256x256bb.png'),
    <String>['bses'],
    <String>['bses'], anywhere: true,
  ),
  _Shop(
    Brand._('canva', 'Canva', '${_apps}Purple211/v4/a2/0e/67/a20e67d1-f489-26da-9adf-dc6aafae93df/AppIcon-0-0-1x_U007epad-0-11-0-85-220.png/256x256bb.png'),
    <String>['canva'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('chaayos', 'Chaayos', '${_apps}Purple211/v4/f8/1f/0f/f81f0f18-8274-cd70-4097-5eee49a8fb79/AppIcon-0-0-1x_U007ephone-0-1-85-220.png/256x256bb.png'),
    <String>['chaayos', 'sunshine teahouse'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('coursera', 'Coursera', '${_apps}Purple211/v4/4c/31/ed/4c31ed4a-633b-dacf-1fa2-555c4aede831/AppIcon-0-0-1x_U007epad-0-1-0-0-85-220.png/256x256bb.png'),
    <String>['coursera'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('cultfit', 'Cult.fit', '${_apps}Purple211/v4/b0/98/ac/b098acc6-a6f0-3da2-8ebc-bf2e67861faf/AppIcon-0-0-1x_U007emarketing-0-11-0-85-220.png/256x256bb.png'),
    <String>['cult fit', 'cultfit', 'curefit', 'cure fit'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('delhivery', 'Delhivery', '${_apps}Purple211/v4/7f/2c/01/7f2c0155-caed-6280-3c72-f4a2c3f42d04/AppIcon-0-0-1x_U007emarketing-0-7-0-85-220.png/256x256bb.png'),
    <String>['delhivery'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('digit', 'Digit Insurance', '${_apps}Purple211/v4/65/57/81/65578146-b91c-8033-3558-c2a7a497f717/AppIcon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['go digit', 'digit insurance', 'digit general insurance'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('dropbox', 'Dropbox', '${_apps}Purple221/v4/e1/9d/6d/e19d6d33-1136-9099-83b5-671a270a9bf2/AppIcon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['dropbox'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('duolingo', 'Duolingo', '${_apps}Purple211/v4/12/75/94/127594ad-5261-7242-aa9f-1b8bddcec173/AppIcon-0-0-1x_U007epad-0-1-85-220.png/256x256bb.png'),
    <String>['duolingo'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('eatsure', 'EatSure', '${_apps}Purple211/v4/d2/40/f0/d240f024-668b-a3ba-963e-12a57bd675ac/AppIcon-0-0-1x_U007emarketing-0-11-0-85-220.png/256x256bb.png'),
    <String>['eatsure'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('firstcry', 'FirstCry', '${_apps}Purple211/v4/11/f9/06/11f90692-2315-6065-36df-0e796ea2a7b1/AppIcon-0-0-1x_U007emarketing-0-8-0-sRGB-85-220.png/256x256bb.png'),
    <String>['firstcry'],
    <String>['firstcry'], anywhere: true,
  ),
  _Shop(
    Brand._('freshtohome', 'FreshToHome', '${_apps}Purple221/v4/84/ab/22/84ab22e6-6173-e624-29fc-8bd59dad796d/AppIcon-0-0-1x_U007ephone-0-1-85-220.png/256x256bb.png'),
    <String>['freshtohome', 'fresh to home'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('github', 'GitHub', '${_apps}Purple221/v4/d3/8f/75/d38f75d4-f768-5449-ac01-1578f6ee7c54/AppIcon-0-0-1x_U007epad-0-1-85-220.png/256x256bb.png'),
    <String>['github'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('groww', 'Groww', '${_apps}Purple211/v4/b4/4c/9b/b44c9b9c-95f4-174b-22ec-4e0fbdbaecf6/AppIcon-0-0-1x_U007emarketing-0-11-0-85-220.png/256x256bb.png'),
    <String>['groww'],
    <String>['groww'], anywhere: true,
  ),
  _Shop(
    Brand._('healthians', 'Healthians', '${_apps}Purple211/v4/9f/f8/29/9ff82950-5800-7f9d-b28d-09d907343579/AppIcon-0-0-1x_U007emarketing-0-9-0-sRGB-85-220.png/256x256bb.png'),
    <String>['healthians'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('hm', 'H&M', '${_apps}Purple221/v4/7c/0e/1c/7c0e1c04-b548-5d1b-adb2-255ab7416416/AppIcon-0-0-1x_U007emarketing-0-8-0-0-85-220.png/256x256bb.png'),
    <String>['h m', 'h m hennes mauritz', 'hennes mauritz'],
    <String>[],
  ),
  _Shop(
    Brand._('hpcl', 'HP Petrol', '${_apps}Purple221/v4/b9/63/1d/b9631d71-6585-330d-66bf-860f4b4bce9f/AppIcon-0-0-1x_U007emarketing-0-11-0-sRGB-85-220.png/256x256bb.png'),
    <String>['hpcl', 'hp pay', 'hindustan petroleum'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('igl', 'IGL', '${_apps}Purple221/v4/7c/38/6b/7c386b8f-d696-ee73-63e2-9c2ba25318bf/AppIcon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['igl', 'indraprastha gas'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('ikea', 'IKEA', '${_apps}Purple221/v4/72/dc/a9/72dca9aa-c1ce-b577-da32-d13059cd8b44/AppIcon-0-0-1x_U007epad-0-1-85-220.png/256x256bb.png'),
    <String>['ikea'],
    <String>['ikea'], anywhere: true,
  ),
  _Shop(
    Brand._('indianoil', 'IndianOil', '${_apps}Purple211/v4/83/28/de/8328de5f-c004-ede2-38bc-659cc5b06b1f/AppIcon-0-0-1x_U007emarketing-0-11-0-85-220.png/256x256bb.png'),
    <String>['indianoil', 'indian oil', 'iocl'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('indmoney', 'INDmoney', '${_apps}Purple221/v4/6f/d8/ee/6fd8ee8c-8ad9-ca5c-5558-1a2efaa3453e/AppIcon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['indmoney'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('irctc', 'IRCTC', '${_apps}Purple221/v4/3c/01/a1/3c01a1a2-a998-a9f8-d8db-18886202795e/AppIcon-0-0-1x_U007emarketing-0-7-0-85-220.png/256x256bb.png'),
    <String>['irctc'],
    <String>['irctc'], anywhere: true,
  ),
  _Shop(
    Brand._('ixigo', 'ixigo', '${_apps}Purple221/v4/95/b6/e2/95b6e2f8-479f-6901-0bc6-5e0b777b61be/AppIcon-0-0-1x_U007emarketing-0-8-0-sRGB-85-220.png/256x256bb.png'),
    <String>['ixigo'],
    <String>['ixigo'], anywhere: true,
  ),
  _Shop(
    Brand._('jio', 'Jio', '$_pg/wallet/128/jio.png'),
    <String>['jio'],
    <String>['jio'], anywhere: true,
  ),
  _Shop(
    Brand._('jiosaavn', 'JioSaavn', '${_apps}Purple211/v4/ed/29/a3/ed29a35d-300f-198c-0a0a-deb91bf69139/appiconfree-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['jiosaavn', 'saavn'],
    <String>['jiosaavn'], anywhere: true,
  ),
  _Shop(
    Brand._('kfc', 'KFC', '${_apps}Purple221/v4/7d/d5/1a/7dd51aa0-d845-50e5-773c-592af9c1e110/AppIcon-0-0-1x_U007epad-0-1-0-85-220.png/256x256bb.png'),
    <String>['kfc'],
    <String>['kfc'], anywhere: true,
  ),
  _Shop(
    Brand._('kindle', 'Kindle', '${_apps}Purple211/v4/46/1f/48/461f4817-447d-d990-c522-85eae6fc69f7/AppIcon-0-0-1x_U007emarketing-0-7-0-sRGB-0-0-85-220.png/256x256bb.png'),
    <String>['kindle', 'amazon kindle'],
    <String>[],
  ),
  _Shop(
    Brand._('lalpathlabs', 'Dr Lal PathLabs', '${_apps}Purple211/v4/8f/23/41/8f234137-3fda-4b35-a46a-08ef13174e75/AppIcon-0-0-1x_U007ephone-0-11-0-85-220.png/256x256bb.png'),
    <String>['dr lal', 'lal pathlabs', 'lal path labs'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('lic', 'LIC', '${_apps}Purple211/v4/fe/5d/a1/fe5da137-236b-7f87-96f9-6a4d2845e125/AppIcon-0-0-1x_U007emarketing-0-11-0-0-85-220.png/256x256bb.png'),
    <String>['lic', 'lic of india', 'life insurance corporation'],
    <String>[],
  ),
  _Shop(
    Brand._('licious', 'Licious', '${_apps}Purple221/v4/13/10/2e/13102e51-5940-2e06-a88e-47e1d6288be7/AppIcon-DGOM-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['licious', 'delightful gourmet'],
    <String>['licious'], anywhere: true,
  ),
  _Shop(
    Brand._('magicpin', 'magicpin', '${_apps}Purple211/v4/03/fb/34/03fb349d-aede-520c-4eb7-b3297f3958fd/AppIcon-0-0-1x_U007ephone-0-1-0-85-220.png/256x256bb.png'),
    <String>['magicpin'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('meesho', 'Meesho', '${_apps}Purple211/v4/cc/48/78/cc4878dd-6c11-8cd5-6ff2-e590a4f4011e/AppIcon-0-0-1x_U007ephone-0-1-0-85-220.png/256x256bb.png'),
    <String>['meesho'],
    <String>['meesho'], anywhere: true,
  ),
  _Shop(
    Brand._('miniso', 'Miniso', '${_apps}Purple221/v4/fb/33/a7/fb33a73e-e9f7-2183-81c4-4ead14ccfe1c/new_app_icon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['miniso'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('nammayatri', 'Namma Yatri', '${_apps}Purple211/v4/33/c0/bd/33c0bde1-4d93-bafc-bc01-f530ed603a81/AppIcon-0-0-1x_U007emarketing-0-11-0-85-220.png/256x256bb.png'),
    <String>['namma yatri'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('naturesbasket', "Nature's Basket", '${_apps}Purple221/v4/a9/fb/69/a9fb6925-f532-6be2-e410-1c66833491d5/AppIcon-0-0-1x_U007ephone-0-1-85-220.png/256x256bb.png'),
    <String>['natures basket'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('netmeds', 'Netmeds', '${_apps}Purple221/v4/ee/a4/54/eea4545c-db5e-85e5-88b1-80cee34cb65e/AppIcon-0-0-1x_U007ephone-0-11-0-85-220.png/256x256bb.png'),
    <String>['netmeds'],
    <String>['netmeds'], anywhere: true,
  ),
  _Shop(
    Brand._('nobroker', 'NoBroker', '${_apps}Purple221/v4/d8/e6/5b/d8e65b58-700d-dabe-b001-e79c638f0ff9/AppIcon-0-0-1x_U007ephone-0-11-0-sRGB-85-220.png/256x256bb.png'),
    <String>['nobroker'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('notion', 'Notion', '${_apps}Purple221/v4/07/76/b9/0776b948-de2f-a297-6382-c6f48362e57d/AppIconProd-0-0-1x_U007epad-0-0-0-1-0-0-85-220.png/256x256bb.png'),
    <String>['notion', 'notion labs'],
    <String>[],
  ),
  _Shop(
    Brand._('ola', 'Ola', '${_apps}Purple211/v4/53/48/c1/5348c1d5-01dc-c21a-01ed-a96d735bba85/AppIcon-0-0-1x_U007emarketing-0-5-0-sRGB-0-85-220.png/256x256bb.png'),
    <String>['ola', 'ola cabs', 'olacabs', 'ola money', 'ani technologies'],
    <String>[],
  ),
  _Shop(
    Brand._('pepperfry', 'Pepperfry', '${_apps}Purple211/v4/a2/b9/bf/a2b9bff8-3156-b5a3-1536-4302bcee22c5/AppIcon-0-0-1x_U007ephone-0-1-0-85-220.png/256x256bb.png'),
    <String>['pepperfry'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('policybazaar', 'Policybazaar', '${_apps}Purple221/v4/48/d2/70/48d2705e-d44c-a479-8eb9-ab42b7e2336b/AppIcon-0-0-1x_U007ephone-0-1-0-85-220.png/256x256bb.png'),
    <String>['policybazaar'],
    <String>['policybazaar'], anywhere: true,
  ),
  _Shop(
    Brand._('porter', 'Porter', '${_apps}Purple221/v4/7d/cd/62/7dcd625d-c533-7d0a-a781-a3e7d4540034/AppIcon-0-0-1x_U007emarketing-0-7-0-sRGB-85-220.png/256x256bb.png'),
    <String>['porter'],
    <String>[],
  ),
  _Shop(
    Brand._('practo', 'Practo', '${_apps}Purple211/v4/4c/b9/bb/4cb9bb33-8b40-4b3a-10b9-98656be3760e/AppIcon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['practo'],
    <String>['practo'], anywhere: true,
  ),
  _Shop(
    Brand._('redbus', 'redBus', '${_apps}Purple221/v4/78/ca/79/78ca7910-324b-13cc-ffa3-aa9cced134ac/AppIconiOS26-0-0-1x_U007ephone-0-1-0-85-220.png/256x256bb.png'),
    <String>['redbus'],
    <String>['redbus'], anywhere: true,
  ),
  _Shop(
    Brand._('reliancedigital', 'Reliance Digital', '${_apps}Purple221/v4/ee/2e/45/ee2e45c9-1258-6e90-8616-7e311acce694/AppIcon-0-0-1x_U007emarketing-0-11-0-85-220.png/256x256bb.png'),
    <String>['reliance digital'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('souledstore', 'The Souled Store', '${_apps}Purple221/v4/15/31/8e/15318ef4-9799-ff83-f5b0-f99fde030691/AppIcon-0-0-1x_U007emarketing-0-11-0-85-220.png/256x256bb.png'),
    <String>['souled store'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('spotify', 'Spotify', '${_apps}Purple221/v4/b6/7e/e9/b67ee97c-2d08-5e8d-b010-730e05436421/AppIcon-0-0-1x_U007epad-0-1-0-0-85-220.png/256x256bb.png'),
    <String>['spotify'],
    <String>['spotify'], anywhere: true,
  ),
  _Shop(
    Brand._('starhealth', 'Star Health', '${_apps}Purple221/v4/45/c2/1d/45c21da9-b1c4-191b-0e0f-a8d7994e33c2/AppIcon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['star health'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('subway', 'Subway', '${_apps}Purple114/v4/e1/cc/86/e1cc86fb-3eba-5661-4689-2739c418b676/AppIcon-0-0-1x_U007emarketing-0-0-0-10-0-0-sRGB-0-0-0-GLES2_U002c0-512MB-85-220-0-0.png/256x256bb.png'),
    <String>['subway', 'subway india', 'subway restaurant'],
    <String>[],
  ),
  _Shop(
    Brand._('tatamg', 'Tata 1mg', '${_apps}Purple221/v4/7a/56/76/7a567631-afec-3c45-e2de-ff57e9664fb7/AppIcon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['tata 1mg', '1mg'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('tataneu', 'Tata Neu', '${_apps}Purple221/v4/71/a6/27/71a62796-11ec-dea8-afb3-ab910d96955a/AppIcon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['tata neu'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('tataplay', 'Tata Play', '${_apps}Purple221/v4/c6/64/95/c664959e-6521-889f-95d6-bc46f7dbb199/AppIcon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['tata play', 'tata sky'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('tatapower', 'Tata Power', '${_apps}Purple211/v4/2e/b1/36/2eb136f4-8c54-e639-a5b7-03fb78fe2c0b/AppIcon-0-0-1x_U007emarketing-0-8-0-sRGB-85-220.png/256x256bb.png'),
    <String>['tata power'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('theobroma', 'Theobroma', '${_apps}Purple221/v4/f5/66/ec/f566ec80-3a8b-f7a5-6d36-f7b8ed53239a/AppIcon-0-0-1x_U007emarketing-0-6-0-85-220.png/256x256bb.png'),
    <String>['theobroma'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('udemy', 'Udemy', '${_apps}Purple211/v4/61/21/d1/6121d146-472d-4034-f4d9-c1dbf65bb45b/MainApp-0-0-1x_U007emarketing-0-0-0-8-0-0-85-220.png/256x256bb.png'),
    <String>['udemy'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('upstox', 'Upstox', '${_apps}Purple211/v4/fb/d9/d1/fbd9d169-82d5-8fa7-578f-ccc07b37e464/AppIcon-0-0-1x_U007emarketing-0-11-0-0-85-220.png/256x256bb.png'),
    <String>['upstox'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('urbanladder', 'Urban Ladder', '${_apps}Purple221/v4/94/3c/d1/943cd134-482a-7883-816a-972f3f864d30/AppIcon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['urban ladder'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('wakefit', 'Wakefit', '${_apps}Purple221/v4/d0/c4/0c/d0c40c05-adca-1751-5f5e-144cb69db408/AppIcon-0-0-1x_U007ephone-0-1-0-85-220.png/256x256bb.png'),
    <String>['wakefit'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('westside', 'Westside', '${_apps}Purple211/v4/ba/28/80/ba2880df-10a4-5861-ec20-92436cd9b5a3/AppIcon-0-0-1x_U007emarketing-0-8-0-85-220.png/256x256bb.png'),
    <String>['westside'],
    <String>[],
  ),
  _Shop(
    Brand._('wowmomo', 'Wow! Momo', '${_apps}Purple211/v4/50/46/8c/50468c53-39f3-3e70-e743-864604ac0726/AppIcon-0-0-1x_U007epad-0-3-85-220.png/256x256bb.png'),
    <String>['wow momo'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('yatra', 'Yatra', '${_apps}Purple211/v4/98/5e/0c/985e0c09-9edc-e8d3-5b55-290fd43bc734/AppIcon-0-0-1x_U007emarketing-0-11-0-85-220.png/256x256bb.png'),
    <String>['yatra', 'yatra online'],
    <String>[],
  ),
  _Shop(
    Brand._('zeefive', 'ZEE5', '${_apps}Purple211/v4/5b/ac/8e/5bac8eb7-7003-ce10-6a88-be3edca1bd9d/AppIcon-0-0-1x_U007emarketing-0-11-0-0-85-220.png/256x256bb.png'),
    <String>['zee5'],
    <String>[], anywhere: true,
  ),
  _Shop(
    Brand._('zerodha', 'Zerodha', '${_apps}Purple211/v4/b1/cf/6b/b1cf6be6-7b54-c7a6-733f-b3c38b6df5df/KiteAppIcon-0-0-1x_U007emarketing-0-11-0-85-220.png/256x256bb.png'),
    <String>['zerodha'],
    <String>['zerodha'], anywhere: true,
  ),
  _Shop(
    Brand._('zudio', 'Zudio', '${_apps}Purple221/v4/a1/96/91/a1969179-ca50-923a-6d09-097950ea85ea/AppIcon-0-0-1x_U007epad-0-1-P3-85-220.png/256x256bb.png'),
    <String>['zudio'],
    <String>['zudio'], anywhere: true,
  ),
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

/// The name to store for a bank or wallet the user typed: "hdfc" is the
/// "HDFC Bank" its messages are matched by. Only a plain short form is
/// changed; "SBI Card" says more, so it stays.
String institutionName(String typed) {
  final String t = typed.trim().replaceAll(RegExp(r'\s+'), ' ');
  final Brand? b = bankBrand(t);
  if (b == null) return t;
  final String low = t.toLowerCase();
  final bool plain = low == b.id || low == '${b.id} bank' || low == b.name.toLowerCase();
  return plain ? b.name : t;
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
        if (s.anywhere && ' $name '.contains(' $n ')) return s.brand;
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
