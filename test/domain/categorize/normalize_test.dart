import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/categorize/normalize.dart';

void main() {
  group('normalizeMerchant', () {
    const Map<String, String> cases = <String, String>{
      'ZOMATO LIMITED': 'zomato',
      'Zomato Pvt Ltd': 'zomato',
      'ACME PRIVATE LIMITED': 'acme',
      'Acme LLP': 'acme',
      'Amazon India': 'amazon',
      'AIR INDIA': 'air india',
      'UPI/ZOMATO/123456789012': 'zomato',
      'POS BIG BAZAAR': 'big bazaar',
      'ECOM MYNTRA': 'myntra',
      'WWW AIRTEL IN': 'airtel in',
      'PROTON AG* PROTON AG': 'proton ag',
      'RSP*SCAPIA': 'scapia',
      'PAYU*SWIGGY': 'swiggy',
      'STEAMGAMES.COM 7310951173': 'steamgames com',
      'Third Wave  Coffee, Pune': 'third wave coffee',
      'PUNE MAHANAGAR PARIVAHAN': 'pune mahanagar parivahan',
      'New Delhi': 'new delhi',
      '': '',
    };
    cases.forEach((String raw, String want) {
      test('"$raw" -> "$want"', () => expect(normalizeMerchant(raw), want));
    });
  });

  group('merchantKey', () {
    test('a VPA keeps its whole handle, digits included', () {
      expect(merchantKey('9876501234@ybl', null), '9876501234@ybl');
      expect(merchantKey('Shop.One@OKSBI', null), 'shop.one@oksbi');
    });
    test("the bank's mask star is not part of who it is", () => expect(merchantKey('*2917@YBL', null), '2917@ybl'));
    test('UPI Lite is worth remembering a category for', () => expect(merchantKey('UPI Lite top-up', null), 'upi lite top up'));
    test('a name wins over the VPA', () => expect(merchantKey('Ravi Kumar', 'ravi@ybl'), 'ravi kumar'));
    test('no name falls back to the VPA', () => expect(merchantKey('', 'ravi@ybl'), 'ravi@ybl'));
    test('labels that name no merchant give no key, so no rule is learned from them', () {
      for (final String s in <String>['IMPS', 'REV-UPI', 'PAYZAPP', 'Money Transfer via HDFC Bank Online Banking', 'ATM +SECTOR 9- DELHI', '123456789']) {
        expect(merchantKey(s, null), '', reason: s);
      }
    });
  });

  test('vpaHandle', () {
    expect(vpaHandle('Zomato-Order@paytm'), 'zomato-order');
    expect(vpaHandle('no at sign'), isNull);
    expect(vpaHandle(null), isNull);
  });

  group('displayMerchant', () {
    const Map<String, String> cases = <String, String>{
      '*zp6e@pty': 'zp6e@pty',
      'PYU*MYNTRA': 'Myntra',
      'RSP*SCAPIA': 'Scapia',
      'ANTHROPIC* CLAUDE SUB': 'Anthropic Claude Sub',
      'PROTON AG* PROTON AG': 'Proton AG',
      'APPLE MEDIA SERVICES': 'Apple Media Services',
      'DHARMENDRA   RAUT': 'Dharmendra Raut',
      'KFC': 'KFC',
      'AXIS BANK LTD': 'Axis Bank Ltd',
      'ATM +SECTOR 9- DELHI': 'ATM +Sector 9- Delhi',
      'Blinkit': 'Blinkit',
      'McDonalds India': 'McDonalds India',
      'user7068@ptybl': 'user7068@ptybl',
      'NA': '',
      '  ': '',
    };
    cases.forEach((String raw, String want) {
      test('"$raw" -> "$want"', () => expect(displayMerchant(raw), want));
    });
  });

  test('"NA" is no merchant: payments to it have nothing in common', () => expect(merchantKey('NA', null), ''));
}
