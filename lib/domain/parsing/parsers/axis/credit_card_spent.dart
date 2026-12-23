import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// "Spent INR 1598 \nusing Axis Bank Credit Card no. XX3101 on 13-12-26 13:14:28 IST at \nDistrict Mo. \nAvl limit: INR 53690.35. Not you? SMS BLOCK 3101 to +919951860002."
/// INR only: "Spent USD ..." is left for the debug inbox.
class AxisCreditCardSpent extends AxisSmsParser {
  @override
  String get id => 'sms.axis.credit_card_spent.v1';

  @override
  final RegExp pattern = RegExp(
    '^Spent INR $amt \\nusing Axis Bank Credit Card no\\. XX(\\d{4}) '
    r'on (\d{2})-(\d{2})-(\d{2}) (\d{2}):(\d{2}):\d{2} IST at \n(.+?)\. \n'
    'Avl limit: INR $amt\\. Not you\\? SMS BLOCK \\d{4} to \\+\\d+\\.\$',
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
        instrument: InstrumentHint.creditCard,
        merchantRaw: x.group(8)!.trim(),
        availableLimitPaise: parseAmountToken(x.group(9)!),
      );
}
