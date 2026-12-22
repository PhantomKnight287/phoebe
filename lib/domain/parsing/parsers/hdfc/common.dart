import '../../../enums.dart';
import '../../parsed_txn.dart';
import '../../parser.dart';
import '../../raw_message.dart';

/// HDFC Bank SMS senders: `AD-HDFCBK`, `JX-HDFCBK-S`, `VD-HDFCBN-S`, ...
final RegExp hdfcSender = RegExp(r'^[A-Z]{2}-HDFCB[KN]\b', caseSensitive: false);

/// An amount as HDFC writes it: digits, optional Indian commas, ≤2 decimals.
const String amt = r'(\d{1,3}(?:,\d{2,3})+(?:\.\d{1,2})?|\d+(?:\.\d{1,2})?)';

/// One HDFC SMS format matched by one strict, anchored regex. Formats were
/// taken from the user's own messages (Dec 2026); see test/fixtures/.
abstract class HdfcSmsParser extends TxnParser {
  RegExp get pattern;

  ParsedTxn? build(RegExpMatch x, RawMessage m);

  @override
  bool canHandle(RawMessage m) =>
      m.source == RawSource.sms && hdfcSender.hasMatch(m.origin.trim());

  @override
  ParsedTxn? parse(RawMessage m) {
    final RegExpMatch? x = pattern.firstMatch(m.body);
    return x == null ? null : build(x, m);
  }
}
