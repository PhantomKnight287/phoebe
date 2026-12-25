import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../data/email/email_sync.dart';

/// App passwords in the Android Keystore, one entry per mailbox.
class SecureMailPassword implements MailPassword {
  const SecureMailPassword();

  /// The single password from before there could be several mailboxes.
  static const String _single = 'phoebe_mail_password_v1';
  static const String _prefix = 'phoebe_mail_password_v2:';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  @override
  Future<String?> read(String address) => _storage.read(key: '$_prefix$address');
  @override
  Future<void> write(String address, String password) => _storage.write(key: '$_prefix$address', value: password);
  @override
  Future<void> clear(String address) => _storage.delete(key: '$_prefix$address');

  /// Only ours: the database key lives in the same storage.
  @override
  Future<void> clearAll() async {
    for (final String key in (await _storage.readAll()).keys) {
      if (key == _single || key.startsWith(_prefix)) await _storage.delete(key: key);
    }
  }

  @override
  Future<void> adopt(String address) async {
    final String? p = await _storage.read(key: _single);
    if (p == null) return;
    await write(address, p);
    await _storage.delete(key: _single);
  }
}
