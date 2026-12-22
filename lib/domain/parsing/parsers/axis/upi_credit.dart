import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// "INR 25000.00 credited\nA/c no. XX5943\n08-12-26, 13:57:40 IST\nUPI/P2A/111415455822/PAYER NAME/ICIC/webs - Axis Bank"
class AxisUpiCredit extends AxisSmsParser {
  @override
  String get id => 'sms.axis.upi_credit.v1';

  @override
  final RegExp pattern = RegExp(
    '^INR $amt credited\\nA/c no\\. XX(\\d{4})\\n(\\d{2})-(\\d{2})-(\\d{2}), (\\d{2}):(\\d{2}):\\d{2} IST\\n'
    r'UPI/P2A/(\d+)/([^/\n]+)/[^\n]* - Axis Bank$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.credit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: exactOrReceived(
          istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!, hour: x.group(6), minute: x.group(7)),
          m.receivedAt,
        ),
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        merchantRaw: x.group(9)!.trim(),
        refNo: x.group(8),
      );
}
