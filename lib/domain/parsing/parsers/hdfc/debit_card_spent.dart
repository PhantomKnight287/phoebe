import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Spent Rs.299 From HDFC Bank Card x9473 At GOOGLEPLAY On 2026-12-21:18:22:00 Bal Rs.200223.31 Not You? Call 18002586161/SMS BLOCK DC  9473 to 7308080808"
/// A debit card, so the money leaves the linked bank account.
class HdfcDebitCardSpent extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.debit_card_spent.v1';

  @override
  final RegExp pattern = RegExp(
    '^Spent Rs\\.$amt From HDFC Bank Card x(\\d{4}) At (.+?) '
    r'On (\d{4})-(\d{2})-(\d{2}):(\d{2}):(\d{2}):\d{2} '
    'Bal Rs\\.$amt Not You\\? Call 18002586161/SMS BLOCK DC\\s+\\d{4}',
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
