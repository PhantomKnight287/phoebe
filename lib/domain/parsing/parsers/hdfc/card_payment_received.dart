import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "DEAR HDFCBANK CARDMEMBER, PAYMENT OF Rs. 13399.00 RECEIVED TOWARDS YOUR CREDIT CARD ENDING WITH 3453 ON 17-11-2026.YOUR AVAILABLE LIMIT IS RS. 19874.95"
/// A card bill payment arriving on the card (a transfer, not income).
class HdfcCardPaymentReceived extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.card_payment_received.v1';

  @override
  final RegExp pattern = RegExp(
    '^DEAR HDFCBANK CARDMEMBER, PAYMENT OF Rs\\. $amt RECEIVED TOWARDS YOUR CREDIT CARD ENDING WITH (\\d{4}) '
    'ON (\\d{1,2})-(\\d{1,2})-(\\d{4})\\.YOUR AVAILABLE LIMIT IS RS\\. $amt\$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.credit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.creditCard,
        looksLikeCardBillPayment: true,
        availableLimitPaise: parseAmountToken(x.group(6)!),
      );
}
