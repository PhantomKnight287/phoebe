import '../time.dart';

/// One ride, as the card wrote it down when leaving the station.
class Ride {
  const Ride({required this.at, required this.farePaise, required this.leftPaise});
  final int at;
  final int farePaise;

  /// On the card right after it.
  final int leftPaise;

  int get _before => leftPaise + farePaise;
}

/// Seen once, in the middle of a recharge: no machine, a counter, no amount, a
/// date, and then nothing written.
final RegExp _noRide = RegExp(r'^010{16}[0-9A-F]{4}0{24}[0-9]{6}[0-9A-F]{2}40F*0*$');

/// The rides a One Pune card remembers, oldest first. Worked out from a real
/// card (December 2026); there is no public description.
///
/// Each of the log's 10 records is one tap at a gate: the amount and date, then
/// up to 5 blocks of 17 bytes: the tap itself or the ride it ended, and the
/// rides before it. A block has minutes since a day the card does not name, so
/// that day comes from the dated records, which must all agree.
///
/// A recharge leaves records too, with a date but no ride and no amount: those
/// are passed over, and the balances show what was loaded.
///
/// Null unless everything fits: a wrong ride is worse than none.
List<Ride>? readOnePune(List<String> records) {
  final Map<int, (int, int)> rides = <int, (int, int)>{};
  final Set<int> firstDays = <int>{};
  for (final String r in records) {
    if (r.length == 254 && _noRide.hasMatch(r)) continue;
    if (!RegExp(r'^11[0-9A-F]{252}$').hasMatch(r)) return null;
    final int? amount = int.tryParse(r.substring(22, 34));
    final int? yy = int.tryParse(r.substring(46, 48)),
        mm = int.tryParse(r.substring(48, 50)),
        dd = int.tryParse(r.substring(50, 52));
    if (amount == null || yy == null || mm == null || dd == null) return null;
    (int, int)? newest; // minute, fare
    for (int i = 68; i + 34 <= r.length; i += 34) {
      final String b = r.substring(i, i + 34);
      if (RegExp(r'^0+$').hasMatch(b)) break;
      if (!b.startsWith('0A1B6401')) return null;
      final int minute = int.parse(b.substring(12, 18), radix: 16);
      final int fare = int.parse(b.substring(22, 26), radix: 16) * 10;
      final int left = int.parse(b.substring(26, 31), radix: 16) * 10;
      // Going in: no fare and no balance yet.
      if (b.substring(18, 22) == '015E' && left == 0) continue;
      final (int, int)? same = rides[minute];
      if (same != null && same != (fare, left)) return null;
      rides[minute] = (fare, left);
      if (newest == null || minute > newest.$1) newest = (minute, fare);
    }
    if (amount > 0 && newest != null) {
      if (newest.$2 != amount) return null;
      final int day = DateTime.utc(2000 + yy, mm, dd).millisecondsSinceEpoch ~/ dayMs;
      firstDays.add(day - newest.$1 ~/ (24 * 60));
    }
  }
  if (rides.isEmpty) return <Ride>[];
  if (firstDays.length != 1) return null;
  final int start = firstDays.single * dayMs - istOffsetMs;
  final List<Ride> out = <Ride>[
    for (final int m in rides.keys.toList()..sort())
      Ride(at: start + m * 60000, farePaise: rides[m]!.$1, leftPaise: rides[m]!.$2),
  ];
  for (int i = 1; i < out.length; i++) {
    if (out[i]._before < out[i - 1].leftPaise) return null; // Money lost between two rides.
  }
  return out;
}

/// What was put on the card between [rides], oldest first.
int loadedBetween(List<Ride> rides) {
  int sum = 0;
  for (int i = 1; i < rides.length; i++) {
    sum += rides[i]._before - rides[i - 1].leftPaise;
  }
  return sum;
}

/// What the card shows happened since it was last read.
class CardNews {
  const CardNews({required this.rides, required this.earlierPaise, required this.loadedPaise});

  /// New ones, with their exact times.
  final List<Ride> rides;

  /// Spent on rides the card no longer remembers.
  final int earlierPaise;

  /// Put on the card.
  final int loadedPaise;
}

/// [lastAt] and [leftPaise] are the newest ride known and what it left.
/// [waitingPaise] was paid for but not on the card then: if there is more on
/// it now than before, that is where it came from.
CardNews newsSince(List<Ride> rides, {required int lastAt, required int leftPaise, required int waitingPaise}) {
  final List<Ride> fresh = rides.where((Ride r) => r.at > lastAt).toList();
  if (fresh.isEmpty) return const CardNews(rides: <Ride>[], earlierPaise: 0, loadedPaise: 0);
  final int inside = loadedBetween(fresh);
  final int before = fresh.first._before;
  if (rides.any((Ride r) => r.at == lastAt)) {
    return CardNews(rides: fresh, earlierPaise: 0, loadedPaise: inside + before - leftPaise);
  }
  final int gone = leftPaise - before;
  if (gone >= 0) return CardNews(rides: fresh, earlierPaise: gone, loadedPaise: inside);
  final int loaded = waitingPaise >= -gone ? waitingPaise : -gone;
  return CardNews(rides: fresh, earlierPaise: gone + loaded, loadedPaise: inside + loaded);
}

/// Splits [paise] over the months between two days by their working days.
/// Gives when to file each part; the last is just before [to].
List<(int at, int paise)> spreadOverMonths(int paise, {required int from, required int to}) {
  if (paise <= 0) return const <(int, int)>[];
  final Map<MonthRange, int> days = <MonthRange, int>{};
  final Map<MonthRange, int> lastDay = <MonthRange, int>{};
  for (int d = istStartOfDay(from) + dayMs; d < istStartOfDay(to); d += dayMs) {
    if (istWall(d).weekday > DateTime.friday) continue;
    final MonthRange m = MonthRange.containing(d);
    days[m] = (days[m] ?? 0) + 1;
    lastDay[m] = d;
  }
  if (days.isEmpty) return <(int, int)>[(to - 60000, paise)];
  final int all = days.values.fold<int>(0, (int a, int b) => a + b);
  final List<(int, int)> out = <(int, int)>[];
  int left = paise;
  for (final MonthRange m in days.keys) {
    final bool last = out.length == days.length - 1;
    final int part = last ? left : paise * days[m]! ~/ all;
    left -= part;
    if (part > 0) out.add((lastDay[m]! + dayMs ~/ 2, part));
  }
  return out;
}
