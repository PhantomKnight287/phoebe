import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "UPI LITE Top-up amounting to Rs.4995.50 has been successful. Ref No ..."
/// and the first one, "UPI LITE is successfully enabled for A/C no xx1270
/// with Top-Up of Rs.1000.00 ...". Payments made from UPI Lite send no SMS,
/// so the top-up is the only sign of that spending.
class HdfcUpiLiteTopup extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.upi_lite_topup.v1';

  @override
  final RegExp pattern = RegExp(
    '^UPI LITE (?:Top-up amounting to Rs\\.$amt has been successful\\.\\n'
    '|is successfully enabled\\nfor A/C no xx(\\d{4}) with Top-Up of Rs\\.$amt\\non \\d{2}-\\d{2}-\\d{2}\\n)'
    r'Ref No (\d+)\.?\n- HDFC Bank$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1) ?? x.group(3)!)!,
        occurredAt: m.receivedAt,
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        institution: 'HDFC Bank',
        merchantRaw: 'UPI Lite top-up',
        refNo: x.group(4),
      );
}
