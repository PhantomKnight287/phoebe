import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "HDFC Bank: Rs. 250.00 credited to a/c XXXXXX1270 on 21-07-23 by a/c linked to VPA payer@bank (UPI Ref No  320234890279)."
/// UPI credit format used until late 2024.
class HdfcUpiCreditOld extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.upi_credit_old.v1';

  @override
  final RegExp pattern = RegExp(
    '^HDFC Bank: Rs\\. $amt credited to a/c X+(\\d{4}) on (\\d{2})-(\\d{2})-(\\d{2}) '
    r'by a/c linked to VPA (\S+) \(UPI Ref No\s+(\d+)\)\.$',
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
