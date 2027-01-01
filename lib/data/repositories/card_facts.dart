import 'package:drift/drift.dart';

import '../../domain/credit/limits.dart';
import '../../domain/enums.dart';
import '../../domain/time.dart';
import '../db/database.dart';
import '../db/tables.dart';

/// Everything known about one credit limit: the cards on it, what moved on
/// them and what was owed when, oldest first.
class CardFacts {
  CardFacts(this.cards, this.line);
  final List<Account> cards;
  final CreditLine? line;
  final List<CardMove> moves = <CardMove>[];
  final List<OwedMark> marks = <OwedMark>[];

  /// Bank debits that pay a card, not yet seen arriving on any.
  List<CardMove> onTheWay = const <CardMove>[];
  bool _fromMessages = false;

  int? get limitPaise => line == null ? cards.first.creditLimitPaise : line!.limitPaise;
  int? get limitAt => line == null ? cards.first.limitAt : line!.limitAt;

  int? get statementDay => line == null ? cards.first.statementDay : line!.statementDay;
  int? get dueDay => line == null ? cards.first.dueDay : line!.dueDay;

  /// Whether the bill due next is already paid, see [billPaid].
  bool paidBy(int now) =>
      dueDay != null &&
      billPaid(
        now: now,
        dueDay: dueDay!,
        statementDay: statementDay,
        owed: standing.owed,
        moves: moves,
        marks: marks,
        onTheWay: onTheWay,
      );

  CardStanding get standing {
    final int opening = cards.fold<int>(0, (int s, Account a) => s + a.openingBalancePaise);
    // Messages never tell the whole story, so their sum alone is no balance.
    final bool whole = opening != 0 || !_fromMessages;
    return cardStanding(
      limit: limitPaise,
      moves: moves,
      marks: marks,
      handKept: whole
          ? moves.fold<int>(opening, (int s, CardMove m) => s + (m.isDebit ? m.paise : -m.paise))
          : null,
    );
  }
}

/// The facts of every active credit card, by account id. Cards sharing a
/// limit share one [CardFacts].
Future<Map<int, CardFacts>> loadCardFacts(PhoebeDatabase db) async {
  final List<Account> cards = await (db.select(db.accounts)
        ..where((Accounts a) => a.isArchived.equals(false) & a.type.equals(AccountType.creditCard.name)))
      .get();
  if (cards.isEmpty) return <int, CardFacts>{};
  final Map<int, CreditLine> lines = <int, CreditLine>{
    for (final CreditLine l in await db.select(db.creditLines).get()) l.id: l,
  };
  final Map<int, CardFacts> byLine = <int, CardFacts>{};
  final Map<int, CardFacts> out = <int, CardFacts>{};
  for (final Account a in cards) {
    final CreditLine? line = lines[a.creditLineId];
    final CardFacts f = line == null
        ? CardFacts(<Account>[], null)
        : byLine.putIfAbsent(line.id, () => CardFacts(<Account>[], line));
    f.cards.add(a);
    out[a.id] = f;
  }
  for (final QueryRow r in await db.customSelect('''
SELECT t.account_id AS a, t.occurred_at AS at, t.amount_paise AS paise, t.direction = 'debit' AS debit,
  t.direction = 'credit' AND t.kind = 'transfer' AS payment,
  t.available_limit_paise AS available, s.transaction_id IS NOT NULL AS told
FROM transactions t JOIN accounts c ON c.id = t.account_id
LEFT JOIN (SELECT DISTINCT transaction_id FROM transaction_sources) s ON s.transaction_id = t.id
WHERE c.type = 'creditCard' AND c.is_archived = 0 AND t.is_hidden = 0
ORDER BY t.occurred_at, t.id
''').get()) {
    final CardFacts f = out[r.read<int>('a')]!;
    f._fromMessages |= r.read<bool>('told');
    f.moves.add(CardMove(
      at: r.read<int>('at'),
      paise: r.read<int>('paise'),
      isDebit: r.read<bool>('debit'),
      availablePaise: r.readNullable<int>('available'),
      isPayment: r.read<bool>('payment'),
    ));
  }
  for (final OwedMarkRow m in await (db.select(db.owedMarks)
        ..orderBy(<OrderClauseGenerator<OwedMarks>>[
          (OwedMarks m) => OrderingTerm.asc(m.at),
          (OwedMarks m) => OrderingTerm.asc(m.id),
        ]))
      .get()) {
    out[m.accountId]?.marks
        .add(OwedMark(at: m.at, paise: m.owedPaise, byUser: m.rawEventId == null, dueAt: m.dueAt));
  }
  final List<CardMove> onTheWay = <CardMove>[
    for (final QueryRow r in await db.customSelect('''
SELECT t.occurred_at AS at, t.amount_paise AS paise
FROM transfer_links l JOIN transactions t ON t.id = l.out_txn_id
WHERE l.type = 'ccBill' AND l.in_txn_id IS NULL AND t.is_hidden = 0
''').get())
      CardMove(at: r.read<int>('at'), paise: r.read<int>('paise'), isDebit: false, isPayment: true),
  ];
  for (final CardFacts f in out.values) {
    f.onTheWay = onTheWay;
  }
  return out;
}

/// Brings limits and bill days up to date with what the bank's messages
/// prove. What the user typed stays until newer proof arrives.
Future<void> learnFromBank(PhoebeDatabase db) async {
  for (final CardFacts f in (await loadCardFacts(db)).values.toSet()) {
    final ProvenLimit? p = provenLimit(f.moves, f.marks);
    final bool newer = p != null && p.at > (f.limitAt ?? 0);
    final OwedMark? bill = f.marks.where((OwedMark m) => !m.byUser).lastOrNull;
    final int? haveStatement = f.statementDay;
    final int? haveDue = f.dueDay;
    final Value<int?> limit = newer ? Value<int?>(p.paise) : const Value<int?>.absent();
    final Value<int?> limitAt = newer ? Value<int?>(p.at) : const Value<int?>.absent();
    final Value<int?> statement =
        haveStatement == null && bill != null ? Value<int?>(istWall(bill.at).day) : const Value<int?>.absent();
    final Value<int?> due =
        haveDue == null && bill?.dueAt != null ? Value<int?>(istWall(bill!.dueAt!).day) : const Value<int?>.absent();
    if (!newer && !statement.present && !due.present) continue;
    if (f.line != null) {
      await (db.update(db.creditLines)..where((CreditLines l) => l.id.equals(f.line!.id)))
          .write(CreditLinesCompanion(limitPaise: limit, limitAt: limitAt, statementDay: statement, dueDay: due));
    } else {
      await (db.update(db.accounts)..where((Accounts a) => a.id.equals(f.cards.first.id)))
          .write(AccountsCompanion(creditLimitPaise: limit, limitAt: limitAt, statementDay: statement, dueDay: due));
    }
  }
}
