import 'package:drift/drift.dart';

import '../inbox/raw_inbox_source.dart';
import 'database.dart';

/// Deletes everything Phoebe stored and starts fresh: every row of every
/// table, then the default categories again. The encryption key, the
/// schema and the phone's own SMS are untouched. The SMS history cursor
/// goes too, so "Import past bank SMS" reads everything again.
Future<void> eraseAllData(PhoebeDatabase db, RawInboxSource inbox) async {
  await db.transaction(() async {
    // Children before parents, so foreign keys never block a delete.
    for (final TableInfo<Table, dynamic> t in <TableInfo<Table, dynamic>>[
      db.fundEntries,
      db.funds,
      db.groupOverrides,
      db.groupCategories,
      db.budgets,
      db.groups,
      db.transferLinks,
      db.transactionSources,
      db.transactions,
      db.merchantRules,
      db.merchants,
      db.owedMarks,
      db.rawEvents,
      db.accountCards,
      db.accounts,
      db.creditLines,
      db.categories,
      db.syncState,
    ]) {
      await db.delete(t).go();
    }
    await db.seedCategoriesIfEmpty();
    await db.seedGroupsIfEmpty();
  });
  // Rewrite the file so deleted rows do not linger in free pages.
  await db.customStatement('VACUUM');
  await inbox.clearAll();
}
