import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// A bank transfer received (NEFT), with the balance after it.
class HdfcEmailDeposit extends AlertEmailParser {
  @override
  String get id => 'email.hdfc.deposit.v1';
  @override
  String get sender => hdfcAlerts;

  @override
  final RegExp pattern = RegExp(
    'You have received a credit in your HDFC Bank account\\. Details of the transaction: Amount received: INR $amt '
    r'Account: XX(\d{4}) Date: (\d{2})-([A-Z]{3})-(\d{4}) Reference Details: (.+?) '
    'Available Balance: INR $amt ',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.credit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: occurredAt(istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!), m.receivedAt),
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        merchantRaw: x.group(6)!.trim(),
        availableBalancePaise: parseAmountToken(x.group(7)!),
        institution: 'HDFC Bank',
      );
}
