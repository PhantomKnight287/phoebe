import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// A credit card purchase in another currency; the limit left is in rupees.
class AxisEmailCardSpentForeign extends AlertEmailParser {
  @override
  String get id => 'email.axis.card_spent_foreign.v1';
  @override
  String get sender => axisAlerts;

  @override
  final RegExp pattern = RegExp(
    "Here's the summary of your Axis Bank Credit Card Transaction: Transaction Amount: (?!INR)([A-Z]{3}) $amt "
    r'Merchant Name: (.+?)\*? Axis Bank Credit Card No\. XX(\d{4}) '
    r'Date & Time: (\d{2})-(\d{2})-(\d{4}), (\d{2}):(\d{2}):\d{2} IST '
    'Available Limit\\*: INR $amt ',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: 0,
        foreignCurrency: x.group(1),
        foreignMinor: parseAmountToken(x.group(2)!),
        occurredAt: exactOrReceived(
          istFrom(day: x.group(5)!, month: x.group(6)!, year: x.group(7)!, hour: x.group(8), minute: x.group(9)),
          m.receivedAt,
        ),
        accountLast4: x.group(4),
        instrument: InstrumentHint.creditCard,
        merchantRaw: x.group(3)!.trim(),
        availableLimitPaise: parseAmountToken(x.group(10)!),
        institution: 'Axis Bank',
      );
}
