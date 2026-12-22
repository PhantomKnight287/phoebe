import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Used Rs72.00\nOn HDFCBank Card 9751\nAt payee@paytm \nby UPI 409030685230\nOn 30-03\nNot You?\nCall 18002586161/SMS BLOCK CC 9751 to 7308080808"
/// Credit-card UPI format of 2024; the date has no year.
class HdfcCreditCardUpiOld extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.credit_card_upi_old.v1';

  @override
  final RegExp pattern = RegExp(
    '^Used Rs$amt\\nOn HDFCBank Card (\\d{4})\\nAt (\\S+) ?\\nby UPI (\\d+)\\n'
    r'On (\d{2})-(\d{2})\nNot You\?\nCall 18002586161/SMS BLOCK CC \d{4}',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) {
    final int day = int.parse(x.group(5)!);
    final int month = int.parse(x.group(6)!);
    final int year = inferYear(day: day, month: month, receivedAt: m.receivedAt);
    return ParsedTxn(
      direction: TxnDirection.debit,
      amountPaise: parseAmountToken(x.group(1)!)!,
      occurredAt: occurredAt(istFrom(day: '$day', month: '$month', year: '$year'), m.receivedAt),
      accountLast4: x.group(2),
      instrument: InstrumentHint.creditCard,
      merchantRaw: x.group(3),
      vpa: x.group(3),
      refNo: x.group(4),
    );
  }
}
