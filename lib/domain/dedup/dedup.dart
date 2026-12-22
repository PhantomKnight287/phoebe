/// Plan §6 step 3: is a new sighting another message about a transaction we
/// already have? The caller only compares candidates on the same account,
/// with the same direction and amount. Pure Dart.
class Sighting {
  const Sighting({
    required this.occurredAt,
    required this.refNo,
    required this.parserIds,
    this.cardBill = false,
  });

  final int occurredAt;
  final String? refNo;

  /// Formats that reported it. A bank sends each format once per
  /// transaction, so a second message in the same format is a new payment.
  final Set<String> parserIds;

  /// A card bill payment credit. HDFC announces these twice, up to days
  /// apart ("PAYMENT ... RECEIVED", then "Payment ... credited").
  final bool cardBill;
}

const int dedupWindowMs = 10 * 60 * 1000;
const int cardBillWindowMs = 5 * 24 * 60 * 60 * 1000;

bool sameTransaction(Sighting a, Sighting b) {
  if (a.refNo != null && b.refNo != null) return a.refNo == b.refNo;
  if (a.parserIds.intersection(b.parserIds).isNotEmpty) return false;
  final int window = a.cardBill && b.cardBill ? cardBillWindowMs : dedupWindowMs;
  return (a.occurredAt - b.occurredAt).abs() <= window;
}
