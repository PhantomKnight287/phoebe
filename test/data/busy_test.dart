import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/busy.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('a locked database is waited for as long as was asked, every time', () {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_busy');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final Database a = sqlite3.open('${tmp.path}/x.db'), b = sqlite3.open('${tmp.path}/x.db');
    waitWhenBusy(b, const Duration(milliseconds: 300));
    a
      ..execute('CREATE TABLE t (x)')
      ..execute('BEGIN IMMEDIATE');
    for (int i = 0; i < 2; i++) {
      final Stopwatch w = Stopwatch()..start();
      expect(() => b.execute('INSERT INTO t VALUES (1)'), throwsA(isA<SqliteException>()));
      expect(w.elapsedMilliseconds, inInclusiveRange(300, 2000));
    }
    a.execute('COMMIT');
    b.execute('INSERT INTO t VALUES (1)');
    a.close();
    b.close();
  });
}
