import '../../../enums.dart';
import '../../parsed_txn.dart';
import '../../parser.dart';
import '../../raw_message.dart';

/// Axis Bank SMS senders: `JK-AXISBK-S`, `CP-AxisBk`, ... (not `AXISMR`
/// marketing).
final RegExp axisSender = RegExp(r'^[A-Z]{2}-AXISBK\b', caseSensitive: false);

/// Formats taken from the user's own Axis messages (Nov-Dec 2026).
abstract class AxisSmsParser extends TxnParser {
  RegExp get pattern;

  ParsedTxn? build(RegExpMatch x, RawMessage m);

  @override
  bool canHandle(RawMessage m) => m.source == RawSource.sms && axisSender.hasMatch(m.origin.trim());

  @override
  ParsedTxn? parse(RawMessage m) {
    final RegExpMatch? x = pattern.firstMatch(m.body);
    return x == null ? null : build(x, m);
  }
}
