/// What a credit card owes and has left, for one card or for several sharing
/// a limit (plan §6.2). Pure Dart, integer paise.
library;

import '../time.dart';

/// Money moving on a card, oldest first in every list here.
class CardMove {
  const CardMove({required this.at, required this.paise, required this.isDebit, this.availablePaise, this.isPayment = false});
  final int at;
  final int paise;
  final bool isDebit;

  /// The available limit right after it, when its message said.
  final int? availablePaise;

  /// Money paid towards the bill; a refund is not.
  final bool isPayment;

  int get _owes => isDebit ? paise : -paise;
}

/// What was owed at one moment: the total of a bill, or what the user said.
class OwedMark {
  const OwedMark({required this.at, required this.paise, required this.byUser, this.dueAt});
  final int at;
  final int paise;
  final bool byUser;
  final int? dueAt;
}

class CardStanding {
  const CardStanding({this.owed, this.left, this.limit});

  /// Null when nothing reliable is known: show no number, not a wrong one.
  final int? owed;
  final int? left;
  final int? limit;

  /// 0..1, or null when it cannot be known.
  double? get used => owed == null || limit == null || limit! <= 0 ? null : (owed! / limit!).clamp(0.0, 1.0);
}

/// A bill can miss payments made just before it that are not posted yet, so
/// an available limit this close to it is the better source.
const int billLagMs = 3 * 24 * 60 * 60 * 1000;

int _since(List<CardMove> moves, int at) =>
    moves.where((CardMove m) => m.at > at).fold<int>(0, (int s, CardMove m) => s + m._owes);

/// Owed is the newest thing known for sure plus what happened after it, so a
/// fee or a payment that sent no message is forgotten with the next bill.
/// [handKept] is the balance to use when nothing is: the opening figure plus
/// every move, for cards where that is the whole story.
CardStanding cardStanding({
  int? limit,
  required List<CardMove> moves,
  List<OwedMark> marks = const <OwedMark>[],
  int? handKept,
}) {
  final int said = moves.lastIndexWhere((CardMove m) => m.availablePaise != null);
  final int? left = said < 0
      ? null
      : moves.skip(said + 1).fold<int>(moves[said].availablePaise!, (int s, CardMove m) => s - m._owes);
  // More available than the whole limit: the limit is out of date.
  final int? max = said >= 0 && limit != null && moves[said].availablePaise! > limit ? null : limit;

  OwedMark? mark;
  for (final OwedMark m in marks) {
    if (mark == null || m.at >= mark.at) mark = m;
  }
  final int? fromMark = mark == null ? null : mark.paise + _since(moves, mark.at);
  final int? fromLimit = left == null || max == null ? null : max - left;
  final bool markIsNewer =
      mark != null && said >= 0 && mark.at > moves[said].at + (mark.byUser ? 0 : billLagMs);

  int? owed = fromLimit == null || markIsNewer ? (fromMark ?? fromLimit) : fromLimit;
  owed ??= left == null || max == null ? handKept : null;
  if (owed != null && owed < 0) owed = 0;
  if (max != null && owed != null) {
    return CardStanding(owed: owed, left: owed > max ? 0 : max - owed, limit: max);
  }
  return CardStanding(owed: owed, left: left != null && left < 0 ? 0 : left, limit: max);
}

/// Bills are often paid without their paise.
const int _billSlackPaise = 100;

/// Whether the bill due next, on [dueDay], is already paid in full. False
/// whenever that is not certain: a reminder too many costs nothing, a missed
/// bill does. [onTheWay] are bank debits that pay some card which has not
/// confirmed them yet, so they count only when they are exactly this bill.
bool billPaid({
  required int now,
  required int dueDay,
  int? statementDay,
  int? owed,
  required List<CardMove> moves,
  List<OwedMark> marks = const <OwedMark>[],
  List<CardMove> onTheWay = const <CardMove>[],
}) {
  int paidSince(int at) =>
      moves.where((CardMove m) => m.isPayment && m.at > at).fold<int>(0, (int s, CardMove m) => s + m.paise);

  final int today = istStartOfDay(now);
  OwedMark? bill;
  for (final OwedMark m in marks) {
    if (!m.byUser && m.dueAt != null && (bill == null || m.at >= bill.at)) bill = m;
  }
  if (bill != null && bill.dueAt! >= today) {
    final OwedMark b = bill;
    return paidSince(b.at) + _billSlackPaise >= b.paise ||
        onTheWay.any((CardMove m) => m.at > b.at && (m.paise - b.paise).abs() < _billSlackPaise);
  }

  // Nothing owed at all, after a payment this month.
  if (owed == 0 && paidSince(today - 31 * dayMs) > 0) return true;
  // No message about this bill: it is what was owed after the statement day.
  if (owed == null || statementDay == null) return false;
  final int monthBefore = today + (daysUntilDayOfMonth(now, dueDay) - 31) * dayMs;
  final int made = monthBefore + (daysUntilDayOfMonth(monthBefore, statementDay) + 1) * dayMs;
  final int paid = paidSince(made);
  return paid > 0 && paid + _billSlackPaise >= owed - _since(moves, made);
}

/// A credit limit the bank's own figures prove, and when they did.
class ProvenLimit {
  const ProvenLimit(this.paise, this.at);
  final int paise;
  final int at;
}

const int _thousand = 100000;

/// Works out the limit from what the bank stated. Banks give limits in whole
/// thousands, so only figures that come out at one to the paisa are proof:
///  * a payment after which exactly that much is available,
///  * a bill that adds up to it with what was available then,
///  * more available than the limit, by a jump of whole thousands.
/// Null if nothing proves it, or if the bank has since contradicted it.
ProvenLimit? provenLimit(List<CardMove> moves, List<OwedMark> marks) {
  ProvenLimit? proven;
  int? left; // Available now, by the messages so far.
  int saidAt = 0;
  final List<OwedMark> bills = marks.where((OwedMark m) => !m.byUser).toList()
    ..sort((OwedMark a, OwedMark b) => a.at.compareTo(b.at));
  int next = 0;

  void readBills(int until) {
    for (; next < bills.length && bills[next].at < until; next++) {
      final OwedMark b = bills[next];
      if (left == null || b.paise <= 0 || b.at - saidAt > 35 * 24 * 60 * 60 * 1000) continue;
      final int sum = b.paise + left;
      if (sum > 0 && sum % _thousand == 0) proven = ProvenLimit(sum, b.at);
    }
  }

  for (final CardMove m in moves) {
    readBills(m.at);
    final int? expected = left == null ? null : left - m._owes;
    final int? said = m.availablePaise;
    if (said == null) {
      left = expected;
      continue;
    }
    final ProvenLimit? was = proven;
    if (was == null || said > was.paise) {
      final int? jump = expected == null ? null : said - expected;
      if (!m.isDebit && said > 0 && said % _thousand == 0) {
        proven = ProvenLimit(said, m.at);
      } else if (was != null && jump != null && jump > 0 && jump % _thousand == 0) {
        proven = ProvenLimit(was.paise + jump, m.at);
      } else {
        proven = null;
      }
    }
    left = said;
    saidAt = m.at;
  }
  readBills(1 << 62);
  return proven;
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
