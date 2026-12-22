import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Rs.668 spent on HDFC Bank Card x9751 at Whiz Foods Pvt Ltd    Wes on 2024-05-11:13:56:34.Not U? To Block & Reissue Call 18002586161/SMS BLOCK CC 9751 to 7308080808"
/// The credit-card format used until early 2025.
class HdfcCreditCardSpentOld extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.credit_card_spent_old.v1';

  @override
  final RegExp pattern = RegExp(
    '^Rs\\.$amt spent on HDFC Bank Card x(\\d{4}) at (.+?) '
    r'on (\d{4})-(\d{2})-(\d{2}):(\d{2}):(\d{2}):\d{2}\.Not U\? To Block & Reissue Call 18002586161/SMS BLOCK CC \d{4}',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: exactOrReceived(
          istFrom(year: x.group(4)!, month: x.group(5)!, day: x.group(6)!, hour: x.group(7), minute: x.group(8)),
          m.receivedAt,
        ),
        accountLast4: x.group(2),
        instrument: InstrumentHint.creditCard,
        merchantRaw: x.group(3)!.trim(),
      );
}
