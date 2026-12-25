import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// Money received over UPI (`UPI/P2A/ref/name/bank/note`).
class AxisEmailUpiCredit extends AlertEmailParser {
  @override
  String get id => 'email.axis.upi_credit.v1';
  @override
  String get sender => axisAlerts;

  @override
  final RegExp pattern = RegExp(
    "Here's the summary of your transaction: Amount Credited: INR $amt Account Number: XX(\\d{4}) "
    r'Date & Time: (\d{2})-(\d{2})-(\d{2}), (\d{2}):(\d{2}):\d{2} IST '
    r'Transaction Info: UPI/P2A/(\d+)/([^/]+)/.*? Feel free to connect with us',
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
        institution: 'Axis Bank',
      );
}
