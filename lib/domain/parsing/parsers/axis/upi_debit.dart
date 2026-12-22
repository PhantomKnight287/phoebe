import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// "INR 3000.00 debited\nA/c no. XX5943\n20-12-26, 17:40:55\nUPI/P2A/921470543546/PAYEE NAME\nNot you? SMS BLOCKUPI Cust ID to 919951860002\nAxis Bank"
/// Only P2A (to a person's account) has been seen; P2M will need its own sample.
class AxisUpiDebit extends AxisSmsParser {
  @override
  String get id => 'sms.axis.upi_debit.v1';

  @override
  final RegExp pattern = RegExp(
    '^INR $amt debited\\nA/c no\\. XX(\\d{4})\\n(\\d{2})-(\\d{2})-(\\d{2}), (\\d{2}):(\\d{2}):\\d{2}\\n'
    r'UPI/P2A/(\d+)/([^\n]+?)\nNot you\? SMS BLOCKUPI Cust ID to \d+\nAxis Bank$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: exactOrReceived(
          istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!, hour: x.group(6), minute: x.group(7)),
          m.receivedAt,
        ),
        accountLast4: x.group(2),
        instrument: InstrumentHint.bank,
        merchantRaw: x.group(9)!.trim(),
        refNo: x.group(8),
      );
}
