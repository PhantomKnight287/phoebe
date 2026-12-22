import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// "Dear Customer,\nPayment of Rs 3488.71 received towards HDFC Bank Pixel Play Credit Card on 19/11/26 16:12.\nClick https://... to view limit."
/// Names the card product but no number: resolved by account name.
class PayzappCardPaymentReceived extends PayzappSmsParser {
  @override
  String get id => 'sms.payzapp.card_payment_received.v1';

  @override
  final RegExp pattern = RegExp(
    '^Dear Customer,\\nPayment of Rs $amt received towards HDFC Bank (Pixel Play|Pixel) Credit Card '
    r'on (\d{2})/(\d{2})/(\d{2}) (\d{2}):(\d{2})\.\nClick \S+ to view limit\.$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.credit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: exactOrReceived(
          istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!, hour: x.group(6), minute: x.group(7)),
          m.receivedAt,
        ),
        instrument: InstrumentHint.creditCard,
        looksLikeCardBillPayment: true,
        cardProduct: x.group(2),
        institution: 'HDFC Bank',
      );
}
