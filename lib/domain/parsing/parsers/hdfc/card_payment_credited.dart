import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "HDFC Bank Cardmember, Online Payment of Rs.13399 vide Ref# AAAQGSUQ6 was credited to your card ending 3453 On 17/NOV/2026_value Date 17/NOV/2026"
/// "HDFC Bank Cardmember, Payment of Rs 3780 was credited to your card ending 9751 on 17/FEB/2025."
/// Often the posting confirmation of a payment already announced by
/// "PAYMENT OF Rs. ... RECEIVED"; dedup merges them (5-day window).
class HdfcCardPaymentCredited extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.card_payment_credited.v1';

  @override
  final RegExp pattern = RegExp(
    '^HDFC Bank Cardmember, (?:Online )?Payment of Rs\\.? ?$amt(?: vide Ref# (\\S+))? '
    r'was credited to your card ending (\d{4}) [Oo]n (\d{2})/([A-Z]{3})/(\d{4})',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.credit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(4)!, month: x.group(5)!, year: x.group(6)!), m.receivedAt),
        accountLast4: x.group(3),
        instrument: InstrumentHint.creditCard,
        looksLikeCardBillPayment: true,
      );
}
