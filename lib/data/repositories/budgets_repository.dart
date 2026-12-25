import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import '../db/database.dart';
import '../db/tables.dart';

class MonthlyBudgets {
  const MonthlyBudgets(this.total, this._byCategory, [this._byGroup = const <int, int>{}]);

  /// For everything together.
  final int? total;
  final Map<int, int> _byCategory;
  final Map<int, int> _byGroup;
  int? of(int? categoryId) => _byCategory[categoryId];
  int? ofGroup(int groupId) => _byGroup[groupId];
}

/// Budgets that hold every month (plan §4).
class BudgetsRepository {
  BudgetsRepository(this._db);
  final PhoebeDatabase _db;

  Stream<MonthlyBudgets> watch() => (_db.select(_db.budgets)..where((Budgets b) => b.month.isNull()))
      .watch()
      .map((List<Budget> rows) => MonthlyBudgets(
            rows.where((Budget b) => b.scope == BudgetScope.total).firstOrNull?.amountPaise,
            <int, int>{
              for (final Budget b in rows)
                if (b.scope == BudgetScope.category) b.scopeId: b.amountPaise,
            },
            <int, int>{
              for (final Budget b in rows)
                if (b.scope == BudgetScope.group) b.scopeId: b.amountPaise,
            },
          ));

  /// Sets the budget of [categoryId] or [groupId], or of the whole month when
  /// both are null. A null [paise] removes it.
  Future<void> set(int? categoryId, int? paise, {int? groupId}) => _db.transaction(() async {
        if (paise != null && paise <= 0) throw ArgumentError.value(paise, 'paise', 'must be positive');
        final BudgetScope scope = groupId != null
            ? BudgetScope.group
            : (categoryId == null ? BudgetScope.total : BudgetScope.category);
        final int id = groupId ?? categoryId ?? 0;
        await (_db.delete(_db.budgets)
              ..where((Budgets b) => b.scope.equals(scope.name) & b.scopeId.equals(id) & b.month.isNull()))
            .go();
        if (paise == null) return;
        await _db.into(_db.budgets).insert(BudgetsCompanion.insert(scope: scope, scopeId: id, amountPaise: paise));
      });
}
