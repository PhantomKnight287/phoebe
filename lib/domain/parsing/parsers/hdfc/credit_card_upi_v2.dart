import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Txn Rs.80.00\nOn HDFC Bank Card 3453\nAt *2917 ybl \nby UPI 700508473436\nOn 09-12\nNot You?\nCall 18002586161/SMS BLOCK CC 3453 to 7308080808"
/// Like v1, but the payee is a masked id and a handle with a space instead
/// of `@` (seen from Dec 2026).
class HdfcCreditCardUpiV2 extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.credit_card_upi.v2';

  @override
  final RegExp pattern = RegExp(
    '^Txn Rs\\.$amt\\nOn HDFC Bank Card (\\d{4})\\nAt \\*(\\d{4}) ([a-z]+) ?\\nby UPI (\\d+)\\n'
    r'On (\d{2})-(\d{2})\nNot You\?\nCall 18002586161/SMS BLOCK CC \d{4}',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) {
    final int day = int.parse(x.group(6)!);
    final int month = int.parse(x.group(7)!);
    final int year = inferYear(day: day, month: month, receivedAt: m.receivedAt);
    final String vpa = '*${x.group(3)}@${x.group(4)}';
    return ParsedTxn(
      direction: TxnDirection.debit,
      amountPaise: parseAmountToken(x.group(1)!)!,
      occurredAt: occurredAt(istFrom(day: '$day', month: '$month', year: '$year'), m.receivedAt),
      accountLast4: x.group(2),
      instrument: InstrumentHint.creditCard,
      merchantRaw: vpa,
      vpa: vpa,
      refNo: x.group(5),
    );
  }
}
