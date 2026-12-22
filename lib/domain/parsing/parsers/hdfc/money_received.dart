import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Money Received - INR 38,000.00 in your HDFC Bank A/c xx1270 on 30-06-25 by A/c linked to mobile no xx0000 (IMPS Ref No. 518125380265) Avl bal: INR 2,39,486.02"
class HdfcMoneyReceived extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.money_received.v1';

  @override
  final RegExp pattern = RegExp(
    '^Money Received - INR $amt in your HDFC Bank A/c (?:xx|XX)(\\d{4}) on (\\d{2})-(\\d{2})-(\\d{2}) '
    r'by A/c linked to mobile no (?:xx|XX)\d{4} \(IMPS Ref No\. (\d+)\) '
    'Avl bal: INR $amt\$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.credit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        merchantRaw: 'IMPS',
        refNo: x.group(6),
        availableBalancePaise: parseAmountToken(x.group(7)!),
      );
}
