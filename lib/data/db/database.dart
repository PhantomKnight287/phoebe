import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import 'seed.dart';
import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: <Type>[
    Accounts,
    AccountCards,
    RawEvents,
    Categories,
    Merchants,
    MerchantRules,
    Transactions,
    TransactionSources,
    TransferLinks,
    Budgets,
    Groups,
    GroupCategories,
    GroupOverrides,
    Funds,
    FundEntries,
    SyncState,
  ],
)
class PhoebeDatabase extends _$PhoebeDatabase {
  PhoebeDatabase(super.e);

  /// Bump with every schema change and add a step to [_upgradeSteps].
  /// Migrations are additive: never drop or recreate user data.
  @override
  int get schemaVersion => 2;

  /// `from -> to` steps, run in order.
  static final Map<int, Future<void> Function(Migrator, PhoebeDatabase)>
  _upgradeSteps = <int, Future<void> Function(Migrator, PhoebeDatabase)>{
    // v2 (M2): linked card numbers per account.
    2: (Migrator m, PhoebeDatabase db) => m.createTable(db.accountCards),
  };

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      await seedCategoriesIfEmpty();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      for (int v = from + 1; v <= to; v++) {
        final step = _upgradeSteps[v];
        if (step == null) {
          throw StateError('Missing migration step to schema v$v');
        }
        await step(m, this);
      }
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> seedCategoriesIfEmpty() async {
    final int existing = await (selectOnly(categories)
          ..addColumns(<Expression<Object>>[categories.id.count()]))
        .map((TypedResult r) => r.read(categories.id.count()) ?? 0)
        .getSingle();
    if (existing > 0) return;
    await batch((Batch b) {
      int order = 0;
      for (final SeedCategory c in seedCategories) {
        b.insert(
          categories,
          CategoriesCompanion.insert(
            name: c.name,
            icon: c.icon,
            colorToken: c.colorToken,
            countsAsSpend: Value<bool>(c.countsAsSpend),
            sortOrder: Value<int>(order++),
          ),
        );
      }
    });
  }
}
