import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Received!\nINR 38,000.00 in HDFC Bank A/c xx1270\nOn 01-12-26\nFor IMPS -SENDER- 633526002402\nAvl bal INR 2,47,180.13"
class HdfcImpsReceived extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.imps_received.v1';

  @override
  final RegExp pattern = RegExp(
    '^Received!\\nINR $amt in HDFC Bank A/c xx(\\d{4})\\nOn (\\d{2})-(\\d{2})-(\\d{2})\\n'
    'For IMPS -(.+?)- (\\d+)\\nAvl bal INR $amt\$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.credit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        merchantRaw: x.group(6)!.trim(),
        refNo: x.group(7),
        availableBalancePaise: parseAmountToken(x.group(8)!),
      );
}
