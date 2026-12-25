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
];

List<Brand> get allBrands =>
    <Brand>[..._banks.keys, ..._wallets.keys, ..._networks.values, for (final _Shop s in _shops) s.brand];

/// Banks offered by logo when adding an account.
final List<Brand> pickerBanks = _banks.keys.toList(growable: false);
final List<Brand> pickerWallets = _wallets.keys.toList(growable: false);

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
    for (final _Shop s in _shops) {
      for (final String n in s.names) {
        if (name == n) return s.brand;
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
