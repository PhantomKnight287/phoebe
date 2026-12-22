import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Money Transfer:Rs 28.00 from HDFC Bank A/c **1270 on 02-09-23 to PAYEE NAME UPI: 361187421860 Not you? Call 18002586161"
/// UPI debit format used until early 2024.
class HdfcMoneyTransferOld extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.money_transfer_old.v1';

  @override
  final RegExp pattern = RegExp(
    '^Money Transfer:Rs $amt from HDFC Bank A/c \\*\\*(\\d{4}) on (\\d{2})-(\\d{2})-(\\d{2}) '
    r'to (.+?) UPI: (\d+) Not you\? Call 18002586161$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        merchantRaw: x.group(6)!.trim(),
        refNo: x.group(7),
      );
}
