import '../../parsed_txn.dart';
import '../../parser.dart';
import '../../raw_message.dart';
import '../../../enums.dart';

/// One bank alert email format. The text arrives through `alertText`; its
/// line breaks depend on the mail's HTML, so patterns see single spaces.
/// Formats come from the user's own emails (Nov-Dec 2026).
abstract class AlertEmailParser extends TxnParser {
  String get sender;
  RegExp get pattern;
  ParsedTxn? build(RegExpMatch x, RawMessage m);

  @override
  bool canHandle(RawMessage m) => m.source == RawSource.email && m.origin.trim().toLowerCase() == sender;

  @override
  ParsedTxn? parse(RawMessage m) {
    final RegExpMatch? x = pattern.firstMatch(m.body.replaceAll(RegExp(r'\s+'), ' '));
    return x == null ? null : build(x, m);
  }
}

const String hdfcAlerts = 'alerts@hdfcbank.bank.in';
/// HDFC's Pixel cards write from the bank's older domain.
const String pixelAlerts = 'alerts@hdfcbank.net';
const String axisAlerts = 'alerts@axis.bank.in';

/// "************5325@hdfcbank" the way HDFC's SMS writes it: "*5325@hdfcbank".
String shortMask(String vpa) => vpa.replaceFirst(RegExp(r'^\*+'), '*');
