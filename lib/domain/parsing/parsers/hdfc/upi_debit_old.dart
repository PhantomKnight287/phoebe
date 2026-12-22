import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "HDFC Bank: Rs 6001.00 debited from a/c **1270 on 24-07-23 to VPA amazon@yapl(UPI Ref No 357131361204). Not you? Call on 18002586161 to report"
/// UPI debit format of 2023.
class HdfcUpiDebitOld extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.upi_debit_old.v1';

  @override
  final RegExp pattern = RegExp(
    '^HDFC Bank: Rs $amt debited from a/c \\*\\*(\\d{4}) on (\\d{2})-(\\d{2})-(\\d{2}) '
    r'to VPA (\S+?)\(UPI Ref No (\d+)\)\. Not you\? Call on 18002586161 to report$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        merchantRaw: x.group(6),
        vpa: x.group(6),
        refNo: x.group(7),
      );
}
