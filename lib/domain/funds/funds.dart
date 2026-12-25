import '../enums.dart';
import '../time.dart';

/// Money set aside (plan §7A.2). Pure Dart, integer paise.

int fundBalance(Iterable<(FundEntryType, int)> entries) => entries.fold<int>(
      0,
      (int s, (FundEntryType, int) e) => switch (e.$1) {
        FundEntryType.deposit || FundEntryType.transferIn => s + e.$2,
        FundEntryType.withdrawal || FundEntryType.spend || FundEntryType.transferOut => s - e.$2,
      },
    );

/// What to add each month, this one included, to have [target] by the month
/// of [by]. Null without a target and a date; 0 once there.
int? monthlyNeeded({required int balance, required int? target, required int? by, required int now}) {
  if (target == null || by == null) return null;
  final int missing = target - balance;
  if (missing <= 0) return 0;
  final DateTime a = istWall(now), b = istWall(by);
  final int months = (b.year - a.year) * 12 + b.month - a.month + 1;
  if (months <= 1) return missing;
  return ((missing / months) / 100).ceil() * 100;
}
