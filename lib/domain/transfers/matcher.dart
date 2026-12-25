import '../categorize/normalize.dart';
import '../enums.dart';
import '../time.dart';

/// Finds money that only moved, and refunds (plan §6.1). Pure Dart: takes
/// everything, returns what is new, and running it on its own result
/// returns nothing.

class MatchAccount {
  const MatchAccount({required this.id, required this.type, required this.name, this.last4, this.institution = ''});
  final int id;
  final AccountType type;
  final String name;
  final String? last4;
  final String institution;
}

class MatchTxn {
  const MatchTxn({
    required this.id,
    required this.accountId,
    required this.direction,
    required this.amountPaise,
    required this.occurredAt,
    required this.kind,
    required this.merchant,
    this.vpa,
    this.refNo,
    this.userEdited = false,
    this.knownPurchase = false,
  });
  final int id;
  final int accountId;
  final TxnDirection direction;
  final int amountPaise;
  final int occurredAt;
  final TxnKind kind;
  final String merchant;
  final String? vpa;
  final String? refNo;

  /// The user decided about this one (or undid a link): hands off, unless
  /// what they decided is that it is a transfer.
  final bool userEdited;
  bool get settled => userEdited && kind != TxnKind.transfer;
  bool get markedTransfer => userEdited && kind == TxnKind.transfer;

  /// The merchant is a shop we recognise, so equal amounts elsewhere are
  /// chance and a credit from it is a refund.
  final bool knownPurchase;
}

class MatchLink {
  const MatchLink(this.outId, this.inId, this.type);

  /// The debit; for a refund, the original purchase.
  final int outId;

  /// Null while the other side has not been seen.
  final int? inId;
  final TransferType type;

  @override
  bool operator ==(Object other) =>
      other is MatchLink && other.outId == outId && other.inId == inId && other.type == type;
  @override
  int get hashCode => Object.hash(outId, inId, type);
  @override
  String toString() => 'MatchLink($outId -> $inId, ${type.name})';
}

/// "Card bill payment?" for the Review queue. [creditId] is the card credit
/// it may have paid, if one fits.
class BillQuestion {
  const BillQuestion(this.debitId, this.creditId);
  final int debitId;
  final int? creditId;

  @override
  bool operator ==(Object other) => other is BillQuestion && other.debitId == debitId && other.creditId == creditId;
  @override
  int get hashCode => Object.hash(debitId, creditId);
  @override
  String toString() => 'BillQuestion($debitId, $creditId)';
}

class MatchResult {
  const MatchResult(this.links, this.topUps, this.questions);

  /// New links. One whose [MatchLink.outId] already has an open link (no
  /// other side) completes that link.
  final List<MatchLink> links;

  /// (debit id, wallet account id).
  final List<(int, int)> topUps;
  final List<BillQuestion> questions;
}

const int billWindowMs = 5 * dayMs;
const int selfWindowMs = 30 * 60 * 1000;

/// Bank transfers can take days (NEFT, a weekend, funding a new account).
/// Used only when something says it is one.
const int slowSelfWindowMs = 5 * dayMs;
const int refundWindowMs = 60 * dayMs;

/// Says outright that it pays a card.
final RegExp _saysCard = RegExp(r'\bcredit ?card\b|\bcc ?(?:bill|payment)\b');

/// Pays cards, but other bills too.
final RegExp _maybeCard = RegExp(r'^cred\b|\bbbps\b|\bbill ?desk\b');

String _plain(String s) => s.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), ' ').trim();

MatchResult matchTransfers({
  required List<MatchTxn> txns,
  required List<MatchAccount> accounts,
  required List<MatchLink> links,
  Set<String> ownVpas = const <String>{},
}) {
  final Map<int, MatchAccount> accountOf = <int, MatchAccount>{for (final MatchAccount a in accounts) a.id: a};
  final Map<int, MatchTxn> byId = <int, MatchTxn>{for (final MatchTxn t in txns) t.id: t};
  AccountType? typeOf(MatchTxn t) => accountOf[t.accountId]?.type;

  // Out sides waiting for the other side, everything fully used, and how
  // much of each purchase has been refunded.
  final Set<int> open = <int>{};
  final Set<int> used = <int>{};
  final Map<int, int> refunded = <int, int>{};
  void take(MatchLink l) {
    if (l.type == TransferType.refund) {
      if (l.inId != null) used.add(l.inId!);
      refunded[l.outId] = (refunded[l.outId] ?? 0) + (byId[l.inId]?.amountPaise ?? 0);
      return;
    }
    l.inId == null ? open.add(l.outId) : open.remove(l.outId);
    used.add(l.outId);
    if (l.inId != null) used.add(l.inId!);
  }

  links.forEach(take);
  final List<MatchLink> found = <MatchLink>[];
  void add(MatchLink l) {
    found.add(l);
    take(l);
  }

  bool free(MatchTxn t) => !t.settled && !used.contains(t.id) && !refunded.containsKey(t.id);
  bool unused(MatchTxn t) => !used.contains(t.id) || open.contains(t.id);
  bool freeOut(MatchTxn t) => !t.settled && (free(t) || open.contains(t.id));

  /// Both sides free, or one marked as a transfer by the user just now,
  /// which outweighs whatever was said about the other before.
  bool bothFree(MatchTxn d, MatchTxn c) =>
      (freeOut(d) && free(c)) ||
      (d.markedTransfer != c.markedTransfer &&
          unused(d) &&
          unused(c) &&
          !refunded.containsKey(d.id) &&
          (d.markedTransfer ? c.kind == TxnKind.income : d.kind == TxnKind.expense));

  final List<MatchTxn> credits = <MatchTxn>[
    for (final MatchTxn t in txns)
      if (t.direction == TxnDirection.credit) t,
  ];
  final List<MatchTxn> spends = <MatchTxn>[
    for (final MatchTxn t in txns)
      if (t.direction == TxnDirection.debit) t,
  ];
  final List<MatchTxn> outs = <MatchTxn>[
    for (final MatchTxn t in spends)
      if (typeOf(t) == AccountType.bank && (t.kind == TxnKind.expense || t.kind == TxnKind.transfer)) t,
  ];
  final Map<int, List<MatchTxn>> creditsByAmount = <int, List<MatchTxn>>{};
  for (final MatchTxn c in credits) {
    creditsByAmount.putIfAbsent(c.amountPaise, () => <MatchTxn>[]).add(c);
  }

  /// Links the closest pairs first, each side once.
  void pair(TransferType type, bool Function(MatchTxn d) outOk, bool Function(MatchTxn d, MatchTxn c) fits) {
    final List<(int, MatchTxn, MatchTxn)> pairs = <(int, MatchTxn, MatchTxn)>[
      for (final MatchTxn d in outs)
        if (outOk(d))
          for (final MatchTxn c in creditsByAmount[d.amountPaise] ?? const <MatchTxn>[])
            if (c.accountId != d.accountId && bothFree(d, c) && fits(d, c)) ((c.occurredAt - d.occurredAt).abs(), d, c),
    ]..sort(((int, MatchTxn, MatchTxn) a, (int, MatchTxn, MatchTxn) b) => a.$1.compareTo(b.$1));
    for (final (_, MatchTxn d, MatchTxn c) in pairs) {
      if (bothFree(d, c)) add(MatchLink(d.id, c.id, type));
    }
  }

  // A reversal carries the reference number of what it reverses.
  for (final MatchTxn c in credits) {
    if (c.kind != TxnKind.refund || c.refNo == null || !free(c)) continue;
    for (final MatchTxn d in spends) {
      if (d.refNo == c.refNo && d.accountId == c.accountId && c.amountPaise + (refunded[d.id] ?? 0) <= d.amountPaise && !d.settled) {
        add(MatchLink(d.id, c.id, TransferType.refund));
        break;
      }
    }
  }

  // Card bills.
  final List<String> cardNumbers = <String>[
    for (final MatchAccount a in accounts)
      if (a.type == AccountType.creditCard && (a.last4 ?? '').isNotEmpty) a.last4!,
  ];
  bool saysBill(MatchTxn t) {
    final String m = _plain(t.merchant);
    return _saysCard.hasMatch(m) || cardNumbers.any((String n) => ' $m '.contains(' $n '));
  }

  bool maybeBill(MatchTxn t) => _maybeCard.hasMatch(_plain(t.merchant));
  bool billCredit(MatchTxn d, MatchTxn c) =>
      typeOf(c) == AccountType.creditCard &&
      c.kind == TxnKind.transfer &&
      (c.occurredAt - d.occurredAt).abs() <= billWindowMs;

  // Money into a card minutes from an equal bank debit is that debit.
  pair(TransferType.ccBill, (_) => true,
      (MatchTxn d, MatchTxn c) => billCredit(d, c) && (c.occurredAt - d.occurredAt).abs() <= selfWindowMs);
  pair(TransferType.ccBill, (MatchTxn d) => saysBill(d) || maybeBill(d) || d.kind == TxnKind.transfer, billCredit);

  // CRED takes its discount off what it charges, so it pays a bill slightly
  // larger than the bank debit, in the same few minutes.
  for (final MatchTxn d in outs) {
    if (!freeOut(d) || !maybeBill(d)) continue;
    for (final MatchTxn c in credits) {
      final int extra = c.amountPaise - d.amountPaise;
      if (extra > 0 &&
          extra * 20 <= c.amountPaise &&
          free(c) &&
          billCredit(d, c) &&
          (c.occurredAt - d.occurredAt).abs() <= 10 * 60 * 1000) {
        add(MatchLink(d.id, c.id, TransferType.ccBill));
        break;
      }
    }
  }

  // Between the user's own accounts.
  pair(
    TransferType.selfTransfer,
    (MatchTxn d) => !d.knownPurchase,
    (MatchTxn d, MatchTxn c) =>
        (typeOf(c) == AccountType.bank || typeOf(c) == AccountType.wallet) &&
        (c.kind == TxnKind.income || c.kind == TxnKind.transfer) &&
        !c.knownPurchase &&
        ((d.refNo != null && d.refNo == c.refNo) || (c.occurredAt - d.occurredAt).abs() <= selfWindowMs),
  );
  // Slower ones need a sign: the user marked a side, or the payment names
  // the other account's bank ("AXIS BANK LTD").
  bool paysBankOf(MatchTxn d, MatchTxn c) {
    final String b = _plain(accountOf[c.accountId]!.institution);
    return b.isNotEmpty && ' ${_plain(d.merchant)} '.contains(' $b ');
  }

  pair(
    TransferType.selfTransfer,
    (_) => true,
    (MatchTxn d, MatchTxn c) =>
        typeOf(c) == AccountType.bank &&
        (c.kind == TxnKind.income || c.kind == TxnKind.transfer) &&
        (d.markedTransfer || c.markedTransfer || paysBankOf(d, c)) &&
        c.occurredAt - d.occurredAt >= -selfWindowMs &&
        c.occurredAt - d.occurredAt <= slowSelfWindowMs,
  );

  final List<(int, int)> topUps = <(int, int)>[];
  final List<(int, String)> wallets = <(int, String)>[
    for (final MatchAccount a in accounts)
      if (a.type == AccountType.wallet) (a.id, _plain(a.name)),
  ];
  for (final MatchTxn d in outs) {
    if (!free(d)) continue;
    if (saysBill(d)) {
      add(MatchLink(d.id, null, TransferType.ccBill));
    } else if (ownVpas.contains((d.vpa ?? d.merchant).trim().toLowerCase())) {
      add(MatchLink(d.id, null, TransferType.selfTransfer));
    } else {
      final String m = _plain(d.merchant);
      final List<int> w = <int>[
        // Cash taken out is not spent yet, if the user keeps a cash account.
        if (m.startsWith('atm '))
          for (final MatchAccount a in accounts)
            if (a.type == AccountType.cash) a.id,
        for (final (int id, String name) in wallets)
          if (name.isNotEmpty && (m == name || m.startsWith('$name '))) id,
      ];
      // A nickname says nothing to the bank; the provider does.
      if (w.isEmpty) {
        for (final MatchAccount a in accounts) {
          final String by = _plain(a.institution);
          if (a.type == AccountType.wallet && by.isNotEmpty && (m == by || m == '$by wallet' || m.startsWith('$by add money'))) {
            w.add(a.id);
          }
        }
      }
      if (w.length == 1) {
        topUps.add((d.id, w.single));
        used.add(d.id);
      }
    }
  }

  // Refunds.
  final Map<int, String> keys = <int, String>{
    for (final MatchTxn d in spends)
      if (d.kind == TxnKind.expense || d.kind == TxnKind.fee) d.id: merchantKey(d.merchant, d.vpa),
  };
  for (final MatchTxn c in credits..sort((MatchTxn a, MatchTxn b) => a.occurredAt.compareTo(b.occurredAt))) {
    if (!free(c)) continue;
    if (c.kind != TxnKind.refund && !(c.kind == TxnKind.income && c.knownPurchase)) continue;
    final String key = merchantKey(c.merchant, c.vpa);
    if (key.isEmpty) continue;
    MatchTxn? best;
    for (final MatchTxn d in spends) {
      final String? k = keys[d.id];
      if (k == null || k.isEmpty || !(k == key || k.startsWith('$key ') || key.startsWith('$k '))) continue;
      if (used.contains(d.id)) continue;
      final int gap = c.occurredAt - d.occurredAt;
      if (gap < 0 || gap > refundWindowMs) continue;
      if (c.amountPaise + (refunded[d.id] ?? 0) > d.amountPaise) continue;
      if (best == null) {
        best = d;
        continue;
      }
      final bool exact = d.amountPaise == c.amountPaise, bestExact = best.amountPaise == c.amountPaise;
      if (exact != bestExact ? exact : d.occurredAt > best.occurredAt) best = d;
    }
    if (best != null) add(MatchLink(best.id, c.id, TransferType.refund));
  }

  // What is left and might be a bill: ask.
  final List<BillQuestion> questions = <BillQuestion>[];
  final Set<int> asked = <int>{};
  for (final MatchTxn d in outs) {
    if (!free(d) || d.kind != TxnKind.expense) continue;
    MatchTxn? c;
    if (!d.knownPurchase) {
      for (final MatchTxn x in creditsByAmount[d.amountPaise] ?? const <MatchTxn>[]) {
        if (free(x) && !asked.contains(x.id) && billCredit(d, x)) {
          c = x;
          break;
        }
      }
    }
    if (c != null) asked.add(c.id);
    if (c != null || maybeBill(d)) questions.add(BillQuestion(d.id, c?.id));
  }
  return MatchResult(found, topUps, questions);
}
