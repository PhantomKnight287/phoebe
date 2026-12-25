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
      'AMAZON PAY INDIA': 'amazon', 'Zepto Marketplace': 'zepto', 'BIG BASKET': 'bigbasket',
    };
    names.forEach((String n, String id) => expect(merchantBrand(n, null)?.id, id, reason: n));
    expect(merchantBrand('', 'payzomato@hdfcbank')?.id, 'zomato');
  });

  test('ordinary names that contain a brand word are left alone', () {
    for (final String s in <String>['Uberoi Stores', 'Mr Axis Kumar', '', 'NA', 'Rupay Kumar', 'uberoi@okaxis', 'Hdfc Bank']) {
      expect(merchantBrand(s, null), isNull, reason: s);
    }
    expect(merchantBrand('Ravi Kumar', 'ravi@axisbank'), isNull);
  });

  test('every logo is a fixed https address on one of two hosts', () {
    expect(allBrands, hasLength(allBrands.map((Brand b) => b.id).toSet().length), reason: 'ids are file names');
    for (final Brand b in allBrands) {
      expect(b.logo.scheme, 'https');
      expect(<String>['cashfreelogo.cashfree.com', 'www.google.com'], contains(b.logo.host));
      expect(b.id, matches(RegExp(r'^[a-z]+$')));
    }
    for (final CardNetwork n in CardNetwork.values) {
      expect(networkBrand(n).id, n.name);
    }
    expect(pickerBanks.map((Brand b) => b.name), contains('HDFC Bank'));
  });
}
