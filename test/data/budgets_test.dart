import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/budgets_repository.dart';
import 'package:phoebe/data/repositories/categories_repository.dart';

void main() {
  late PhoebeDatabase db;
  late BudgetsRepository repo;
  setUp(() {
    db = PhoebeDatabase(NativeDatabase.memory());
    repo = BudgetsRepository(db);
  });
  tearDown(() => db.close());

  test('one for the month and one per category; setting again replaces; null removes', () async {
    await repo.set(null, 10000);
    await repo.set(3, 500);
    await repo.set(3, 700);
    MonthlyBudgets b = await repo.watch().first;
    expect((b.total, b.of(3), b.of(4)), (10000, 700, null));
    await repo.set(null, null);
    b = await repo.watch().first;
    expect((b.total, b.of(3)), (null, 700));
    expect(() => repo.set(3, 0), throwsArgumentError);
  });
  test('deleting a category takes its budget along', () async {
    await repo.set(3, 500);
    await CategoriesRepository(db).delete(3);
    expect((await repo.watch().first).of(3), isNull);
  });
}
