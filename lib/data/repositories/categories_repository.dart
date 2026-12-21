import 'package:drift/drift.dart';

import '../db/database.dart';
import '../db/tables.dart';

class CategoriesRepository {
  CategoriesRepository(this._db);
  final PhoebeDatabase _db;

  Stream<List<Category>> watchAll() => (_db.select(_db.categories)
        ..orderBy(<OrderClauseGenerator<Categories>>[(Categories c) => OrderingTerm.asc(c.sortOrder)]))
      .watch();

  Future<List<Category>> all() => (_db.select(_db.categories)
        ..orderBy(<OrderClauseGenerator<Categories>>[(Categories c) => OrderingTerm.asc(c.sortOrder)]))
      .get();
}
