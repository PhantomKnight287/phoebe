import '../../../enums.dart';
import '../../parsed_txn.dart';
import '../../parser.dart';
import '../../raw_message.dart';

/// PayZapp (HDFC Bank's app) SMS senders: `AD-PAYZAP-S`, `JM-PAYZAP`, ...
/// Used for HDFC PIXEL credit cards. Formats from the user's own messages.
final RegExp payzappSender = RegExp(r'^[A-Z]{2}-PAYZAP\b', caseSensitive: false);

abstract class PayzappSmsParser extends TxnParser {
  RegExp get pattern;

  ParsedTxn? build(RegExpMatch x, RawMessage m);

  @override
  bool canHandle(RawMessage m) => m.source == RawSource.sms && payzappSender.hasMatch(m.origin.trim());

  @override
  ParsedTxn? parse(RawMessage m) {
    final RegExpMatch? x = pattern.firstMatch(m.body);
    return x == null ? null : build(x, m);
  }
}
