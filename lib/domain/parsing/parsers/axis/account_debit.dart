import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// "Debit INR 236.00\nAxis Bank A/c XX5943\n26-11-26 19:51:51\nDr Card Charges GST ISSUE \nWhatsApp BAL to 917036165000\nQuery? Call 18001035577"
class AxisAccountDebit extends AxisSmsParser {
  @override
  String get id => 'sms.axis.account_debit.v1';

  @override
  final RegExp pattern = RegExp(
    '^Debit INR $amt\\nAxis Bank A/c XX(\\d{4})\\n(\\d{2})-(\\d{2})-(\\d{2}) (\\d{2}):(\\d{2}):\\d{2}\\n'
    r'([^\n]+?) ?\nWhatsApp BAL to \d+\nQuery\? Call \d+$',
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
        merchantRaw: x.group(8)!.trim(),
      );
}
