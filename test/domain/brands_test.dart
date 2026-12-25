import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/brands.dart';

void main() {
  test('banks by the name an account has', () {
    for (final String s in <String>['HDFC Bank', 'hdfc', ' HDFC BANK ']) {
      expect(bankBrand(s)?.id, 'hdfc', reason: s);
    }
    expect(bankBrand('State Bank of India')?.id, 'sbi');
    expect(bankBrand('SBI Card')?.id, 'sbi');
    expect(bankBrand('Axis Bank')?.id, 'axis');
    expect(bankBrand('Paytm')?.id, 'paytm');
    for (final String s in <String>['', 'Bank of Baroda', 'Yesterday Bank', 'My Axis']) {
      expect(bankBrand(s), isNull, reason: s);
    }
  });

  test('shops by name or UPI id', () {
    const Map<String, String> names = <String, String>{
      'Blinkit': 'blinkit', 'GROFERS INDIA PVT LTD': 'blinkit', 'blinkit@hdfcbank': 'blinkit',
      'Swiggy Instamart': 'swiggy', 'PYU*MYNTRA': 'myntra', 'Uber India Systems Pvt Ltd': 'uber',
      'AMAZON PAY INDIA': 'amazon', 'Zepto Marketplace': 'zepto', 'Amazon Seller Services': 'amazon', 'UBER TRIP HELP.UBER.COM': 'uber', 'Netflix.com': 'netflix', 'BIG BASKET': 'bigbasket',
    };
    names.forEach((String n, String id) => expect(merchantBrand(n, null)?.id, id, reason: n));
    const Map<String, String> ids = <String, String>{
      'payzomato@hdfcbank': 'zomato', 'zomato-order@paytm': 'zomato', 'swiggyupi@axb': 'swiggy', 'uberindiasystems@icici': 'uber',
      'zeptonow.esbz@icici': 'zepto', 'netflixupi.payu@hdfcbank': 'netflix', 'amazonpaygrocery@apl': 'amazon',
    };
    ids.forEach((String v, String id) => expect(merchantBrand('', v)?.id, id, reason: v));
    expect(merchantBrand('NA', 'swiggy@axb')?.id, 'swiggy');
  });

  test('ordinary names that contain a brand word are left alone', () {
    for (final String s in <String>['Uberoi Stores', 'Mr Axis Kumar', '', 'NA', 'Rupay Kumar', 'uberoi@okaxis', 'Hdfc Bank']) {
      expect(merchantBrand(s, null), isNull, reason: s);
    }
    for (final String s in <String>['Amazon Traders', 'Uber Tailors', 'Zepto Medical Store', 'Swiggy Kumar', 'New Blinkit Shop']) {
      expect(merchantBrand(s, null), isNull, reason: s);
    }
    for (final String s in <String>['swiggykumar@okaxis', 'amazonravi@ybl', 'zeptosunil@okicici']) {
      expect(merchantBrand('', s), isNull, reason: s);
    }
    expect(merchantBrand('Ravi Kumar', 'ravi@axisbank'), isNull);
    expect(merchantBrand('Ravi Kumar', 'swiggy@axisbank'), isNull, reason: 'the name says who it is');
  });

  test('every logo is a fixed https address on one of three hosts', () {
    expect(allBrands, hasLength(allBrands.map((Brand b) => b.id).toSet().length), reason: 'ids are file names');
    for (final Brand b in allBrands) {
      expect(b.logo.scheme, 'https');
      expect(<String>['cashfreelogo.cashfree.com', 'www.google.com', 'is1-ssl.mzstatic.com'], contains(b.logo.host));
      expect(b.id, matches(RegExp(r'^[a-z]+$')));
    }
    for (final CardNetwork n in CardNetwork.values) {
      expect(networkBrand(n).id, n.name);
    }
    expect(pickerBanks.map((Brand b) => b.name), contains('HDFC Bank'));
  });

  test('more shops to recognise or choose', () {
    expect(merchantBrand('HAMLEYS', null)?.id, 'hamleys');
    expect(merchantBrand("Haldiram's", null)?.id, 'haldirams');
    expect(merchantBrand('PVR INOX Ltd', null)?.id, 'pvr');
    expect(merchantBrand('Zara Khan', null), isNull);
    expect(merchantBrand('Apple Dental Clinic', null), isNull);
    expect(pickerShops.length, greaterThan(50));
    expect(brandById('hamleys')?.name, 'Hamleys');
    expect(brandById('nobody'), isNull);
  });

  test('a distinctive name is known inside a longer one', () {
    const Map<String, String> names = <String, String>{
      'KFC': 'kfc', 'KFC SAPPHIRE FOODS': 'kfc', 'PAYTM*KFC 1123 GURGAON': 'kfc', 'JIO': 'jio', 'Reliance Jio Infocomm Ltd': 'jio',
      'JIO PREPAID RECHARGE': 'jio', 'Bharti Airtel Limited': 'airtel', 'IKEA India Pvt Ltd': 'ikea', 'SPOTIFY SI': 'spotify',
      'JioMart': 'jiomart', 'JioSaavn': 'jiosaavn', 'IRCTC E TICKETING': 'irctc',
    };
    names.forEach((String n, String id) => expect(merchantBrand(n, null)?.id, id, reason: n));
    const Map<String, String> ids = <String, String>{
      'jio@citibank': 'jio', 'jio.recharge@ybl': 'jio', 'airtelprepaid@icici': 'airtel', 'jiomart@hdfcbank': 'jiomart',
    };
    ids.forEach((String v, String id) => expect(merchantBrand('', v)?.id, id, reason: v));
    // Everyday words stay strict.
    for (final String s in <String>['Notion Interiors', 'Digit Computers', 'Porter Kumar', 'Subway Tiles', 'Jioti Devi', 'jioti@okaxis']) {
      expect(merchantBrand(s, null), isNull, reason: s);
    }
  });

  test('a bank typed loosely gets the name its messages use; anything more is kept', () {
    for (final String t in <String>['hdfc', 'HDFC BANK', ' Hdfc  bank ']) {
      expect(institutionName(t), 'HDFC Bank', reason: t);
    }
    expect(institutionName('paytm'), 'Paytm');
    expect(institutionName('SBI Card'), 'SBI Card');
    expect(institutionName('State Bank of India'), 'State Bank of India');
    expect(institutionName(' Bank  of Baroda '), 'Bank of Baroda');
    expect(institutionName(''), '');
  });
}
