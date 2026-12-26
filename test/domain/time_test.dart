import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/time.dart';

void main() {
  test('IST wall clock is UTC+5:30', () {
    // 2026-12-20 18:30 UTC is 2026-12-21 00:00 IST.
    final int utc = DateTime.utc(2026, 12, 20, 18, 30).millisecondsSinceEpoch;
    final DateTime w = istWall(utc);
    expect((w.year, w.month, w.day, w.hour, w.minute), (2026, 12, 21, 0, 0));
    expect(istStartOfDay(utc), utc);
    expect(istStartOfDay(utc + 3600000), utc);
    expect(istStartOfDay(utc - 1), utc - dayMs);
  });

  test('fromIst round-trips', () {
    final int ms = fromIst(2026, 12, 20, 17, 40);
    final DateTime w = istWall(ms);
    expect((w.day, w.hour, w.minute), (20, 17, 40));
  });

  test('month range follows IST, not UTC', () {
    // 2026-11-30 19:00 UTC is already 1 Dec in IST.
    final int ms = DateTime.utc(2026, 11, 30, 19).millisecondsSinceEpoch;
    final MonthRange m = MonthRange.containing(ms);
    expect(m, const MonthRange(2026, 12));
    expect(m.start <= ms && ms < m.end, isTrue);
    expect(m.end, const MonthRange(2027, 1).start);
    expect(const MonthRange(2027, 1).previous, const MonthRange(2026, 12));
    expect(const MonthRange(2026, 12).next, const MonthRange(2027, 1));
    expect(m.label, 'December');
  });

  test('labels', () {
    final int now = fromIst(2026, 12, 20, 20, 0);
    expect(dayLabel(fromIst(2026, 12, 20, 1), now), 'Today');
    expect(dayLabel(fromIst(2026, 12, 19, 23, 59), now), 'Yesterday');
    expect(dayLabel(fromIst(2026, 12, 14, 13), now), 'Mon, 14 Dec');
    expect(dayLabel(fromIst(2025, 12, 14, 13), now), 'Sun, 14 Dec 2025');
    expect(timeLabel(fromIst(2026, 12, 20, 17, 40)), '5:40 pm');
    expect(whenLabel(fromIst(2026, 12, 20, 21, 41), now), 'Today, 9:41 pm');
    expect(whenLabel(fromIst(2026, 12, 19, 14, 34), now), 'Yesterday, 2:34 pm');
    expect(whenLabel(fromIst(2026, 12, 1, 14, 34), now), '1 Dec, 2:34 pm');
  });

  test('labels follow the phone', () {
    addTearDown(() => ClockStyle.current = const ClockStyle());
    final int now = fromIst(2026, 12, 25, 20);
    final int at = fromIst(2026, 12, 21, 18, 22);
    ClockStyle.current = ClockStyle.of(use24Hour: true, region: 'IN');
    expect((timeLabel(at), whenLabel(at, now), timeLabel(fromIst(2026, 12, 23, 6, 6))), ('18:22', '21 Dec, 18:22', '06:06'));
    ClockStyle.current = ClockStyle.of(use24Hour: false, region: 'US');
    expect((whenLabel(at, now), dayLabel(at, now)), ('Dec 21, 6:22 pm', 'Mon, Dec 21'));
    expect((fullDateLabel(at), longDateLabel(at)), ('Dec 21, 2026', 'Mon, Dec 21, 2026'));
  });

  test('days until a day of month', () {
    final int now = fromIst(2026, 12, 20, 9);
    expect(daysUntilDayOfMonth(now, 20), 0);
    expect(daysUntilDayOfMonth(now, 25), 5);
    expect(daysUntilDayOfMonth(now, 5), 16); // 5 Jan
    // 31st in a 30-day month lands on the 30th.
    expect(daysUntilDayOfMonth(fromIst(2026, 11, 28), 31), 2);
    // Late December rolls into January (short February clamps).
    expect(daysUntilDayOfMonth(fromIst(2027, 1, 30), 30), 0);
    expect(daysUntilDayOfMonth(fromIst(2027, 2, 1), 30), 27);
  });
}
