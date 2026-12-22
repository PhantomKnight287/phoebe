import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "Alert!You've spent Rs.457.36 On HDFC Bank Debit Card xx9977 At MERCHANT On 2024-01-08:13:23:11 Avl bal: 52855.27 Not you?Call 18002586161"
/// Debit card format of 2023 to early 2024.
class HdfcDebitCardSpentOld extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.debit_card_spent_old.v1';

  @override
  final RegExp pattern = RegExp(
    "^Alert!You've spent Rs\\.$amt On HDFC Bank Debit Card xx(\\d{4}) At (.+?) "
    r'On (\d{4})-(\d{2})-(\d{2}):(\d{2}):(\d{2}):\d{2} '
    'Avl bal: $amt Not you\\?Call 18002586161\$',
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
