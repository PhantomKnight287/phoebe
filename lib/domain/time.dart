import 'package:intl/intl.dart';

/// All timestamps are UTC epoch millis; people see India Standard Time
/// (UTC+5:30, no daylight saving). Pure Dart, no Flutter imports.
const int istOffsetMs = 19800000;
const int dayMs = 86400000;

/// IST wall-clock fields, carried in a UTC [DateTime] so nothing depends on
/// the device time zone.
DateTime istWall(int utcMs) =>
    DateTime.fromMillisecondsSinceEpoch(utcMs + istOffsetMs, isUtc: true);

/// UTC millis of the IST wall clock [y]-[m]-[d] [hh]:[mm].
int fromIst(int y, int m, int d, [int hh = 0, int mm = 0]) =>
    DateTime.utc(y, m, d, hh, mm).millisecondsSinceEpoch - istOffsetMs;

int istStartOfDay(int utcMs) => ((utcMs + istOffsetMs) ~/ dayMs) * dayMs - istOffsetMs;

/// A calendar month in IST. [end] is exclusive.
class MonthRange {
  const MonthRange(this.year, this.month);
  final int year;
  final int month;

  factory MonthRange.containing(int utcMs) {
    final DateTime w = istWall(utcMs);
    return MonthRange(w.year, w.month);
  }

  int get start => fromIst(year, month, 1);
  int get end => next.start;
  MonthRange get next => month == 12 ? MonthRange(year + 1, 1) : MonthRange(year, month + 1);
  MonthRange get previous => month == 1 ? MonthRange(year - 1, 12) : MonthRange(year, month - 1);
  String get label => DateFormat('MMMM').format(DateTime.utc(year, month));

  @override
  bool operator ==(Object other) => other is MonthRange && other.year == year && other.month == month;
  @override
  int get hashCode => Object.hash(year, month);
}

String timeLabel(int utcMs) => DateFormat('h:mm a').format(istWall(utcMs)).toLowerCase();

/// "Today", "Yesterday", otherwise "Sat, 14 Dec".
String dayLabel(int utcMs, int nowMs) {
  final int today = istStartOfDay(nowMs);
  final int day = istStartOfDay(utcMs);
  if (day == today) return 'Today';
  if (day == today - dayMs) return 'Yesterday';
  return DateFormat('EEE, d MMM').format(istWall(utcMs));
}

/// "Today, 9:41 pm" / "19 Dec, 2:34 pm".
String whenLabel(int utcMs, int nowMs) {
  final int today = istStartOfDay(nowMs);
  final int day = istStartOfDay(utcMs);
  final String t = timeLabel(utcMs);
  if (day == today) return 'Today, $t';
  if (day == today - dayMs) return 'Yesterday, $t';
  return '${DateFormat('d MMM').format(istWall(utcMs))}, $t';
}

/// Whole days from today (IST) to the next occurrence of day-of-month [day].
/// 0 means today. Days past the end of a short month land on its last day.
int daysUntilDayOfMonth(int nowMs, int day) {
  final DateTime today = istWall(nowMs);
  int clampTo(int y, int m) => day > DateTime.utc(y, m + 1, 0).day ? DateTime.utc(y, m + 1, 0).day : day;
  DateTime target = DateTime.utc(today.year, today.month, clampTo(today.year, today.month));
  final DateTime todayDate = DateTime.utc(today.year, today.month, today.day);
  if (target.isBefore(todayDate)) {
    final int y = today.month == 12 ? today.year + 1 : today.year;
    final int m = today.month == 12 ? 1 : today.month + 1;
    target = DateTime.utc(y, m, clampTo(y, m));
  }
  return target.difference(todayDate).inDays;
}

/// "21 Nov".
String dayMonthLabel(int utcMs) => DateFormat('d MMM').format(istWall(utcMs));

/// "21 Nov 2026".
String fullDateLabel(int utcMs) => DateFormat('d MMM yyyy').format(istWall(utcMs));
