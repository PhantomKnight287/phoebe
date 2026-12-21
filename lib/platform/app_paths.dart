import 'package:flutter/services.dart';

/// Talks to `MainActivity` for the app-private files directory. Done with a
/// tiny method channel so we need no path_provider dependency.
class AppPaths {
  static const MethodChannel _channel = MethodChannel('fyi.procrastinator.phoebe/app');

  static Future<String> filesDir() async {
    final String? dir = await _channel.invokeMethod<String>('filesDir');
    if (dir == null) throw StateError('filesDir unavailable');
    return dir;
  }
}

/// Window-level switches that only Kotlin can flip.
class AppWindow {
  static Future<void> setAllowScreenshots(bool allow) async {
    try {
      await AppPaths._channel.invokeMethod<void>('setAllowScreenshots', allow);
    } on MissingPluginException {
      // Tests and desktop runs have no native side.
    }
  }
}
