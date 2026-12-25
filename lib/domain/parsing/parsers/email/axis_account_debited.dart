import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// A UPI payment to a person from the bank account (`UPI/P2A/ref/name`).
class AxisEmailAccountDebited extends AlertEmailParser {
  @override
  String get id => 'email.axis.account_debited.v1';
  @override
  String get sender => axisAlerts;

  @override
  final RegExp pattern = RegExp(
    "Here's the summary of your transaction: Amount Debited: INR $amt Account Number: XX(\\d{4}) "
    r'Date & Time: (\d{2})-(\d{2})-(\d{2}), (\d{2}):(\d{2}):\d{2} IST '
    r'Transaction Info: UPI/P2A/(\d+)/(.+?) If this transaction was not initiated by you:',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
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
