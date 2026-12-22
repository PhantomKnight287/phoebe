import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// "INR 24561.48 credited to Axis Bank A/c XX5943 on 03-12-26 at 13:04:21 IST. Ref: NEFT/CITIN.../WISE.View bal: https://..."
class AxisAccountCredited extends AxisSmsParser {
  @override
  String get id => 'sms.axis.account_credited.v1';

  @override
  final RegExp pattern = RegExp(
    '^INR $amt credited to Axis Bank A/c XX(\\d{4}) on (\\d{2})-(\\d{2})-(\\d{2}) at (\\d{2}):(\\d{2}):\\d{2} IST\\. '
    r'Ref: (.+?)\.View bal: \S+$',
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
        merchantRaw: x.group(8)!.trim(),
      );
}
