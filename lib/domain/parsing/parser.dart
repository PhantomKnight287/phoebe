import 'parsed_txn.dart';
import 'raw_message.dart';

/// One message format from one sender (plan §5.3). Never loosen a parser to
/// match a new format: write a new version with its own id and fixtures.
abstract class TxnParser {
  /// `<source>.<sender>.<format>.v<N>`, e.g. `sms.hdfc.upi_debit.v1`.
  String get id;

  /// Cheap check on origin and keywords.
  bool canHandle(RawMessage m);

  /// Null means this parser does not read the message as a transaction.
  ParsedTxn? parse(RawMessage m);
}

final RegExp _parserId =
    RegExp(r'^(sms|notification|email|statement)\.[a-z0-9_]+\.[a-z0-9_]+\.v[1-9]\d*$');

bool isValidParserId(String id) => _parserId.hasMatch(id);
