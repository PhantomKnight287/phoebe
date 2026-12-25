import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../data/email/email_sync.dart';

class SecureMailPassword implements MailPassword {
  const SecureMailPassword();
  static const String _name = 'phoebe_mail_password_v1';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _name);
  @override
  Future<void> write(String password) => _storage.write(key: _name, value: password);
  @override
  Future<void> clear() => _storage.delete(key: _name);
}
