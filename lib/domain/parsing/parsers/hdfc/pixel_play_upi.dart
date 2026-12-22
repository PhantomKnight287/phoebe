import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "A transaction of Rs. 221.00 was made using your HDFC Bank Pixel Play Credit Card at paytm.x@pty via UPI 984392232686 on 25/09/26 at 12:05. Not you? Block your Card: https://... or SMS BLOCKPCC 6366 to 8433642286"
class HdfcPixelPlayUpi extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.pixel_play_upi.v1';

  @override
  final RegExp pattern = RegExp(
    '^A transaction of Rs\\. $amt was made using your HDFC Bank Pixel Play Credit Card at (\\S+) '
    r'via UPI (\d+) on (\d{2})/(\d{2})/(\d{2}) at (\d{2}):(\d{2})\. Not you\? Block your Card: \S+ '
    r'or SMS BLOCKPCC (\d{4}) to ',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: exactOrReceived(
          istFrom(day: x.group(4)!, month: x.group(5)!, year: x.group(6)!, hour: x.group(7), minute: x.group(8)),
          m.receivedAt,
        ),
        accountLast4: x.group(9),
        instrument: InstrumentHint.creditCard,
        merchantRaw: x.group(2),
        vpa: x.group(2),
        refNo: x.group(3),
      );
}
