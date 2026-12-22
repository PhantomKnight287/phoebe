import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// "Payment of INR 14847.53 has been received towards your Axis Bank Credit Card XX6478 on 17-11-26 - Axis Bank"
class AxisCardPaymentReceived extends AxisSmsParser {
  @override
  String get id => 'sms.axis.card_payment_received.v1';

  @override
  final RegExp pattern = RegExp(
    '^Payment of INR $amt has been received towards your Axis Bank Credit Card XX(\\d{4}) '
    r'on (\d{2})-(\d{2})-(\d{2}) - Axis Bank$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.credit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.creditCard,
        looksLikeCardBillPayment: true,
      );
}
