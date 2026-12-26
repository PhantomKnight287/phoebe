import 'extract.dart';
import 'parsers/hdfc/common.dart' show amt;
import 'raw_message.dart';

/// A credit card's monthly bill: what was owed when it was made. No money
/// moves, so it is never a transaction.
class CardBill {
  const CardBill({required this.last4, required this.totalPaise, required this.institution, this.dueAt});
  final String last4;
  final int totalPaise;
  final String institution;
  final int? dueAt;

  /// The shape fixture files use.
  Map<String, Object?> toJson() =>
      <String, Object?>{'last4': last4, 'totalPaise': totalPaise, 'institution': institution, 'dueAt': dueAt};
}

/// One bill format from one sender. The same rules as for `TxnParser`: strict,
/// versioned, from real samples. Reads the text with whitespace collapsed.
class BillParser {
  BillParser(this.id, {required this.sender, required this.institution, required String pattern})
      : _pattern = RegExp(pattern);

  final String id;
  final String sender;
  final String institution;

  /// Has the named groups `card`, `total`, `d`, `m` and `y`.
  final RegExp _pattern;

  CardBill? parse(RawMessage m) {
    if (!m.origin.toUpperCase().contains(sender)) return null;
    final RegExpMatch? x = _pattern.firstMatch(m.body.replaceAll(RegExp(r'\s+'), ' ').trim());
    final int? total = x == null ? null : parseAmountToken(x.namedGroup('total')!);
    if (total == null) return null;
    return CardBill(
      last4: x!.namedGroup('card')!,
      totalPaise: total,
      institution: institution,
      dueAt: istFrom(day: x.namedGroup('d')!, month: x.namedGroup('m')!, year: x.namedGroup('y')!),
    );
  }
}

const String _total = '(?<total>$amt)';
const String _due = r'(?<d>\d{2})-(?<m>\d{2})-(?<y>\d{4}|\d{2})';

final List<BillParser> allBillParsers = <BillParser>[
  BillParser('sms.hdfc.card_bill.v1',
      sender: 'HDFCBK',
      institution: 'HDFC Bank',
      pattern: '^HDFC Bank Credit Card XX(?<card>\\d{4}) Statement: Total due: Rs\\.$_total Min\\.due: Rs\\.$amt Pay by $_due View: '),
  BillParser('sms.hdfc.card_bill_old.v1',
      sender: 'HDFCBK',
      institution: 'HDFC Bank',
      pattern: '^HDFC Bank Credit Card XX(?<card>\\d{4}) Statement: Total due amt: Rs\\.$_total Min due amt: Rs\\.$amt Due by:$_due\\. View '),
  BillParser('sms.payzapp.card_bill.v1',
      sender: 'PAYZAP',
      institution: 'HDFC Bank',
      pattern: '^HDFC Bank Pixel Credit Card xx(?<card>\\d{4}) Statement Total Amount Due Rs $_total\\. Min Amount Due Rs $amt\\.? Due By: $_due '),
  // "Dr." only: a bill in the customer's favour says otherwise, unseen so far.
  BillParser('sms.axis.card_bill.v1',
      sender: 'AXISBK',
      institution: 'Axis Bank',
      pattern: '^Your statement for Axis Bank Credit Card no\\. XX(?<card>\\d{4}) is generated\\. Due on: $_due Total amt: INR Dr\\. $_total Min amt due: INR Dr\\. '),
];
