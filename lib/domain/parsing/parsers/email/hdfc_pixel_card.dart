import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// "Thank you for using your HDFC Bank Pixel Play Credit Card ending with
/// 2809. We noticed a transaction of Rs. 1285.50 at VERCEL DOMAINS on
/// 11/10/26 at 10:44."
class HdfcEmailPixelCard extends AlertEmailParser {
  @override
  String get id => 'email.hdfc.pixel_card_used.v1';
  @override
  String get sender => pixelAlerts;

  @override
  final RegExp pattern = RegExp(
    r'using your HDFC Bank Pixel(?: Play)? Credit Card ending with (\d{4})\. '
    'We noticed a transaction of Rs\\. $amt at (.+?) '
    r'on (\d{2})/(\d{2})/(\d{2}) at (\d{2}):(\d{2})\. ',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(2)!)!,
        occurredAt: exactOrReceived(
          istFrom(day: x.group(4)!, month: x.group(5)!, year: x.group(6)!, hour: x.group(7), minute: x.group(8)),
          m.receivedAt,
        ),
        accountLast4: x.group(1),
        instrument: InstrumentHint.creditCard,
        merchantRaw: x.group(3)!.trim(),
        institution: 'HDFC Bank',
      );
}

/// "We have received payment of INR 7695.74 on your Pixel Play credit card on
/// 27/09/26 14:25." Names the card only by its product.
class HdfcEmailPixelPayment extends AlertEmailParser {
  @override
  String get id => 'email.hdfc.pixel_payment_received.v1';
  @override
  String get sender => pixelAlerts;

  @override
  final RegExp pattern = RegExp(
    'We have received payment of INR $amt on your (Pixel Play|Pixel) credit card '
    r'on (\d{2})/(\d{2})/(\d{2}) (\d{2}):(\d{2})\.',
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
