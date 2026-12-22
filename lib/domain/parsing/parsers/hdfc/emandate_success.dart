import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "AutoPay (E-mandate) Success!\nFor Google Play\nTxn Amt:INR299.00\nDt:21/12/2026\nVia:HDFC Bank DC 9473\n..."
/// Paired with a debit card "Spent" alert; dedup merges them.
class HdfcEmandateSuccess extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.emandate_success.v1';

  @override
  final RegExp pattern = RegExp(
    '^AutoPay \\(E-mandate\\) Success!\\nFor ([^\\n]+?) ?\\nTxn Amt:INR$amt\\n'
    r'Dt:(\d{2})/(\d{2})/(\d{4})\nVia:HDFC Bank DC (\d{4})\n',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(2)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!), m.receivedAt),
        accountLast4: x.group(6),
        instrument: InstrumentHint.debitCard,
        merchantRaw: x.group(1)!.trim(),
      );
}
