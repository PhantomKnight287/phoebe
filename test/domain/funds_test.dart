import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/funds/funds.dart';
import 'package:phoebe/domain/time.dart';

void main() {
  test('the balance over every kind of entry', () {
    expect(
        fundBalance(<(FundEntryType, int)>[
          (FundEntryType.deposit, 1000), (FundEntryType.transferIn, 200), (FundEntryType.withdrawal, 50),
          (FundEntryType.spend, 300), (FundEntryType.transferOut, 100),
        ]),
        750);
  });
  group('monthlyNeeded', () {
    final int now = fromIst(2026, 12, 25);
    test('what is missing over the months left, this one included', () {
      expect(monthlyNeeded(balance: 4000000, target: 6000000, by: fromIst(2027, 3, 1), now: now), 500000);
    });
    test('rounded up to a rupee, so it does get there', () {
      expect(monthlyNeeded(balance: 0, target: 1000000, by: fromIst(2027, 2, 1), now: now), 333400);
    });
    test('nothing once reached, or with no date', () {
      expect(monthlyNeeded(balance: 5, target: 5, by: now, now: now), 0);
      expect(monthlyNeeded(balance: 0, target: 5, by: null, now: now), isNull);
      expect(monthlyNeeded(balance: 0, target: null, by: now, now: now), isNull);
    });
    test('a date gone by asks for all of it now', () => expect(monthlyNeeded(balance: 0, target: 700, by: fromIst(2026, 10, 1), now: now), 700));
  });
}
