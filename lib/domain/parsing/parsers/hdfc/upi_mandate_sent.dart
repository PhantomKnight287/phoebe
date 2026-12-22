import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "UPI Mandate:\nSent Rs.2000.00\nfrom HDFC Bank A/c 1270\nTo INDmoney\n16/12/26\nRef 111490245354\nNot You?..."
class HdfcUpiMandateSent extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.upi_mandate_sent.v1';

  @override
  final RegExp pattern = RegExp(
    '^UPI Mandate:\\nSent Rs\\.$amt\\nfrom HDFC Bank A/c (\\d{4})\\nTo ([^\\n]+?) ?\\n'
    r'(\d{2})/(\d{2})/(\d{2})\nRef (\d+)\nNot You\?',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(4)!, month: x.group(5)!, year: x.group(6)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        merchantRaw: x.group(3)!.trim(),
        refNo: x.group(7),
      );
}
