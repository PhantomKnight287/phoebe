import '../time.dart';

/// How a month stands against its budget. Integer paise.
class BudgetStatus {
  const BudgetStatus({required this.budget, required this.spent, required this.month, required this.now});
  final int budget;
  final int spent;
  final MonthRange month;
  final int now;

  int get left => budget - spent;
  bool get over => left < 0;

  /// 0..1 of the budget used.
  double get fraction => (spent / budget).clamp(0.0, 1.0);

  /// What is left spread over the days to the month's end, today included.
  /// Null once it is over, or when the month is not the current one.
  int? get perDay {
    if (left <= 0 || now < month.start || now >= month.end) return null;
    final int days = (month.end - istStartOfDay(now)) ~/ dayMs;
    return left ~/ days;
  }
}
