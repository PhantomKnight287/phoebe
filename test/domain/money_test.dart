import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/money.dart';

void main() {
  test('totals drop paise only from 1,000 rupees up', () {
    expect(<int>[2250, 99999, 100049, 100050, -2250].map(withoutNoise), <int>[2250, 99999, 100000, 100100, -2250]);
  });

  parseTests();
  test('uses Indian digit grouping', () {
    expect(formatRupees(12345600), '₹1,23,456');
    expect(formatRupees(3856900), '₹38,569');
    expect(formatRupees(0), '₹0');
  });

  test('shows paise only when non-zero or forced', () {
    expect(formatRupees(97050), '₹970.50');
    expect(formatRupees(97000), '₹970');
    expect(formatRupees(97000, forcePaise: true), '₹970.00');
  });

  test('handles negative amounts', () {
    expect(formatRupees(-56900), contains('569'));
    expect(formatRupees(-56900), startsWith('-'));
  });
}

void parseTests() {
  group('parseRupeesToPaise', () {
    test('whole, fractional, trailing dot', () {
      expect(parseRupeesToPaise('240'), 24000);
      expect(parseRupeesToPaise('240.5'), 24050);
      expect(parseRupeesToPaise('240.50'), 24050);
      expect(parseRupeesToPaise('0.05'), 5);
      expect(parseRupeesToPaise('12.'), 1200);
    });
    test('commas and a rupee sign, as pasted', () {
      expect(parseRupeesToPaise('1,23,456.50'), 12345650);
      expect(parseRupeesToPaise('₹ 300,000'), 30000000);
    });
    test('paiseToInput is what a field starts with', () {
      expect(paiseToInput(12345650), '1,23,456.50');
      expect(paiseToInput(30000000), '3,00,000');
      expect(paiseToInput(5), '0.05');
      expect(paiseToInput(0), '');
    });
    test('rejects junk', () {
      for (final String s in <String>['', '.', 'abc', '1.234', '1.2.3', ',', '-5', '1234567890']) {
        expect(parseRupeesToPaise(s), isNull, reason: s);
      }
    });
  });

  test('compactRupees', () {
    const Map<int, String> cases = <int, String>{
      0: '₹0', 95000: '₹950', 100000: '₹1K', 7920000: '₹79.2K', 9999900: '₹1L', 43200000: '₹4.3L', 1200000000: '₹1.2Cr', -50000: '-₹500',
    };
    cases.forEach((int p, String want) => expect(compactRupees(p), want, reason: '$p'));
  });
}
