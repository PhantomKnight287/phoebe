import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Amt Sent Rs.52.00\nFrom HDFC Bank A/C *1270\nTo PAYEE NAME\nOn 14-02\nRef 404559292180\nNot You? Call 18002586161/SMS BLOCK UPI to 7308080808"
/// UPI debit format of 2024; the date has no year.
class HdfcAmtSent extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.amt_sent.v1';

  @override
  final RegExp pattern = RegExp(
    '^Amt Sent Rs\\.$amt\\nFrom HDFC Bank A/C \\*(\\d{4})\\nTo ([^\\n]+?) ?\\n'
    r'On (\d{2})-(\d{2})\nRef (\d+)\nNot You\? Call 18002586161/SMS BLOCK UPI to \d+$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) {
    final int day = int.parse(x.group(4)!);
    final int month = int.parse(x.group(5)!);
    final int year = inferYear(day: day, month: month, receivedAt: m.receivedAt);
    final String to = x.group(3)!.trim();
    return ParsedTxn(
      direction: TxnDirection.debit,
      amountPaise: parseAmountToken(x.group(1)!)!,
      occurredAt: occurredAt(istFrom(day: '$day', month: '$month', year: '$year'), m.receivedAt),
      accountLast4: x.group(2),
      instrument: InstrumentHint.bank,
      merchantRaw: to,
      refNo: x.group(6),
      looksLikeCardBillPayment: RegExp(r'CREDIT CARD|DIGITAL CREDIT|^CRED\b', caseSensitive: false).hasMatch(to),
    );
  }
}
