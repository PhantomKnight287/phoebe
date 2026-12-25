import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// Money taken other than by UPI or card, such as a bank charge.
class AxisEmailAccountCharged extends AlertEmailParser {
  @override
  String get id => 'email.axis.account_charged.v1';
  @override
  String get sender => axisAlerts;

  @override
  final RegExp pattern = RegExp(
    'We wish to inform you that your A/c no\\. XX(\\d{4}) has been debited with INR $amt on '
    r'(\d{2})-(\d{2})-(\d{4}) (\d{2}):(\d{2}):\d{2} IST by (.+?) ?\. To check your available balance',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(2)!)!,
        occurredAt: exactOrReceived(
          istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!, hour: x.group(6), minute: x.group(7)),
          m.receivedAt,
        ),
        accountLast4: x.group(1),
        instrument: InstrumentHint.bank,
        merchantRaw: x.group(8)!.trim(),
        institution: 'Axis Bank',
      );
}
