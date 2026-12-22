import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/parsing/extract.dart';
import 'package:phoebe/domain/time.dart';

void main() {
  group('amountsInPaise', () {
    test('reads each currency marker', () {
      expect(amountsInPaise('Rs.240'), <int>[24000]);
      expect(amountsInPaise('Rs 240'), <int>[24000]);
      expect(amountsInPaise('Rs240.50'), <int>[24050]);
      expect(amountsInPaise('INR 1,000'), <int>[100000]);
      expect(amountsInPaise('INR500.00'), <int>[50000]);
      expect(amountsInPaise('₹99.5'), <int>[9950]);
      expect(amountsInPaise('₹ 1,23,456.78'), <int>[12345678]);
      expect(amountsInPaise('rs. 10'), <int>[1000]);
    });

    test('returns every amount in order', () {
      expect(amountsInPaise('paid Rs.100 bal INR 2,000.00'), <int>[10000, 200000]);
    });

    test('ignores markers inside words and markers without digits', () {
      expect(amountsInPaise('3 hrs.5 left'), isEmpty);
      expect(amountsInPaise('MINR 50'), isEmpty);
      expect(amountsInPaise('Rs. only'), isEmpty);
    });

    test('rejects more than two decimals and malformed commas', () {
      expect(amountsInPaise('Rs.1.234'), isEmpty);
      expect(amountsInPaise('Rs.,500'), isEmpty);
    });
  });

  group('parseDateIst', () {
    test('dd-MM-yy', () => expect(parseDateIst('05-12-26'), fromIst(2026, 12, 5)));
    test('dd-MMM-yyyy', () => expect(parseDateIst('05-Dec-2026'), fromIst(2026, 12, 5)));
    test('dd-MMM-yyyy any case', () => expect(parseDateIst('05-DEC-2026'), fromIst(2026, 12, 5)));
    test('dd/MM/yyyy', () => expect(parseDateIst('05/12/2026'), fromIst(2026, 12, 5)));
    test('yyyy-MM-dd', () => expect(parseDateIst('2026-12-05'), fromIst(2026, 12, 5)));

    test('rejects impossible dates', () {
      expect(parseDateIst('31-02-26'), isNull);
      expect(parseDateIst('29-02-2025'.replaceAll('-', '/')), isNull);
      expect(parseDateIst('2026-13-01'), isNull);
      expect(parseDateIst('00-Jan-2026'), isNull);
      expect(parseDateIst('05-Foo-2026'), isNull);
    });

    test('accepts a real leap day', () => expect(parseDateIst('29/02/2028'), fromIst(2028, 2, 29)));
    test('rejects other shapes', () => expect(parseDateIst('5 Dec 2026'), isNull));
  });

  group('findDateIst', () {
    test('finds the first date in text', () {
      expect(findDateIst('debited on 05-12-26 at shop'), fromIst(2026, 12, 5));
      expect(findDateIst('on 2026-12-05.'), fromIst(2026, 12, 5));
    });
    test('skips impossible candidates', () => expect(findDateIst('ref 99-99-99 on 01-12-26'), fromIst(2026, 12, 1)));
    test('null without a date', () => expect(findDateIst('no date here'), isNull));
  });

  group('occurredAt', () {
    final int received = fromIst(2026, 12, 5, 14, 30);
    test('no date uses received time', () => expect(occurredAt(null, received), received));
    test('same day keeps received time', () => expect(occurredAt(fromIst(2026, 12, 5), received), received));
    test('an earlier day uses that day', () => expect(occurredAt(fromIst(2026, 12, 3), received), fromIst(2026, 12, 3)));
    test('a date after receipt is not trusted', () => expect(occurredAt(fromIst(2026, 12, 9), received), received));
  });
}
