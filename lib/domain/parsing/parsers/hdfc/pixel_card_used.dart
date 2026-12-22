import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Rs 1291.45 used on HDFC Bank PIXEL Card at PROTON AG* PROTON AG on 19/12/26 10:21.Not You? SMS BLOCKPCC 2809 to 8433642286 or https://..."
/// The card's last 4 appear only in the BLOCKPCC instruction.
class HdfcPixelCardUsed extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.pixel_card_used.v1';

  @override
  final RegExp pattern = RegExp(
    '^Rs $amt used on HDFC Bank PIXEL Card at (.+?) '
    r'on (\d{2})/(\d{2})/(\d{2}) (\d{2}):(\d{2})\.Not You\? SMS BLOCKPCC (\d{4}) to ',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: exactOrReceived(
          istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!, hour: x.group(6), minute: x.group(7)),
          m.receivedAt,
        ),
        accountLast4: x.group(8),
        instrument: InstrumentHint.creditCard,
        merchantRaw: x.group(2)!.trim(),
      );
}
