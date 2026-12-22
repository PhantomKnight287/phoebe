import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import '../hdfc/common.dart' show amt;
import 'common.dart';

/// "Rs 87.43 spent on HDFC Bank Card 2809 at RAILWAY on 28/02/25 23:08.Not U? Report at https://... or SMS BLOCK_PCC 2809 to 7039000247"
/// (2026 messages may drop the number after "Card" and write BLOCKPCC.)
class PayzappCardSpent extends PayzappSmsParser {
  @override
  String get id => 'sms.payzapp.card_spent.v1';

  @override
  final RegExp pattern = RegExp(
    '^Rs $amt spent on HDFC Bank Card (?:\\d{4} )?at (.+?) '
    r'on (\d{2})/(\d{2})/(\d{2}) (\d{2}):(\d{2})\.Not U\? Report at \S+ or SMS BLOCK_?PCC (\d{4}) to \d+$',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: exactOrReceived(
          istFrom(day: x.group(3)!, month: x.group(4)!, year: x.group(5)!, hour: x.group(6), minute: x.group(7)),
          m.receivedAt,
        ),
        accountLast4: x.group(8),
        instrument: InstrumentHint.creditCard,
        merchantRaw: x.group(2)!.trim(),
        institution: 'HDFC Bank',
      );
}
