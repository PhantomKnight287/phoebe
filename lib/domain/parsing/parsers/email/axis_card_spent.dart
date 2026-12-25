import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// A credit card purchase, with the limit left across all Axis cards.
class AxisEmailCardSpent extends AlertEmailParser {
  @override
  String get id => 'email.axis.card_spent.v1';
  @override
  String get sender => axisAlerts;

  @override
  final RegExp pattern = RegExp(
    "Here's the summary of your Axis Bank Credit Card Transaction: Transaction Amount: INR $amt "
    r'Merchant Name: (.+?) Axis Bank Credit Card No\. XX(\d{4}) '
    r'Date & Time: (\d{2})-(\d{2})-(\d{4}), (\d{2}):(\d{2}):\d{2} IST '
    'Available Limit\\*: INR $amt ',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: exactOrReceived(
          istFrom(day: x.group(4)!, month: x.group(5)!, year: x.group(6)!, hour: x.group(7), minute: x.group(8)),
          m.receivedAt,
        ),
        accountLast4: x.group(3),
        instrument: InstrumentHint.creditCard,
        merchantRaw: x.group(2)!.trim(),
        availableLimitPaise: parseAmountToken(x.group(9)!),
        institution: 'Axis Bank',
      );
}
