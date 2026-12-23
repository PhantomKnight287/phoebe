/// Credit limits, for one card or for several sharing a limit (plan §6.2).
/// Pure Dart, integer paise.
class LimitStatus {
  const LimitStatus({required this.available, required this.limit, required this.estimated, required this.used});
  final int? available;
  final int? limit;

  /// [limit] was worked out from messages, not set by the user: show "≈".
  final bool estimated;

  /// 0..1, or null when the limit is unknown.
  final double? used;
}

/// [stated] is the latest available limit a message gave; [debitsSince] and
/// [creditsSince] are what moved on the cards after that message.
LimitStatus limitStatus({
  required int outstanding,
  int? limit,
  int? stated,
  int debitsSince = 0,
  int creditsSince = 0,
}) {
  final int? available =
      stated != null ? stated - debitsSince + creditsSince : (limit == null ? null : limit - outstanding);
  final int? total = limit ?? (available == null ? null : outstanding + available);
  return LimitStatus(
    available: available,
    limit: total,
    estimated: limit == null && total != null,
    used: total == null || total <= 0 ? null : (outstanding / total).clamp(0.0, 1.0),
  );
}

/// A spend whose message stated the available limit after it.
class LimitPoint {
  const LimitPoint({required this.cardId, required this.at, required this.spentPaise, required this.availablePaise});
  final int cardId;
  final int at;
  final int spentPaise;
  final int availablePaise;
}

/// Whether the cards in [points] draw on one limit: somewhere, a spend on
/// one card continues exactly (within a rupee) from the limit the other
/// card's message left.
bool sharesLimit(List<LimitPoint> points) {
  final List<LimitPoint> p = points.toList()..sort((LimitPoint a, LimitPoint b) => a.at.compareTo(b.at));
  for (int i = 1; i < p.length; i++) {
    if (p[i].cardId == p[i - 1].cardId) continue;
    if ((p[i - 1].availablePaise - p[i].spentPaise - p[i].availablePaise).abs() <= 100) return true;
  }
  return false;
}
