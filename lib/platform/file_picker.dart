import 'package:flutter/services.dart';

/// Lets the user pick a text file (CSV) with Android's own document picker
/// (`MainActivity`, no plugin). Returns the file's text, or null if the user
/// backed out.
abstract class TextFilePicker {
  Future<String?> pickText();
}

class MethodChannelTextFilePicker implements TextFilePicker {
  const MethodChannelTextFilePicker();
  static const MethodChannel _channel = MethodChannel('fyi.procrastinator.phoebe/app');

  @override
  Future<String?> pickText() => _channel.invokeMethod<String>('pickTextFile');
}
