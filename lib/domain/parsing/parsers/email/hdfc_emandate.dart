import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// An automatic payment (e-mandate) from the debit card.
class HdfcEmailEmandate extends AlertEmailParser {
  @override
  String get id => 'email.hdfc.emandate.v1';
  @override
  String get sender => hdfcAlerts;

  @override
  final RegExp pattern = RegExp(
    r'Dear Customer, Greetings from HDFC Bank! Your (.+?) bill, set up through E-mandate \(Auto payment\), '
    r'has been successfully paid using your HDFC Bank Debit Card ending (\d{4})\. Transaction Details: '
    'Amount: INR $amt Date: (\\d{2})/(\\d{2})/(\\d{4}) ',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(3)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(4)!, month: x.group(5)!, year: x.group(6)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.debitCard,
        merchantRaw: x.group(1)!.trim(),
        institution: 'HDFC Bank',
      );
}
