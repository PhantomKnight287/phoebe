import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/money.dart';

void main() {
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
