import '../enums.dart';
import 'bill.dart';
import 'ignore.dart';
import 'parsed_txn.dart';
import 'parser.dart';
import 'raw_message.dart';

sealed class ParseOutcome {
  const ParseOutcome();
}

class Parsed extends ParseOutcome {
  const Parsed(this.txn, this.parserId);
  final ParsedTxn txn;
  final String parserId;
}

/// A credit card's bill: it moves no money but says what is owed.
class Billed extends ParseOutcome {
  const Billed(this.bill, this.parserId);
  final CardBill bill;
  final String parserId;
}

class Ignored extends ParseOutcome {
  const Ignored(this.reason);

  /// The ignore rule's id, recorded as the raw event's `parser_id`.
  final String reason;
}

/// No parser read the message. It stays visible in the debug inbox.
class Unhandled extends ParseOutcome {
  const Unhandled(this.error);
  final String error;
}

/// Ignore list first, then parsers in priority order; the first parser that
/// returns a transaction wins (plan §5.3). Never throws.
class ParserRegistry {
  ParserRegistry(List<TxnParser> parsers, {List<IgnoreRule>? ignoreRules, List<BillParser>? bills})
      : _parsers = List<TxnParser>.unmodifiable(parsers),
        _bills = bills ?? allBillParsers,
        _ignore = ignoreRules ?? defaultIgnoreRules {
    final Set<String> seen = <String>{};
    for (final TxnParser p in _parsers) {
      if (!isValidParserId(p.id)) throw ArgumentError.value(p.id, 'id', 'not a versioned parser id');
      if (!seen.add(p.id)) throw ArgumentError.value(p.id, 'id', 'duplicate parser id');
    }
  }

  final List<TxnParser> _parsers;
  final List<BillParser> _bills;
  final List<IgnoreRule> _ignore;

  List<String> get parserIds => <String>[for (final TxnParser p in _parsers) p.id];
  List<String> get billParserIds => <String>[for (final BillParser b in _bills) b.id];

  ParseOutcome run(RawMessage original) {
    // Android's SMS store often keeps a trailing newline; parsers anchor at
    // the end of the text, so they see it trimmed. The stored body is kept
    // exactly as captured.
    final RawMessage m = RawMessage(
      source: original.source,
      origin: original.origin,
      receivedAt: original.receivedAt,
      title: original.title.trimRight(),
      body: original.body.trimRight(),
    );
    // Before the ignore list, which drops every other statement notice.
    if (m.source == RawSource.sms || m.source == RawSource.email) {
      for (final BillParser b in _bills) {
        final CardBill? bill = b.parse(m);
        if (bill != null) return Billed(bill, b.id);
      }
    }
    final String? reason = ignoreReason(m, _ignore);
    if (reason != null) return Ignored(reason);

    final List<String> errors = <String>[];
    for (final TxnParser p in _parsers) {
      try {
        if (!p.canHandle(m)) continue;
        final ParsedTxn? t = p.parse(m);
        if (t == null) continue;
        if (t.amountPaise <= 0 && t.foreignCurrency == null) {
          errors.add('${p.id}: amount ${t.amountPaise} is not positive');
          continue;
        }
        return Parsed(t, p.id);
      } catch (e) {
        errors.add('${p.id}: $e');
      }
    }
    return Unhandled(errors.isEmpty ? 'No parser matched' : errors.join('; '));
  }
}
