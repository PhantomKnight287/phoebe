import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/spend/counts_in.dart';
import 'package:phoebe/domain/time.dart';

void main() {
  const MonthRange nov = MonthRange(2026, 11);

  test('a move is all of it in one month', () {
    const CountsIn c = CountsIn(MonthRange(2026, 12));
    expect((c.shareOf(100000, nov), c.shareOf(100000, nov.next), c.shareOf(100000, nov.next.next)), (0, 100000, 0));
    expect(c.label, 'December 2026');
  });

  test('a spread adds up to the paisa, over a new year too', () {
    const CountsIn c = CountsIn(nov, months: 7);
    MonthRange m = nov.previous;
    int sum = 0;
    for (int i = 0; i < 12; i++, m = m.next) {
      sum += c.shareOf(100001, m);
    }
    expect(sum, 100001);
    expect(c.last, const MonthRange(2027, 5));
    expect(c.shareOf(100001, const MonthRange(2027, 6)), 0);
    expect(c.label, 'Nov 2026 to May 2027');
  });

  test('stored and read back', () {
    const CountsIn c = CountsIn(MonthRange(2027, 1), months: 3);
    expect(CountsIn.stored(c.from.start, 3), c);
    expect(CountsIn.stored(null, 1), isNull);
  });
}
