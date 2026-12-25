import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// A credit card payment that is not UPI.
class HdfcEmailCreditCard extends AlertEmailParser {
  @override
  String get id => 'email.hdfc.credit_card.v1';
  @override
  String get sender => hdfcAlerts;

  @override
  final RegExp pattern = RegExp(
    'inform you that Rs\\. $amt has been debited from your HDFC Bank Credit Card ending (\\d{4}) towards '
    r'(.+?) on (\d{2}) ([A-Z][a-z]{2}), (\d{4}) at (\d{2}):(\d{2}):\d{2}\. ',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: exactOrReceived(
          istFrom(day: x.group(4)!, month: x.group(5)!, year: x.group(6)!, hour: x.group(7), minute: x.group(8)),
          m.receivedAt,
        ),
        accountLast4: x.group(2),
        instrument: InstrumentHint.creditCard,
        merchantRaw: x.group(3)!.trim(),
        institution: 'HDFC Bank',
      );
}
