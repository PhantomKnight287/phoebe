/// Records in the layout of a real One Pune card. The machine and station
/// codes are changed; times, fares and balances are the real ones.
String _hex(int v, int n) => v.toRadixString(16).toUpperCase().padLeft(n, '0');

/// A ride that ended [minute] minutes after the card's first day.
String rideBlock(int minute, int farePaise, int leftPaise) =>
    '0A1B64010000${_hex(minute, 6)}0201${_hex(farePaise ~/ 10, 4)}${_hex(leftPaise ~/ 10, 5)}000';
String entryBlock(int minute) => '0A1B64010000${_hex(minute, 6)}015E0002${'0' * 8}';

String record({required String date, required int paise, required List<String> blocks}) {
  final String r = '1131323334353637380050${paise.toString().padLeft(12, '0')}${'0' * 12}${date}0040FF0131000006${blocks.join()}';
  return r.padRight(254, '0');
}

/// (minute, left) of the 9 rides read on 2026-12-26, oldest first; all 22.50.
const List<(int, int)> realRides = <(int, int)>[
  (0x0312D9, 34330), (0x032108, 32080), (0x0323BA, 29830), (0x0326A8, 27580), (0x032959, 25330),
  (0x032C48, 23080), (0x032EF9, 20830), (0x0331E8, 18580), (0x03351C, 16330),
];

/// The card's log for [rides] (minute, fare, left), oldest first: the last five
/// rides, each as a way in and a way out. [date] of a minute, as yymmdd.
List<String> logOf(List<(int, int, int)> rides, String Function(int minute) date) {
  final List<String> out = <String>[];
  for (int i = rides.length - 1; i >= 0 && i >= rides.length - 5; i--) {
    final List<String> before = <String>[
      for (int j = i - 1; j >= 0 && j >= i - 4; j--) rideBlock(rides[j].$1, rides[j].$2, rides[j].$3),
    ];
    final (int m, int fare, int left) = rides[i];
    out
      ..add(record(date: date(m), paise: fare, blocks: <String>[entryBlock(m - 33), rideBlock(m, fare, left), ...before.take(3)]))
      ..add(record(date: date(m), paise: 0, blocks: <String>[entryBlock(m - 33), ...before]));
  }
  return out;
}

/// The day a minute falls on when the card's first day is 1 August 2026.
String realDate(int minute) {
  final DateTime d = DateTime.utc(2026, 8).add(Duration(minutes: minute));
  return '26${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
}

List<String> realLog() => logOf(<(int, int, int)>[for (final (int m, int l) in realRides) (m, 2250, l)], realDate);

/// What a recharge left in the log on 2026-12-29: three records
/// that are no ride and hold no amount, newest first.
final List<String> rechargeRecords = <String>[
  '110000000000000000006C${'0' * 24}2612290040'.padRight(254, '0'),
  '010000000000000000006B${'0' * 24}2612292940${'F' * 180}'.padRight(254, '0'),
  '1100000000000000000069${'0' * 24}2612290040'.padRight(254, '0'),
];

/// (minute, left) after [realRides], as read on 2026-12-30; all 22.50. The
/// recharge of 1,000 less its fee is between the third and the fourth.
const List<(int, int)> rechargedRides = <(int, int)>[
  (0x03486E, 14080), (0x034B18, 11830), (0x034E07, 9580), (0x0350B9, 105910), (0x0353A7, 103660), (0x03566D, 101410),
];

/// The log read on 2026-12-30: three rides, the recharge, one way out.
List<String> rechargedLog() {
  final List<String> rides = logOf(<(int, int, int)>[
    for (final (int m, int l) in <(int, int)>[realRides.last, ...rechargedRides]) (m, 2250, l),
  ], realDate);
  return <String>[...rides.take(6), ...rechargeRecords, rides[6]];
}
