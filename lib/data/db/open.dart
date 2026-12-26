import 'dart:io';

import 'package:drift/drift.dart' show QueryExecutor;
import 'package:drift/native.dart';

import '../../platform/app_paths.dart';
import '../backup/restore_swap.dart';
import 'database.dart';
import 'db_key.dart';

const String dbFileName = 'phoebe.db';

/// Opens the encrypted database in the app-private files directory.
/// The key comes from the Android Keystore via [KeyStore].
/// [filesDir] skips the method channel, which a background isolate lacks.
Future<PhoebeDatabase> openEncryptedDatabase({KeyStore? keyStore, String? filesDir}) async {
  final String key = await loadOrCreateDbKey(keyStore ?? SecureKeyStore());
  final String dir = filesDir ?? await AppPaths.filesDir();
  RestoreSwap(dir, dbFileName).finish();
  return PhoebeDatabase(encryptedExecutor(File('$dir/$dbFileName'), key));
}

/// A SQLCipher-backed executor. Refuses to open if SQLCipher is missing,
/// because a plain SQLite build would silently write plaintext.
QueryExecutor encryptedExecutor(File file, String hexKey) {
  return NativeDatabase.createInBackground(
    file,
    setup: (rawDb) {
      final cipher = rawDb.select('PRAGMA cipher_version;');
      if (cipher.isEmpty) {
        throw StateError('SQLCipher is not available; refusing to open');
      }
      rawDb.execute(keyPragma(hexKey));
      // The UI and the background task may open the file at the same time.
      rawDb.execute('PRAGMA busy_timeout = 5000;');
    },
  );
}
