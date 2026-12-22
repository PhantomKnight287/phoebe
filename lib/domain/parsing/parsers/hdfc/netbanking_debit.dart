import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Amt Deducted!\nRs.3,780.00 from your HDFC Bank A/c XXXX1270 for Money Transfer via HDFC Bank Online Banking.\nNot you?..."
class HdfcNetbankingDebit extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.netbanking_debit.v1';

  @override
  final RegExp pattern = RegExp(
    '^Amt Deducted!\\nRs\\.$amt from your HDFC Bank A/c X+(\\d{4}) for ([^\\n]+?)\\.\\nNot you\\?',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: m.receivedAt,
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        merchantRaw: x.group(3)!.trim(),
      );
}
