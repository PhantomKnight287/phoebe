import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Sent Rs.20.00\nFrom HDFC Bank A/C *1270\nTo NAME \nOn 22/12/26\nRef 730881913566\nNot You?..."
/// (2025 messages write `x1270` instead of `*1270`).
class HdfcUpiSent extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.upi_sent.v1';

  @override
  final RegExp pattern = RegExp(
    '^Sent Rs\\.$amt\\nFrom HDFC Bank A/C [*x](\\d{4})\\nTo ([^\\n]+?) ?\\n'
    r'On (\d{2})/(\d{2})/(\d{2})\nRef (\d+)\nNot You\?',
  );

  static final RegExp _cardBill = RegExp(r'CREDIT CARD|DIGITAL CREDIT|^CRED\b', caseSensitive: false);

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) {
    final String to = x.group(3)!.trim();
    return ParsedTxn(
      direction: TxnDirection.debit,
      amountPaise: parseAmountToken(x.group(1)!)!,
      occurredAt: occurredAt(istFrom(day: x.group(4)!, month: x.group(5)!, year: x.group(6)!), m.receivedAt),
      accountLast4: x.group(2),
      instrument: InstrumentHint.bank,
      merchantRaw: to,
      refNo: x.group(7),
      looksLikeCardBillPayment: _cardBill.hasMatch(to),
    );
  }
}
