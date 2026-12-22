import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Spent Rs.1638 On HDFC Bank Card 9751 At AmazonSellerServices On 2026-08-05:13:53:58.Not You? To Block+Reissue Call 18002586161/SMS BLOCK CC 9751 to 7308080808"
class HdfcCreditCardSpent extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.credit_card_spent.v1';

  @override
  final RegExp pattern = RegExp(
    '^Spent Rs\\.$amt On HDFC Bank Card (\\d{4}) At (.+?) '
    r'On (\d{4})-(\d{2})-(\d{2}):(\d{2}):(\d{2}):\d{2}\.Not You\? To Block\+Reissue Call 18002586161/SMS BLOCK CC \d{4}',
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
