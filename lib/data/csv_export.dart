import 'dart:convert';
import 'dart:typed_data';

import '../domain/enums.dart';
import '../domain/export/csv.dart';
import '../domain/time.dart';
import 'account_label.dart';
import 'repositories/transactions_repository.dart';

/// The payments from [from] up to, not including, [to] as a CSV file, oldest
/// first. Null for everything.
Future<({Uint8List bytes, int count})> exportCsv(TransactionsRepository txns, {int? from, int? to}) async {
  final List<TxnView> rows = await txns.watch(from: from, to: to).first;
  String two(int n) => n.toString().padLeft(2, '0');
  final List<CsvPayment> out = <CsvPayment>[
    for (final TxnView v in rows.reversed)
      () {
        final DateTime w = istWall(v.txn.occurredAt);
        final bool isOut = v.txn.direction == TxnDirection.debit;
        return CsvPayment(
          date: '${w.year}-${two(w.month)}-${two(w.day)}',
          time: '${two(w.hour)}:${two(w.minute)}',
          payee: v.name,
          category: v.category?.name ?? '',
          account: accountLabel(v.account),
          type: v.txn.kind.name,
          outPaise: isOut ? v.txn.amountPaise : 0,
          inPaise: isOut ? 0 : v.txn.amountPaise,
          spentPaise: v.spendPaise,
          note: v.txn.note,
          // Phoebe's own marks say nothing to anyone else.
          reference: (v.txn.refNo ?? '').startsWith('fee:') ? '' : v.txn.refNo ?? '',
        );
      }(),
  ];
  return (bytes: Uint8List.fromList(utf8.encode(paymentsCsv(out))), count: out.length);
}
