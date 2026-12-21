import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the database key lives. The real one is Android Keystore backed;
/// tests use an in-memory fake.
abstract class KeyStore {
  Future<String?> read();
  Future<void> write(String hexKey);
}

class SecureKeyStore implements KeyStore {
  SecureKeyStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _name = 'phoebe_db_key_v1';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _name);

  @override
  Future<void> write(String hexKey) => _storage.write(key: _name, value: hexKey);
}

/// Returns the existing key, or generates a random 32-byte key on first run
/// and stores it. Returned as 64 hex characters.
Future<String> loadOrCreateDbKey(KeyStore store, {Random? random}) async {
  final String? existing = await store.read();
  if (existing != null) {
    if (!isValidDbKey(existing)) {
      // Never silently replace a key: that would orphan the encrypted data.
      throw StateError('Stored database key is malformed');
    }
    return existing;
  }
  final Random rng = random ?? Random.secure();
  final String key = List<String>.generate(
    32,
    (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  await store.write(key);
  return key;
}

bool isValidDbKey(String key) => RegExp(r'^[0-9a-f]{64}$').hasMatch(key);

/// SQLCipher raw-key pragma, so no key derivation is applied.
String keyPragma(String hexKey) {
  assert(isValidDbKey(hexKey));
  return "PRAGMA key = \"x'$hexKey'\";";
}
