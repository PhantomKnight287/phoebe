import 'package:flutter/services.dart';

/// A payment app on this phone whose notifications could be read.
class NoteApp {
  const NoteApp({required this.id, required this.name, required this.on});
  final String id;
  final String name;
  final bool on;
}

/// Reading payment apps' notifications (`capture/NoteListener.kt`).
class NoteCapture {
  const NoteCapture();
  static const MethodChannel _channel = MethodChannel('fyi.procrastinator.phoebe/notes');

  /// Whether Android lets Phoebe read notifications at all.
  Future<bool> allowed() async => await _channel.invokeMethod<bool>('allowed') ?? false;

  /// Opens Android's own switch for it.
  Future<void> openSettings() => _channel.invokeMethod<void>('openSettings');

  Future<List<NoteApp>> apps() async => <NoteApp>[
        for (final Object? o in await _channel.invokeMethod<List<Object?>>('apps') ?? const <Object?>[])
          if (o case {'id': final String id, 'name': final String name, 'on': final bool on}) NoteApp(id: id, name: name, on: on),
      ];

  Future<void> set(String id, {required bool on}) =>
      _channel.invokeMethod<void>('set', <String, Object>{'id': id, 'on': on});
}
