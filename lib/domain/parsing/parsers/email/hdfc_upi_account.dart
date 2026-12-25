import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// A UPI payment from the bank account; it gives the payee's full name.
class HdfcEmailUpiAccount extends AlertEmailParser {
  @override
  String get id => 'email.hdfc.upi_account.v1';
  @override
  String get sender => hdfcAlerts;

  @override
  final RegExp pattern = RegExp(
    'Dear Customer, Greetings from HDFC Bank! Rs\\.$amt is debited from your account ending (\\d{4}) '
    r'towards VPA (\S+) \((.+?)\) on (\d{2})-(\d{2})-(\d{2})\. UPI transaction reference no\.: (\d+)\.',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(5)!, month: x.group(6)!, year: x.group(7)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        merchantRaw: x.group(4)!.trim(),
        vpa: shortMask(x.group(3)!),
        refNo: x.group(8),
        institution: 'HDFC Bank',
      );
}
