import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// Money received over UPI; it gives the sender's full name.
class HdfcEmailUpiCredit extends AlertEmailParser {
  @override
  String get id => 'email.hdfc.upi_credit.v1';
  @override
  String get sender => hdfcAlerts;

  @override
  final RegExp pattern = RegExp(
    'inform you that Rs\\.$amt has been successfully credited to your HDFC Bank account ending in (\\d{4})\\. '
    r'Transaction Details: a\. Date: (\d{2})-(\d{2})-(\d{2}) b\. Sender: (.+?) \(VPA: (\S+)\) '
    r'c\. UPI Reference No\.: (\d+)\b',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.credit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        merchantRaw: x.group(6)!.trim(),
        vpa: shortMask(x.group(7)!),
        refNo: x.group(8),
        institution: 'HDFC Bank',
      );
}
