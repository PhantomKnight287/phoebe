import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// A UPI payment from the RuPay credit card.
class HdfcEmailUpiCard extends AlertEmailParser {
  @override
  String get id => 'email.hdfc.upi_card.v1';
  @override
  String get sender => hdfcAlerts;

  @override
  final RegExp pattern = RegExp(
    r'^Dear Customer, Greetings from HDFC Bank! .*? using your RuPay Credit Card\. Transaction Details: '
    'Rs\\.$amt has been debited from your RuPay Credit Card \\(ending (\\d{4})\\) '
    r'Paid to (\S+) Date: (\d{2})-(\d{2})-(\d{2}) UPI Transaction Reference Number: (\d+)\b',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(4)!, month: x.group(5)!, year: x.group(6)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.creditCard,
        merchantRaw: shortMask(x.group(3)!),
        vpa: x.group(3)!.contains('@') ? shortMask(x.group(3)!) : null,
        refNo: x.group(7),
        institution: 'HDFC Bank',
      );
}
