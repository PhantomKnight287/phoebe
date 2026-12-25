import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// A debit card payment, in the shorter "Transaction Alert" wording.
class HdfcEmailDebitCardUsed extends AlertEmailParser {
  @override
  String get id => 'email.hdfc.debit_card_used.v1';
  @override
  String get sender => hdfcAlerts;

  @override
  final RegExp pattern = RegExp(
    'Thank you for using HDFC Bank Debit Card ending with (\\d{4}) for Rs\\. $amt at '
    r'(.+?) on (\d{2})-(\d{2})-(\d{4}) (\d{2}):(\d{2}):\d{2}\. For more details',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(2)!)!,
        occurredAt: exactOrReceived(
          istFrom(day: x.group(4)!, month: x.group(5)!, year: x.group(6)!, hour: x.group(7), minute: x.group(8)),
          m.receivedAt,
        ),
        accountLast4: x.group(1),
        instrument: InstrumentHint.debitCard,
        merchantRaw: x.group(3)!.trim(),
        institution: 'HDFC Bank',
      );
}
