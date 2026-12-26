/// What a recharge costs: a percentage, never more than a cap, plus GST.
/// So it is a share of small recharges and a fixed amount for larger ones.
class RechargeFee {
  const RechargeFee({required this.basisPoints, required this.capPaise, required this.gstPercent});

  /// One Pune card, from HDFC Bank's and Pune Metro's fee pages (2026-12-26).
  static const RechargeFee onePune = RechargeFee(basisPoints: 180, capPaise: 1200, gstPercent: 18);

  /// 180 is 1.8%.
  final int basisPoints;
  final int capPaise;
  final int gstPercent;

  int on(int loadPaise) {
    // In hundredths of a paisa until the end, so it is rounded only once.
    final int share = loadPaise * basisPoints;
    final int fee = share < capPaise * 10000 ? share : capPaise * 10000;
    return (fee * (100 + gstPercent) / 1000000).round();
  }

  /// The recharge inside a payment of [paidPaise], or null if it cannot be
  /// one. Recharges are whole tens of rupees, from 50. [toTheCard]: the payee is
  /// the card itself, so a round amount is a recharge without a fee, as at a
  /// station machine.
  ({int load, int fee})? split(int paidPaise, {required bool toTheCard}) {
    for (int load = paidPaise ~/ 1000 * 1000; load >= 5000 && load + on(load) >= paidPaise - 2; load -= 1000) {
      final int fee = on(load);
      if (fee > 0 && (load + fee - paidPaise).abs() <= 2) return (load: load, fee: paidPaise - load);
    }
    return toTheCard && paidPaise >= 5000 && paidPaise % 1000 == 0 ? (load: paidPaise, fee: 0) : null;
  }

  Map<String, Object?> toJson() => <String, Object?>{'bp': basisPoints, 'cap': capPaise, 'gst': gstPercent};
  static RechargeFee fromJson(Map<String, dynamic> j) =>
      RechargeFee(basisPoints: j['bp'] as int, capPaise: j['cap'] as int, gstPercent: j['gst'] as int);

  @override
  bool operator ==(Object other) =>
      other is RechargeFee && other.basisPoints == basisPoints && other.capPaise == capPaise && other.gstPercent == gstPercent;
  @override
  int get hashCode => Object.hash(basisPoints, capPaise, gstPercent);
}
