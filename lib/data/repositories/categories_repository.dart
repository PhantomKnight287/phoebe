import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import '../db/database.dart';
import '../db/tables.dart';

/// Seed and user categories (plan §4). Any category can be renamed,
/// recoloured or deleted; deleting one leaves its transactions
/// uncategorised.
class CategoriesRepository {
  CategoriesRepository(this._db);
  final PhoebeDatabase _db;

  Stream<List<Category>> watchAll() => (_db.select(_db.categories)
        ..orderBy(<OrderClauseGenerator<Categories>>[(Categories c) => OrderingTerm.asc(c.sortOrder)]))
      .watch();

  Future<List<Category>> all() => (_db.select(_db.categories)
        ..orderBy(<OrderClauseGenerator<Categories>>[(Categories c) => OrderingTerm.asc(c.sortOrder)]))
      .get();

  static String _tidy(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');

  Future<String> _checkName(String name, {int? except}) async {
    final String n = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (n.isEmpty) throw ArgumentError.value(name, 'name', 'must not be empty');
    for (final Category c in await all()) {
      if (c.id != except && c.name.toLowerCase() == n.toLowerCase()) {
        throw ArgumentError.value(name, 'name', 'a category with this name exists');
      }
    }
    return n;
  }

  Future<int> add({
    required String name,
    required String icon,
    required String colorToken,
    bool countsAsSpend = true,
    String description = '',
    String image = '',
  }) async {
    final String n = await _checkName(name);
    final Expression<int> maxOrder = _db.categories.sortOrder.max();
    final int next =
        ((await (_db.selectOnly(_db.categories)..addColumns(<Expression<Object>>[maxOrder])).getSingle()).read(maxOrder) ?? -1) + 1;
    return _db.into(_db.categories).insert(CategoriesCompanion.insert(
          name: n,
          icon: icon,
          colorToken: colorToken,
          countsAsSpend: Value<bool>(countsAsSpend),
          description: Value<String>(_tidy(description)),
          image: Value<String>(image),
          sortOrder: Value<int>(next),
        ));
  }

  Future<void> update(int id, {String? name, String? icon, String? colorToken, bool? countsAsSpend, String? description, String? image}) async {
    final String? n = name == null ? null : await _checkName(name, except: id);
    await (_db.update(_db.categories)..where((Categories c) => c.id.equals(id))).write(CategoriesCompanion(
      name: n == null ? const Value<String>.absent() : Value<String>(n),
      icon: icon == null ? const Value<String>.absent() : Value<String>(icon),
      colorToken: colorToken == null ? const Value<String>.absent() : Value<String>(colorToken),
      countsAsSpend: countsAsSpend == null ? const Value<bool>.absent() : Value<bool>(countsAsSpend),
      description: description == null ? const Value<String>.absent() : Value<String>(_tidy(description)),
      image: image == null ? const Value<String>.absent() : Value<String>(image),
    ));
  }

  /// Removes a category and everything that points at it; its transactions
  /// and merchants become uncategorised.
  Future<void> delete(int id) => _db.transaction(() async {
        await (_db.update(_db.transactions)..where((Transactions t) => t.categoryId.equals(id)))
            .write(const TransactionsCompanion(categoryId: Value<int?>(null)));
        await (_db.update(_db.merchants)..where((Merchants m) => m.defaultCategoryId.equals(id)))
            .write(const MerchantsCompanion(defaultCategoryId: Value<int?>(null)));
        await (_db.update(_db.categories)..where((Categories c) => c.parentId.equals(id)))
            .write(const CategoriesCompanion(parentId: Value<int?>(null)));
        await (_db.delete(_db.merchantRules)..where((MerchantRules r) => r.categoryId.equals(id))).go();
        await (_db.delete(_db.groupCategories)..where((GroupCategories g) => g.categoryId.equals(id))).go();
        await (_db.delete(_db.budgets)
              ..where((Budgets b) => b.scope.equals(BudgetScope.category.name) & b.scopeId.equals(id)))
            .go();
        await (_db.delete(_db.categories)..where((Categories c) => c.id.equals(id))).go();
      });
}
