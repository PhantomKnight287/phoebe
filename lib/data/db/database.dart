import 'package:drift/drift.dart';

import '../../domain/brands.dart';
import '../../domain/enums.dart';
import 'seed.dart';
import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: <Type>[
    CreditLines,
    Accounts,
    AccountCards,
    RawEvents,
    OwedMarks,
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
  int get schemaVersion => 14;

  /// `from -> to` steps, run in order.
  static final Map<int, Future<void> Function(Migrator, PhoebeDatabase)>
  _upgradeSteps = <int, Future<void> Function(Migrator, PhoebeDatabase)>{
    // v2 (M2): linked card numbers per account.
    2: (Migrator m, PhoebeDatabase db) => m.createTable(db.accountCards),
    // v14: money an account has to keep. A build of this branch called it v12,
    // so a phone that ran that one never got the real v12.
    14: (Migrator m, PhoebeDatabase db) async {
      await db._addColumn(m, db.accounts, db.accounts.reservePaise);
      await db._addColumn(m, db.categories, db.categories.description);
      await db._addColumn(m, db.categories, db.categories.image);
    },
    // v13: a category can have a picture.
    13: (Migrator m, PhoebeDatabase db) => db._addColumn(m, db.categories, db.categories.image),
    // v12: a category can say what belongs in it.
    12: (Migrator m, PhoebeDatabase db) => db._addColumn(m, db.categories, db.categories.description),
    // v11: bills, and when a credit limit was last known to be right.
    11: (Migrator m, PhoebeDatabase db) async {
      await m.createTable(db.owedMarks);
      await db._addColumn(m, db.accounts, db.accounts.limitAt);
      await db._addColumn(m, db.creditLines, db.creditLines.limitAt);
    },
    // v10: months a payment counts in, and images chosen for vendors.
    10: (Migrator m, PhoebeDatabase db) async {
      await db._addColumn(m, db.transactions, db.transactions.countsFrom);
      await db._addColumn(m, db.transactions, db.transactions.countsMonths);
      await db._addColumn(m, db.merchants, db.merchants.logo);
    },
    // v9: whose rails a card runs on.
    // Shared limits get a name of their own; until now they held a card's.
    9: (Migrator m, PhoebeDatabase db) async {
      await db._addColumn(m, db.accounts, db.accounts.network);
      await db.customStatement("UPDATE credit_lines SET name = ''");
    },
    // v8 (M7A): balances stated by the bank, and when a fund was linked.
    8: (Migrator m, PhoebeDatabase db) async {
      await db._addColumn(m, db.transactions, db.transactions.availableBalancePaise);
      await db._addColumn(m, db.funds, db.funds.linkedAt);
    },
    // v7 (M7A): the two example groups.
    7: (Migrator m, PhoebeDatabase db) => db.seedGroupsIfEmpty(),
    // v6: a payee's key no longer includes the bank's mask star.
    6: (Migrator m, PhoebeDatabase db) async {
      await db.customStatement("UPDATE merchant_rules SET pattern = ltrim(pattern, '*') WHERE match_type = 'vpa'");
      await db.customStatement("UPDATE OR IGNORE merchants SET normalized_key = ltrim(normalized_key, '*')");
      // Earlier versions stored the raw text here, not a name the user gave.
      await db.customStatement("UPDATE merchants SET display_name = ''");
    },
    // v5: the user counts investments as spending.
    5: (Migrator m, PhoebeDatabase db) =>
        db.customStatement("UPDATE categories SET counts_as_spend = 1 WHERE seed_key = 'Investments'"),
    // v4: the kind decides whether something is a transfer, not the category.
    4: (Migrator m, PhoebeDatabase db) =>
        db.customStatement("UPDATE categories SET counts_as_spend = 1 WHERE seed_key = 'Transfers'"),
    // v3 (M5): shared credit limits, available limit, rename-safe seeds.
    3: (Migrator m, PhoebeDatabase db) async {
      await m.createTable(db.creditLines);
      await db._addColumn(m, db.accounts, db.accounts.creditLineId);
      await db._addColumn(m, db.transactions, db.transactions.availableLimitPaise);
      await db._addColumn(m, db.categories, db.categories.seedKey);
      for (final SeedCategory c in seedCategories) {
        await db.customStatement('UPDATE categories SET seed_key = name WHERE name = ?', <Object>[c.name]);
      }
    },
  };

  /// Adds a column unless it is there already: the phone may kill the app
  /// halfway through an upgrade, and the step then runs again from the top.
  Future<void> _addColumn(Migrator m, TableInfo<Table, dynamic> table, GeneratedColumn<Object> column) async {
    final List<QueryRow> have = await customSelect('PRAGMA table_info(${table.actualTableName})').get();
    if (have.any((QueryRow r) => r.read<String>('name') == column.name)) return;
    await m.addColumn(table, column);
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      await seedCategoriesIfEmpty();
      await seedGroupsIfEmpty();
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

  /// House and Travel, to start from (plan M7A). Both can be changed or
  /// deleted.
  Future<void> seedGroupsIfEmpty() async {
    if ((await select(groups).get()).isNotEmpty) return;
    // In plain SQL: an upgrade runs this before later columns exist.
    final Map<String?, int> byKey = <String?, int>{
      for (final QueryRow r in await customSelect('SELECT id, seed_key FROM categories').get())
        r.readNullable<String>('seed_key'): r.read<int>('id'),
    };
    for (final (String name, String icon, String colour, List<String> cats) in <(String, String, String, List<String>)>[
      ('House', 'house', 'sand', <String>['Rent', 'Electricity', 'Gas (piped)', 'Water', 'Mobile & Internet']),
      ('Travel', 'plane', 'teal', <String>['Travel']),
    ]) {
      final int id = await into(groups)
          .insert(GroupsCompanion.insert(name: name, icon: icon, colorToken: colour, kind: GroupKind.ongoing));
      for (final String c in cats) {
        if (byKey[c] != null) {
          await into(groupCategories).insert(GroupCategoriesCompanion.insert(groupId: id, categoryId: byKey[c]!));
        }
      }
    }
  }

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
            seedKey: Value<String?>(c.name),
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
