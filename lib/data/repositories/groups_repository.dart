import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import '../db/database.dart';
import '../db/tables.dart';
import 'transactions_repository.dart';

/// Every group and what decides its members (plan §7A.1).
class GroupBook {
  const GroupBook(this.groups, this._categories, this._overrides);
  final List<Group> groups;
  final Map<int, Set<int>> _categories;
  final Map<int, Map<int, GroupOverrideMode>> _overrides;

  Group? byId(int id) => groups.where((Group g) => g.id == id).firstOrNull;
  Set<int> categoriesOf(int groupId) => _categories[groupId] ?? const <int>{};
  GroupOverrideMode? overrideOf(int groupId, int txnId) => _overrides[groupId]?[txnId];

  static const Set<TxnKind> _spend = <TxnKind>{TxnKind.expense, TxnKind.fee, TxnKind.refund};

  /// Put in or taken out by hand wins; otherwise its category, or for a trip
  /// its date. Only spending belongs to groups.
  bool contains(Group g, TxnView v) {
    if (!_spend.contains(v.txn.kind)) return false;
    final GroupOverrideMode? byHand = overrideOf(g.id, v.txn.id);
    if (byHand != null) return byHand == GroupOverrideMode.include;
    return byItself(g, v);
  }

  /// Whether [v] belongs without anyone having said so.
  bool byItself(Group g, TxnView v) {
    if (g.kind == GroupKind.event) {
      return g.autoTagActive && v.txn.occurredAt >= (g.startsAt ?? 0) && v.txn.occurredAt < (g.endsAt ?? 0);
    }
    return v.category != null && categoriesOf(g.id).contains(v.category!.id);
  }

  /// Groups overlap, so these never add up to total spending.
  int total(Group g, Iterable<TxnView> all) =>
      all.where((TxnView v) => contains(g, v)).fold<int>(0, (int s, TxnView v) => s + v.spendPaise);
}

class GroupsRepository {
  GroupsRepository(this._db);
  final PhoebeDatabase _db;

  Stream<GroupBook> watch() => _db
          .customSelect(
        'SELECT 1',
        readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.groups, _db.groupCategories, _db.groupOverrides},
      )
          .watch()
          .asyncMap((_) async {
        final Map<int, Set<int>> cats = <int, Set<int>>{};
        for (final GroupCategory c in await _db.select(_db.groupCategories).get()) {
          cats.putIfAbsent(c.groupId, () => <int>{}).add(c.categoryId);
        }
        final Map<int, Map<int, GroupOverrideMode>> over = <int, Map<int, GroupOverrideMode>>{};
        for (final GroupOverride o in await _db.select(_db.groupOverrides).get()) {
          over.putIfAbsent(o.groupId, () => <int, GroupOverrideMode>{})[o.transactionId] = o.mode;
        }
        final List<Group> groups = await (_db.select(_db.groups)
              ..where((Groups g) => g.isArchived.equals(false))
              ..orderBy(<OrderClauseGenerator<Groups>>[
                (Groups g) => OrderingTerm.asc(g.sortOrder),
                (Groups g) => OrderingTerm.asc(g.id),
              ]))
            .get();
        return GroupBook(groups, cats, over);
      });

  /// Adds a group, or changes the one with [id]. A trip ([GroupKind.event])
  /// needs dates ([endsAt] exclusive); with [everything] it holds all
  /// spending between them.
  Future<int> save({
    int? id,
    required String name,
    required String icon,
    required String colorToken,
    GroupKind kind = GroupKind.ongoing,
    Set<int> categoryIds = const <int>{},
    int? startsAt,
    int? endsAt,
    bool everything = false,
  }) =>
      _db.transaction(() async {
        final String n = name.trim().replaceAll(RegExp(r'\s+'), ' ');
        if (n.isEmpty) throw ArgumentError.value(name, 'name', 'Give the group a name');
        final List<Group> all = await _db.select(_db.groups).get();
        if (all.any((Group g) => g.id != id && g.name.toLowerCase() == n.toLowerCase())) {
          throw ArgumentError.value(name, 'name', 'There is already a group called "$n"');
        }
        final bool trip = kind == GroupKind.event;
        if (trip && (startsAt == null || endsAt == null || endsAt <= startsAt)) {
          throw ArgumentError.value(endsAt, 'endsAt', 'The last day must not be before the first');
        }
        final GroupsCompanion row = GroupsCompanion(
          name: Value<String>(n),
          icon: Value<String>(icon),
          colorToken: Value<String>(colorToken),
          kind: Value<GroupKind>(kind),
          startsAt: Value<int?>(trip ? startsAt : null),
          endsAt: Value<int?>(trip ? endsAt : null),
          autoTagActive: Value<bool>(trip && everything),
        );
        final int gid;
        if (id == null) {
          gid = await _db.into(_db.groups).insert(row.copyWith(sortOrder: Value<int>(all.length)));
        } else {
          gid = id;
          await (_db.update(_db.groups)..where((Groups g) => g.id.equals(id))).write(row);
        }
        await (_db.delete(_db.groupCategories)..where((GroupCategories c) => c.groupId.equals(gid))).go();
        for (final int c in trip ? const <int>{} : categoryIds) {
          await _db.into(_db.groupCategories).insert(GroupCategoriesCompanion.insert(groupId: gid, categoryId: c));
        }
        return gid;
      });

  /// Puts a payment in or takes it out by hand; null leaves it to the
  /// group's own rule again.
  Future<void> setOverride(int groupId, int txnId, GroupOverrideMode? mode) async {
    if (mode == null) {
      await (_db.delete(_db.groupOverrides)
            ..where((GroupOverrides o) => o.groupId.equals(groupId) & o.transactionId.equals(txnId)))
          .go();
    } else {
      await _db.into(_db.groupOverrides).insertOnConflictUpdate(
            GroupOverridesCompanion.insert(groupId: groupId, transactionId: txnId, mode: mode),
          );
    }
  }

  /// Removes the group; its payments stay.
  Future<void> delete(int id) => _db.transaction(() async {
        await (_db.delete(_db.groupOverrides)..where((GroupOverrides o) => o.groupId.equals(id))).go();
        await (_db.delete(_db.groupCategories)..where((GroupCategories c) => c.groupId.equals(id))).go();
        await (_db.delete(_db.budgets)
              ..where((Budgets b) => b.scope.equals(BudgetScope.group.name) & b.scopeId.equals(id)))
            .go();
        await (_db.update(_db.funds)..where((Funds f) => f.linkedGroupId.equals(id)))
            .write(const FundsCompanion(linkedGroupId: Value<int?>(null)));
        await (_db.delete(_db.groups)..where((Groups g) => g.id.equals(id))).go();
      });
}
