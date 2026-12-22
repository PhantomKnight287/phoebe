import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Credit Alert!\nRs.5000.00 credited to HDFC Bank A/c XX1270 on 22-11-26 from VPA *1313@oksbi (UPI 632616260642)"
class HdfcUpiCredit extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.upi_credit.v1';

  @override
  final RegExp pattern = RegExp(
    '^Credit Alert!\\nRs\\.$amt credited to HDFC Bank A/c (?:xx|XX)(\\d{4}) '
    r'on (\d{2})-(\d{2})-(\d{2}) from VPA (\S+) \(UPI (\d+)\)$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.credit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        merchantRaw: x.group(6),
        vpa: x.group(6),
        refNo: x.group(7),
      );
}
