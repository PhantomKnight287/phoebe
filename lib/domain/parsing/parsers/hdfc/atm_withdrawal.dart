import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Withdrawn Rs.5000 From HDFC Bank Card x9473 At +AMRIT VIHAR- DELHI On 2025-08-31:18:28:25 Bal Rs.262613.7 Not You? Call 18002586161/SMS BLOCK DC  9473 to 7308080808"
/// Cash out of the bank account. M5 can turn it into a transfer to Cash.
class HdfcAtmWithdrawal extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.atm_withdrawal.v1';

  @override
  final RegExp pattern = RegExp(
    '^Withdrawn Rs\\.$amt From HDFC Bank Card x(\\d{4}) At (.+?) '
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
        merchantRaw: 'ATM ${x.group(3)!.trim()}',
        availableBalancePaise: parseAmountToken(x.group(9)!),
      );
}
