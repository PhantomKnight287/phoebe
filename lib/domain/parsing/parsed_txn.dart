import '../enums.dart';

/// What kind of instrument a message says was used (plan §5.3). `bank`
/// means an account number; `debitCard` a card that draws on a bank account.
enum InstrumentHint { bank, debitCard, creditCard, wallet, unknown }

/// A transaction read out of a message. Amounts are integer paise and
/// times are UTC epoch millis.
class ParsedTxn {
  const ParsedTxn({
    required this.direction,
    required this.amountPaise,
    required this.occurredAt,
    this.accountLast4,
    this.instrument = InstrumentHint.unknown,
    this.merchantRaw,
    this.vpa,
    this.refNo,
    this.looksLikeCardBillPayment = false,
    this.looksLikeRefund = false,
    this.availableBalancePaise,
    this.kind,
    this.category,
    this.note,
    this.institution,
  });

  final TxnDirection direction;
  final int amountPaise;
  final int occurredAt;
  final String? accountLast4;
  final InstrumentHint instrument;
  final String? merchantRaw;
  final String? vpa;

  /// UPI RRN (12 digits), card auth code or similar.
  final String? refNo;
  final bool looksLikeCardBillPayment;
  final bool looksLikeRefund;
  final int? availableBalancePaise;

  /// Set only by sources that already know it (an imported export where the
  /// user classified the row). Null means "decide from the direction".
  final TxnKind? kind;

  /// A Phoebe category name ("Food & Dining"), when the source knows it.
  final String? category;
  final String? note;

  /// Bank name for an account created from this message ("HDFC Bank").
  final String? institution;

  /// The shape fixture files use (`test/fixtures/<parser_id>/NN.json`).
  Map<String, Object?> toJson() => <String, Object?>{
        'direction': direction.name,
        'amountPaise': amountPaise,
        'occurredAt': occurredAt,
        'accountLast4': accountLast4,
        'instrument': instrument.name,
        'merchantRaw': merchantRaw,
        'vpa': vpa,
        'refNo': refNo,
        'looksLikeCardBillPayment': looksLikeCardBillPayment,
        'looksLikeRefund': looksLikeRefund,
        'availableBalancePaise': availableBalancePaise,
        'kind': kind?.name,
        'category': category,
        'note': note,
        'institution': institution,
      };
}
