import 'package:flutter/services.dart';

import '../data/update/app_update.dart';

/// Talks to `update/Updater.kt`.
class AndroidInstaller implements AppInstaller {
  const AndroidInstaller();
  static const MethodChannel _channel = MethodChannel('fyi.procrastinator.phoebe/update');

  @override
  Future<String> version() async => (await _channel.invokeMethod<String>('version'))!;

  @override
  Future<String> download(Uri url, String file, void Function(int bytes) onBytes) async {
    try {
      final int id = (await _channel.invokeMethod<int>('download', <String, String>{'url': '$url', 'file': file}))!;
      while (true) {
        final Map<String, Object?> now = (await _channel.invokeMapMethod<String, Object?>('progress', id))!;
        onBytes(now['bytes']! as int);
        if (now['path'] case final String path) return path;
        if (now['error'] case final String why) throw UpdateException(why);
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
    } on PlatformException catch (e) {
      throw UpdateException(e.message ?? "Couldn't download the update. Try again.");
    }
  }

  @override
  Future<void> discard() => _channel.invokeMethod<void>('discard');

  @override
  Future<bool> install(String path, String sha256) async {
    try {
      return await _channel.invokeMethod<bool>('install', <String, String>{'path': path, 'sha256': sha256}) ?? false;
    } on PlatformException catch (e) {
      throw UpdateException(e.message ?? "Couldn't install the update. Try again.");
    }
  }
}
