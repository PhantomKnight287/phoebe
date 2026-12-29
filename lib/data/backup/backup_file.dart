import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';

import '../db/busy.dart';
import '../db/db_key.dart';

/// Why a backup could not be made or read, in words for the user.
class BackupProblem implements Exception {
  const BackupProblem(this.message);
  final String message;
  @override
  String toString() => message;
}

/// What is in a backup.
class BackupInfo {
  const BackupInfo({required this.at, required this.schema, required this.payments, required this.accounts});
  final int at;
  final int schema;
  final int payments;
  final int accounts;
}

/// The backup file: a SQLCipher database locked with the user's password,
/// holding every table, the vendor pictures (`backup_files`) and when it was
/// made (`backup_meta`). Everything here runs in its own isolate.
class BackupFile {
  static const String _files = 'backup_files', _meta = 'backup_meta';

  /// Phones differ in what they add around a typed or pasted password.
  static String _clean(String password) => password.trim();

  static Database _open(String path, {String? hexKey, String? password, OpenMode mode = OpenMode.readWrite}) {
    final Database db = sqlite3.open(path, mode: mode);
    try {
      if (db.select('PRAGMA cipher_version').isEmpty) throw StateError('SQLCipher is not available');
      db.execute(hexKey != null ? keyPragma(hexKey) : "PRAGMA key = '${_clean(password!).replaceAll("'", "''")}'");
      waitWhenBusy(db);
      return db;
    } catch (_) {
      db.close();
      rethrow;
    }
  }

  static List<String> _tables(Database db, [String schema = 'main']) => <String>[
        for (final Row r in db.select(
            "SELECT name FROM $schema.sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name"))
          r['name'] as String,
      ];

  static int _count(Database db, String table) => db.select('SELECT COUNT(*) AS n FROM "$table"').first['n'] as int;

  /// Writes the database at [dbPath] and the pictures in [picturesDir] to
  /// [out], then opens it again with the password to be sure of it.
  static Future<BackupInfo> create({
    required String dbPath,
    required String hexKey,
    required String password,
    required String picturesDir,
    required String out,
    required int now,
  }) =>
      Isolate.run(() {
        final File part = File(out);
        if (part.existsSync()) part.deleteSync();
        part.createSync(); // Attaching does not create it.
        final Map<String, int> counts = <String, int>{};
        final Database db = _open(dbPath, hexKey: hexKey);
        try {
          db.execute('ATTACH DATABASE ? AS copy KEY ?', <Object>[out, _clean(password)]);
          // One transaction, so that nothing changes halfway through.
          db.execute('BEGIN');
          db.select("SELECT sqlcipher_export('copy')");
          final int schema = db.select('PRAGMA main.user_version').first.values.first! as int;
          db.execute('CREATE TABLE copy.$_files (name TEXT PRIMARY KEY, bytes BLOB NOT NULL)');
          db.execute('CREATE TABLE copy.$_meta (at INTEGER NOT NULL)');
          db.execute('INSERT INTO copy.$_meta VALUES (?)', <Object>[now]);
          // A run that was going on here means nothing anywhere else.
          db.execute("DELETE FROM copy.sync_state WHERE key = 'inbox_lock'");
          final Directory pictures = Directory(picturesDir);
          if (pictures.existsSync()) {
            for (final File f in pictures.listSync().whereType<File>()) {
              if (!f.path.endsWith('.png')) continue;
              db.execute('INSERT INTO copy.$_files VALUES (?, ?)', <Object>[f.uri.pathSegments.last, f.readAsBytesSync()]);
            }
          }
          for (final String t in _tables(db)) {
            if (t != 'sync_state') counts[t] = _count(db, t);
          }
          db.execute('COMMIT');
          db.execute('PRAGMA copy.user_version = $schema');
          db.execute('DETACH DATABASE copy');
        } finally {
          db.close();
        }
        final Database check = _open(out, password: password, mode: OpenMode.readOnly);
        try {
          _verify(check);
          for (final MapEntry<String, int> e in counts.entries) {
            if (_count(check, e.key) != e.value) throw const BackupProblem('The backup came out incomplete. Try again.');
          }
          return _info(check);
        } finally {
          check.close();
        }
      });

  /// Copies the database file while others have it open. Nobody can write
  /// meanwhile, so the copy is whole.
  static Future<void> copy({required String dbPath, required String hexKey, required String out}) => Isolate.run(() {
        final Database db = _open(dbPath, hexKey: hexKey);
        try {
          db.execute('BEGIN IMMEDIATE');
          File(dbPath).copySync(out);
          db.execute('COMMIT');
        } finally {
          db.close();
        }
      });

  static void _verify(Database db) {
    if (db.select('PRAGMA cipher_integrity_check').isNotEmpty ||
        db.select('PRAGMA integrity_check').first.values.first != 'ok') {
      throw const BackupProblem('This backup file is damaged.');
    }
  }

  static BackupInfo _info(Database db) => BackupInfo(
        at: db.select('SELECT at FROM $_meta').first['at'] as int,
        schema: db.select('PRAGMA user_version').first.values.first! as int,
        payments: _count(db, 'transactions'),
        accounts: _count(db, 'accounts'),
      );

  static Database _openBackup(String path, String password) {
    final Database db;
    try {
      db = _open(path, password: password, mode: OpenMode.readOnly);
    } on SqliteException {
      throw const BackupProblem('This file could not be opened.');
    }
    try {
      if (!_tables(db).contains(_meta)) throw const BackupProblem('This is not a Phoebe backup.');
      _verify(db);
      return db;
    } on SqliteException {
      // SQLCipher cannot tell these apart.
      db.close();
      throw const BackupProblem('Wrong password, or not a Phoebe backup.');
    } catch (_) {
      db.close();
      rethrow;
    }
  }

  /// What the backup at [path] holds. Throws [BackupProblem].
  static Future<BackupInfo> read(String path, String password) => Isolate.run(() {
        final Database db = _openBackup(path, password);
        try {
          return _info(db);
        } finally {
          db.close();
        }
      });

  /// Turns the backup at [path] into a database for this phone at [out], under
  /// its own [hexKey], and puts the pictures back. [schema] is the newest this
  /// app understands.
  static Future<void> convert({
    required String path,
    required String password,
    required String hexKey,
    required String out,
    required String picturesDir,
    required int schema,
  }) =>
      Isolate.run(() {
        final File target = File(out);
        if (target.existsSync()) target.deleteSync();
        final Database db = _openBackup(path, password);
        try {
          final int version = _info(db).schema;
          if (version > schema) {
            throw const BackupProblem('This backup is from a newer Phoebe. Update the app first.');
          }
          for (final Row r in db.select('SELECT name, bytes FROM $_files')) {
            final String name = r['name'] as String;
            if (!RegExp(r'^[0-9]+\.png$').hasMatch(name)) continue; // Never a path.
            Directory(picturesDir).createSync(recursive: true);
            File('$picturesDir/$name').writeAsBytesSync(r['bytes'] as Uint8List, flush: true);
          }
        } finally {
          db.close();
        }
        // Read-only connections cannot attach a new file for writing.
        final Database into = _open(out, hexKey: hexKey, mode: OpenMode.readWriteCreate);
        try {
          into.execute('ATTACH DATABASE ? AS source KEY ?', <Object>[path, _clean(password)]);
          into.select("SELECT sqlcipher_export('main', 'source')");
          final int version = into.select('PRAGMA source.user_version').first.values.first! as int;
          into.execute('DETACH DATABASE source');
          into.execute('DROP TABLE $_files');
          into.execute('DROP TABLE $_meta');
          // Another phone numbers its SMS differently: look at all of them
          // again. Those already here are recognised.
          into.execute("UPDATE sync_state SET value = '0' WHERE key = 'last_sms_id'");
          into.execute('PRAGMA user_version = $version');
          if (into.select('PRAGMA integrity_check').first.values.first != 'ok') {
            throw const BackupProblem('The restored data did not check out. Nothing was changed.');
          }
        } finally {
          into.close();
        }
      });
}
