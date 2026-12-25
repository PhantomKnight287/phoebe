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
    this.availableLimitPaise,
    this.foreignCurrency,
    this.foreignMinor,
    this.kind,
    this.category,
    this.note,
    this.institution,
    this.cardProduct,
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

  /// A credit card's available limit after this transaction.
  final int? availableLimitPaise;

  /// Set when the message gives only a foreign amount ("USD 23.6" is `USD`,
  /// 2360). [amountPaise] is then 0 until the processor works out the rupees.
  final String? foreignCurrency;
  final int? foreignMinor;

  /// This with its rupee amount filled in.
  ParsedTxn inRupees(int paise, {required String note}) => ParsedTxn(
        direction: direction,
        amountPaise: paise,
        occurredAt: occurredAt,
        accountLast4: accountLast4,
        instrument: instrument,
        merchantRaw: merchantRaw,
        vpa: vpa,
        refNo: refNo,
        looksLikeCardBillPayment: looksLikeCardBillPayment,
        looksLikeRefund: looksLikeRefund,
        availableBalancePaise: availableBalancePaise,
        availableLimitPaise: availableLimitPaise,
        foreignCurrency: foreignCurrency,
        foreignMinor: foreignMinor,
        kind: kind,
        category: category,
        note: note,
        institution: institution,
        cardProduct: cardProduct,
      );

  /// Set only by sources that already know it (an imported export where the
  /// user classified the row). Null means "decide from the direction".
  final TxnKind? kind;

  /// A Phoebe category name ("Food & Dining"), when the source knows it.
  final String? category;
  final String? note;

  /// Bank name for an account created from this message ("HDFC Bank").
  final String? institution;

  /// A card's product name when the message gives no number ("Pixel Play").
  /// Resolved against account names.
  final String? cardProduct;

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
        'availableLimitPaise': availableLimitPaise,
        'foreignCurrency': foreignCurrency,
        'foreignMinor': foreignMinor,
        'kind': kind?.name,
        'category': category,
        'note': note,
        'institution': institution,
        'cardProduct': cardProduct,
      };
}

/// Card product names that appear instead of a number, longest first, so
/// "Pixel" never claims a "Pixel Play" card.
const List<String> knownCardProducts = <String>['Pixel Play', 'Pixel'];

/// Whether an account [name] refers to card [product].
bool nameMatchesCardProduct(String name, String product) {
  final String n = name.toLowerCase();
  final String p = product.toLowerCase();
  if (!n.contains(p)) return false;
  for (final String longer in knownCardProducts) {
    final String l = longer.toLowerCase();
    if (l.length > p.length && l.startsWith(p) && n.contains(l)) return false;
  }
  return true;
}
