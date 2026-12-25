import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// "Spent USD 23.6 using Axis Bank Credit Card no. XX6478 ...": a foreign
/// amount, with the limit left in rupees. Seen once (Dec 2026).
class AxisCreditCardSpentForeign extends AxisSmsParser {
  @override
  String get id => 'sms.axis.credit_card_spent_foreign.v1';

  @override
  final RegExp pattern = RegExp(
    '^Spent (?!INR)([A-Z]{3}) $amt\\s+using Axis Bank Credit Card no\\. XX(\\d{4}) '
    r'on (\d{2})-(\d{2})-(\d{2}) (\d{2}):(\d{2}):\d{2} IST at\s+(.+?)\*?\.\s+'
    'Avl limit: INR $amt\\. Not you\\? SMS BLOCK \\d{4} to \\+\\d+\\.\$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: 0,
        foreignCurrency: x.group(1),
        foreignMinor: parseAmountToken(x.group(2)!),
        occurredAt: exactOrReceived(
          istFrom(day: x.group(4)!, month: x.group(5)!, year: x.group(6)!, hour: x.group(7), minute: x.group(8)),
          m.receivedAt,
        ),
        accountLast4: x.group(3),
        instrument: InstrumentHint.creditCard,
        merchantRaw: x.group(9)!.trim(),
        availableLimitPaise: parseAmountToken(x.group(10)!),
      );
}
