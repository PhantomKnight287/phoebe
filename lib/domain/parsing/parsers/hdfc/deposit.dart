import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Update! INR 11,868.06 deposited in HDFC Bank A/c XX1270 on 02-NOV-26 for NEFT Cr-....Avl bal INR 2,60,722.85. Cheque deposits in A/C are subject to clearing"
/// Covers NEFT credits, salary and cash deposits.
class HdfcDeposit extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.deposit.v1';

  @override
  final RegExp pattern = RegExp(
    '^Update! INR $amt deposited in HDFC Bank A/c XX(\\d{4}) on (\\d{2})-([A-Z]{3})-(\\d{2}) '
    'for (.+?)\\.Avl bal INR $amt\\. Cheque deposits in A/C are subject to clearing',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.credit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        merchantRaw: x.group(6)!.trim(),
        availableBalancePaise: parseAmountToken(x.group(7)!),
      );
}
