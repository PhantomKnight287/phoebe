import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// A UPI payment to a bank account number, which the bank hides.
class HdfcEmailUpiToAccount extends AlertEmailParser {
  @override
  String get id => 'email.hdfc.upi_to_account.v1';
  @override
  String get sender => hdfcAlerts;

  @override
  final RegExp pattern = RegExp(
    '^Dear Customer, Rs\\.$amt has been debited from account (\\d{4}) to account \\S+ '
    r'on (\d{2})-(\d{2})-(\d{2})\. ?Your UPI transaction reference number is (\d+)\.',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        refNo: x.group(6),
        institution: 'HDFC Bank',
      );
}
