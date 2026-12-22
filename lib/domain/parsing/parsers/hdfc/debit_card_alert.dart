import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../raw_message.dart';
import 'common.dart';

/// "ALERT:Rs.299.00 spent via HDFC BANK Debit Card xx9473 at GOOGLEPLAY on Dec 21 2026 6:22PM without PIN/OTP.Not you?..."
/// Usually a second alert for a spend that also has a "Spent Rs." message;
/// dedup merges them.
class HdfcDebitCardAlert extends HdfcSmsParser {
  @override
  String get id => 'sms.hdfc.debit_card_alert.v1';

  @override
  final RegExp pattern = RegExp(
    '^ALERT:Rs\\.$amt spent via HDFC BANK Debit Card xx(\\d{4}) at (.+?) '
    r'on ([A-Z][a-z]{2}) (\d{1,2}) (\d{4}) (\d{1,2}):(\d{2})(AM|PM) without PIN/OTP\.',
  );

  @override
  ParsedTxn? build(RegExpMatch x, RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: parseAmountToken(x.group(1)!)!,
        occurredAt: exactOrReceived(
          istFrom(
            month: x.group(4)!,
            day: x.group(5)!,
            year: x.group(6)!,
            hour: x.group(7),
            minute: x.group(8),
            pm: x.group(9) == 'PM',
          ),
          m.receivedAt,
        ),
        accountLast4: x.group(2),
        instrument: InstrumentHint.debitCard,
        merchantRaw: x.group(3)!.trim(),
      );
}
