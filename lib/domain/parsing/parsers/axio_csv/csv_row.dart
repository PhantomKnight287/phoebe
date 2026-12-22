import 'dart:convert';

import '../../../enums.dart';
import '../../extract.dart';
import '../../parsed_txn.dart';
import '../../parser.dart';
import '../../raw_message.dart';
import '../../../import/axio.dart';

/// One row of an Axio expense report (see `domain/import/axio.dart`): the
/// body is the 11 CSV fields as a JSON list. Axio's own expense/income flags
/// and category carry the user's past classification, so they set the kind
/// and category.
class AxioCsvRow extends TxnParser {
  @override
  String get id => 'statement.axio.csv_row.v1';

  @override
  bool canHandle(RawMessage m) => m.source == RawSource.statement && m.origin == axioOrigin;

  static final RegExp _account = RegExp(r'^(\S+)\s+(debit|credit)?\s*(\S+)$', caseSensitive: false);

  /// Axio category -> Phoebe seed category (plan §4). Unmapped: none.
  static const Map<String, String> _categories = <String, String>{
    'ENTERTAINMENT': 'Entertainment',
    'FOOD & DRINKS': 'Food & Dining',
    'SHOPPING': 'Shopping',
    'TRAVEL': 'Transport',
    'PARKING': 'Transport',
    'FUEL': 'Fuel',
    'GROCERIES': 'Groceries',
    'HEALTH': 'Health',
    'INVESTMENT': 'Investments',
    'TRANSFER': 'Transfers',
    'ACCOUNT TRANSFER': 'Transfers',
    'BILL PAYMENT': 'Transfers',
    'SALARY': 'Income',
    'BANK DEPOSIT': 'Income',
    'OTHER': 'Other',
  };

  static const Map<String, String> _banks = <String, String>{'HDFC': 'HDFC Bank', 'AXIS': 'Axis Bank'};

  @override
  ParsedTxn? parse(RawMessage m) {
    final List<String> f = (jsonDecode(m.body) as List<dynamic>).cast<String>();
    if (f.length != axioHeader.length) return null;
    final String place = f[2].trim();
    final int? paise = parseAmountToken(f[3].trim());
    final String drcr = f[4].trim().toUpperCase();
    if (paise == null || (drcr != 'DR' && drcr != 'CR')) return null;
    final RegExpMatch? acc = _account.firstMatch(f[5].trim());
    if (acc == null) return null;
    final String bank = acc.group(1)!.toUpperCase();
    final String? cardKind = acc.group(2)?.toLowerCase();
    final String number = acc.group(3)!;
    final String cat = f[8].trim().toUpperCase();
    final bool debit = drcr == 'DR';
    final bool flagYes = (debit ? f[6] : f[7]).trim() == 'Yes';

    final TxnKind kind = debit
        ? (flagYes ? TxnKind.expense : TxnKind.transfer)
        : (flagYes ? TxnKind.income : (cat == 'REFUND' ? TxnKind.refund : TxnKind.transfer));
    final String note = f[10].trim();

    return ParsedTxn(
      direction: debit ? TxnDirection.debit : TxnDirection.credit,
      amountPaise: paise,
      occurredAt: m.receivedAt,
      // Axio writes XXXX (or a short number) when it does not know the
      // account; such rows stay unresolved rather than guess.
      accountLast4: RegExp(r'^\d{4}$').hasMatch(number) ? number : null,
      instrument: switch (cardKind) {
        'debit' => InstrumentHint.debitCard,
        'credit' => InstrumentHint.creditCard,
        _ => InstrumentHint.bank,
      },
      merchantRaw: place.isEmpty ? null : place,
      looksLikeCardBillPayment: !debit && cat == 'BILL PAYMENT',
      looksLikeRefund: !debit && cat == 'REFUND',
      kind: kind,
      category: _categories[cat],
      note: note.isEmpty || note.startsWith("'") ? null : note,
      institution: _banks[bank] ?? acc.group(1),
    );
  }
}
