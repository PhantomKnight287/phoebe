import 'package:flutter/services.dart';

class SmsImportResult {
  const SmsImportResult({required this.imported, required this.maxId});
  final int imported;

  /// Highest SMS provider `_id` seen; the next import starts after it.
  final int maxId;
}

/// SMS permission and historical import, implemented in Kotlin
/// (`MainActivity`, `capture/SmsHistory.kt`).
abstract class SmsBridge {
  Future<bool> hasPermission();
  Future<bool> requestPermission();

  /// Queues bank-style SMS with id above [afterId] into the raw inbox.
  Future<SmsImportResult> importHistory({required int afterId});
}

class MethodChannelSmsBridge implements SmsBridge {
  const MethodChannelSmsBridge();
  static const MethodChannel _channel = MethodChannel('fyi.procrastinator.phoebe/sms');

  @override
  Future<bool> hasPermission() async {
    try {
      return await _channel.invokeMethod<bool>('hasPermission') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async =>
      await _channel.invokeMethod<bool>('requestPermission') ?? false;

  @override
  Future<SmsImportResult> importHistory({required int afterId}) async {
    final Map<Object?, Object?>? r =
        await _channel.invokeMethod<Map<Object?, Object?>>('importHistory', <String, Object>{'afterId': afterId});
    return SmsImportResult(
      imported: (r?['imported'] as num?)?.toInt() ?? 0,
      maxId: (r?['maxId'] as num?)?.toInt() ?? afterId,
    );
  }
}
