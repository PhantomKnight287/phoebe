import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Spent Rs 30.00 On HDFC Bank PIXEL Card at paytmqr...@ptys by UPI 757185803614 on 26/12/24 16:56.Not you? Report at https://... or SMS BLOCK PCC `<last 4 digits>` to 7039000247"
/// HDFC printed the placeholder `<last 4 digits>`, so the card is unknown
/// and the event stays in the debug inbox until accounts can be matched
/// another way.
class HdfcPixelCardSpentUpi extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.pixel_card_spent_upi.v1';

  @override
  final RegExp pattern = RegExp(
    '^Spent Rs $amt On HDFC Bank PIXEL Card at (\\S+) by UPI (\\d+) '
    r'on (\d{2})/(\d{2})/(\d{2}) (\d{2}):(\d{2})\.Not you\? Report at \S+ or SMS BLOCK PCC <last 4 digits> to ',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: exactOrReceived(
          istFrom(day: x.group(4)!, month: x.group(5)!, year: x.group(6)!, hour: x.group(7), minute: x.group(8)),
          m.receivedAt,
        ),
        instrument: InstrumentHint.creditCard,
        merchantRaw: x.group(2),
        vpa: x.group(2),
        refNo: x.group(3),
        cardProduct: 'Pixel',
      );
}
