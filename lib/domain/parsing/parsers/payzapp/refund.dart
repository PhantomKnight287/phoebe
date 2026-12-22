import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// "Refund Successful!Rs 473.10 from  is credited to HDFC Bank Pixel Play credit card xx2809 on 16/07/26 18:58. Click https://... to view limit."
/// The number is sometimes `xxXXXX`; then the product name is used.
class PayzappRefund extends PayzappSmsParser {
  @override
  String get id => 'sms.payzapp.refund.v1';

  @override
  final RegExp pattern = RegExp(
    '^Refund Successful!Rs $amt from (.*?) is credited to HDFC Bank (Pixel Play|Pixel) credit card '
    r'xx(\d{4}|XXXX) on (\d{2})/(\d{2})/(\d{2}) (\d{2}):(\d{2})\. Click \S+ to view limit\.$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) {
    final String from = x.group(2)!.trim();
    final String number = x.group(4)!;
    return ParsedTxn(
      direction: TxnDirection.credit,
      amountPaise: parseAmountToken(x.group(1)!)!,
      occurredAt: exactOrReceived(
        istFrom(day: x.group(5)!, month: x.group(6)!, year: x.group(7)!, hour: x.group(8), minute: x.group(9)),
        m.receivedAt,
      ),
      accountLast4: number == 'XXXX' ? null : number,
      instrument: InstrumentHint.creditCard,
      merchantRaw: from.isEmpty ? null : from,
      looksLikeRefund: true,
      cardProduct: x.group(3),
      institution: 'HDFC Bank',
    );
  }
}
