import '../enums.dart';

/// One captured message, as parsers see it. Mirrors a `raw_events` row but
/// has no database types, so parsers stay pure Dart.
class RawMessage {
  const RawMessage({
    required this.source,
    required this.origin,
    required this.receivedAt,
    required this.body,
    this.title = '',
  });

  final RawSource source;

  /// SMS sender id, notification package name or email sender.
  final String origin;

  /// UTC epoch millis. For SMS this is the sent timestamp, so the live
  /// receiver and the historical import agree on it.
  final int receivedAt;
  final String title;
  final String body;
}
