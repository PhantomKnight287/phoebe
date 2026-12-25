import 'package:drift/drift.dart';

import '../../domain/money.dart';
import '../db/database.dart';
import '../db/tables.dart';
import 'fx_rates.dart';

final RegExp _estimate = RegExp(r'^([A-Z]{3}) (\d+)\.(\d{2}), rupees estimated$');

/// Gives foreign payments whose rupees were only estimated that day's market
/// rate. Goes online only if there is such a payment, and never while the
/// database is locked. Offline, they wait for the next run.
Future<void> repriceEstimates(PhoebeDatabase db, MarketRate rate) async {
  final List<Txn> open = await (db.select(db.transactions)
        ..where((Transactions t) => t.note.like('%, rupees estimated') & t.userEdited.equals(false)))
      .get();
  for (final Txn t in open) {
    final RegExpMatch? m = _estimate.firstMatch(t.note);
    if (m == null) continue;
    final int minor = int.parse(m[2]!) * 100 + int.parse(m[3]!);
    final int? paise = await rate(m[1]!, t.occurredAt);
    if (paise == null) return;
    await (db.update(db.transactions)..where((Transactions x) => x.id.equals(t.id) & x.note.equals(t.note))).write(
      TransactionsCompanion(
        amountPaise: Value<int>((minor * paise / 100).round()),
        note: Value<String>('${m[1]} ${m[2]}.${m[3]} at ${formatRupees(paise, forcePaise: true)}, market rate'),
      ),
    );
  }
}
