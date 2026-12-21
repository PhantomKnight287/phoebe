import 'package:local_auth/local_auth.dart';

/// Biometric prompt with device-credential fallback (plan §8.11).
abstract class Authenticator {
  /// True only when the user passed the prompt. Anything else (cancelled,
  /// no lock screen set, hardware error) is false: fail closed.
  Future<bool> authenticate(String reason);
}

class LocalAuthenticator implements Authenticator {
  final LocalAuthentication _auth = LocalAuthentication();

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(localizedReason: reason);
    } on LocalAuthException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
