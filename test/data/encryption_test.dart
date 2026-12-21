import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/db/db_key.dart';
import 'package:phoebe/data/db/open.dart';
import 'package:sqlite3/sqlite3.dart';

class _MemoryKeyStore implements KeyStore {
  String? value;
  int writes = 0;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String hexKey) async {
    value = hexKey;
    writes++;
  }
}

void main() {
  group('db key', () {
    test('first run generates 32 random bytes and stores them', () async {
      final _MemoryKeyStore store = _MemoryKeyStore();
      final String key = await loadOrCreateDbKey(store, random: Random(1));
      expect(isValidDbKey(key), isTrue);
      expect(key.length, 64);
      expect(store.value, key);
    });

    test('second run reuses the stored key', () async {
      final _MemoryKeyStore store = _MemoryKeyStore();
      final String a = await loadOrCreateDbKey(store);
      final String b = await loadOrCreateDbKey(store);
      expect(b, a);
      expect(store.writes, 1);
    });

    test('a malformed stored key is an error, never replaced', () async {
      final _MemoryKeyStore store = _MemoryKeyStore()..value = 'nope';
      await expectLater(loadOrCreateDbKey(store), throwsStateError);
      expect(store.value, 'nope');
    });
  });

  group('SQLCipher file', () {
    late Directory dir;
    late File file;
    late String key;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('phoebe_enc');
      file = File('${dir.path}/test.db');
      key = await loadOrCreateDbKey(_MemoryKeyStore());
    });
    tearDown(() => dir.delete(recursive: true));

    test('data survives reopen with the key, and is unreadable without it',
        () async {
      PhoebeDatabase db = PhoebeDatabase(encryptedExecutor(file, key));
      final int seeded = (await db.select(db.categories).get()).length;
      expect(seeded, greaterThan(15));
      await db.close();

      // No key: the file must not even read as a database.
      final Database plain = sqlite3.open(file.path);
      expect(() => plain.select('SELECT count(*) FROM sqlite_master'),
          throwsA(isA<SqliteException>()));
      plain.dispose();

      // Wrong key: also unreadable.
      final String wrong = '0' * 64;
      final PhoebeDatabase bad = PhoebeDatabase(encryptedExecutor(file, wrong));
      await expectLater(bad.select(bad.categories).get(), throwsA(anything));
      await bad.close().catchError((Object _) {});

      // Right key again: same data.
      db = PhoebeDatabase(encryptedExecutor(file, key));
      expect((await db.select(db.categories).get()).length, seeded);
      await db.close();
    });

    test('plaintext header is absent', () async {
      final PhoebeDatabase db = PhoebeDatabase(encryptedExecutor(file, key));
      await db.select(db.categories).get();
      await db.close();
      final List<int> head = await file.openRead(0, 16).first;
      expect(String.fromCharCodes(head).startsWith('SQLite format 3'), isFalse);
    });
  });
}
