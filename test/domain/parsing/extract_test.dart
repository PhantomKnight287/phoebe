import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/parsing/extract.dart';
import 'package:phoebe/domain/time.dart';

void main() {
  moreTests();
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

void moreTests() {
  group('parseAmountToken', () {
    test('plain, commas, decimals', () {
      expect(parseAmountToken('299'), 29900);
      expect(parseAmountToken('1291.45'), 129145);
      expect(parseAmountToken('2,60,722.85'), 26072285);
      expect(parseAmountToken('490868.9'), 49086890);
    });
    test('rejects junk', () {
      expect(parseAmountToken(''), isNull);
      expect(parseAmountToken('1.234'), isNull);
      expect(parseAmountToken('abc'), isNull);
    });
  });

  group('istFrom', () {
    test('numeric and named months, two-digit years', () {
      expect(istFrom(year: '26', month: '12', day: '22'), fromIst(2026, 12, 22));
      expect(istFrom(year: '2026', month: 'NOV', day: '02'), fromIst(2026, 11, 2));
      expect(istFrom(year: '2026', month: 'Dec', day: '1', hour: '6', minute: '22', pm: true), fromIst(2026, 12, 1, 18, 22));
      expect(istFrom(year: '2026', month: 'Dec', day: '1', hour: '12', minute: '5', pm: false), fromIst(2026, 12, 1, 0, 5));
      expect(istFrom(year: '2026', month: '1', day: '20', hour: '23', minute: '59'), fromIst(2026, 1, 20, 23, 59));
    });
    test('rejects impossible values', () {
      expect(istFrom(year: '26', month: '02', day: '30'), isNull);
      expect(istFrom(year: '26', month: 'Foo', day: '1'), isNull);
      expect(istFrom(year: '26', month: '1', day: '1', hour: '24', minute: '0'), isNull);
    });
  });

  group('inferYear', () {
    final int received = fromIst(2026, 1, 3, 10);
    test('same year when not after receipt', () => expect(inferYear(day: 2, month: 1, receivedAt: received), 2026));
    test('previous year when it would be in the future', () => expect(inferYear(day: 30, month: 12, receivedAt: received), 2025));
  });

  group('exactOrReceived', () {
    final int received = fromIst(2026, 12, 5, 14, 30);
    test('an earlier exact time is kept', () => expect(exactOrReceived(fromIst(2026, 12, 5, 14, 29), received), fromIst(2026, 12, 5, 14, 29)));
    test('a later time is clamped to receipt', () => expect(exactOrReceived(fromIst(2026, 12, 5, 14, 31), received), received));
    test('null falls back', () => expect(exactOrReceived(null, received), received));
  });

  group('maskAmounts', () {
    const String sms = 'Txn Rs.400.00 On Card 3453 by UPI 951944563326. Avl limit: INR 53,690.35';
    test('hides every amount but the one that may be shown', () {
      expect(maskAmounts(sms, keepPaise: 40000), 'Txn Rs.400.00 On Card 3453 by UPI 951944563326. Avl limit: ₹•••••');
    });
    test('hides all when none may be shown', () => expect(maskAmounts(sms), isNot(contains('400'))));
    test('text without amounts is unchanged', () => expect(maskAmounts('Ref 123456'), 'Ref 123456'));
  });
}
