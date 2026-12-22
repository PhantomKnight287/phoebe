import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Rs.518.2 spent on HDFC Bank Card x9473 at ZOMATO LIMITED on 2026-07-11:23:53:10 Avl bal: 485016.19.Not You? Call 18002586161 / SMS BLOCK DC 9473 to 7308080808"
class HdfcDebitCardSpentAvl extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.debit_card_spent_avl.v1';

  @override
  final RegExp pattern = RegExp(
    '^Rs\\.$amt spent on HDFC Bank Card x(\\d{4}) at (.+?) '
    r'on (\d{4})-(\d{2})-(\d{2}):(\d{2}):(\d{2}):\d{2} '
    'Avl bal: $amt\\.Not You\\? Call 18002586161 / SMS BLOCK DC \\d{4}',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: exactOrReceived(
          istFrom(year: x.group(4)!, month: x.group(5)!, day: x.group(6)!, hour: x.group(7), minute: x.group(8)),
          m.receivedAt,
        ),
        accountLast4: x.group(2),
        instrument: InstrumentHint.debitCard,
        merchantRaw: x.group(3)!.trim(),
        availableBalancePaise: parseAmountToken(x.group(9)!),
      );
}
