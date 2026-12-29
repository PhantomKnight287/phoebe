import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

/// Waits up to [limit] for another connection to let go of the file.
///
/// Not `PRAGMA busy_timeout`: SQLite counts the time it asked to sleep, not
/// the time that passed, and outside release builds Dart's profiler wakes the
/// thread every millisecond, so its five seconds were over in 50 ms.
void waitWhenBusy(Database db, [Duration limit = const Duration(seconds: 5)]) {
  final Stopwatch waited = Stopwatch();
  db.busyHandler = (int count) {
    if (count == 0) {
      waited
        ..reset()
        ..start();
    }
    if (waited.elapsed >= limit) return false;
    sleep(Duration(milliseconds: count < 10 ? 2 : 20));
    return true;
  };
}
