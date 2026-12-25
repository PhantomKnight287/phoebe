import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/budget/budget.dart';
import 'package:phoebe/domain/time.dart';

void main() {
  const MonthRange dec = MonthRange(2026, 12);
  final int christmas = fromIst(2026, 12, 25, 10);

  test('what is left, and what that allows per day until the month ends', () {
    final BudgetStatus b = BudgetStatus(budget: 10000000, spent: 8600000, month: dec, now: christmas);
    expect((b.left, b.over, b.fraction), (1400000, false, 0.86));
    expect(b.perDay, 200000, reason: '7 days: 25 to 31');
  });
  test('over budget there is nothing per day', () {
    final BudgetStatus b = BudgetStatus(budget: 100, spent: 150, month: dec, now: christmas);
    expect((b.left, b.over, b.fraction, b.perDay), (-50, true, 1.0, null));
  });
  test('a finished month has no per day either', () {
    expect(BudgetStatus(budget: 100, spent: 50, month: const MonthRange(2026, 11), now: christmas).perDay, isNull);
  });
  test('more refunds than spending is an empty bar', () {
    expect(BudgetStatus(budget: 100, spent: -20, month: dec, now: christmas).fraction, 0);
  });
}
