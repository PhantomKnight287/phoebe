import 'package:drift/drift.dart';

import '../../domain/categorize/normalize.dart';
import '../../domain/enums.dart';
import '../../domain/parsing/parsed_txn.dart';
import '../../domain/spend/counts_in.dart';
import '../../domain/time.dart';
import '../db/database.dart';
import '../db/tables.dart';

/// A transaction row plus what the UI needs to draw it.
class TxnView {
  const TxnView({required this.txn, required this.account, this.category, this.spendPaise = 0, this.givenName, this.logo = '', this.month});
  final Txn txn;
  final Account account;
  final Category? category;

  /// What the user calls this payee, if they renamed it.
  final String? givenName;

  /// The payee as people would write it; empty when nobody is named.
  String get name => givenName ?? displayMerchant(txn.merchantRaw);

  /// What this row adds to spending: a purchase less its refunds; minus the
  /// amount for a refund whose purchase is unknown; 0 for everything else.
  /// Summed over a month's rows it equals the month's total.
  final int spendPaise;

  /// The image the user chose for this payee, see `VendorImage`.
  final String logo;

  /// The month this row is shown for, in a list of a month. Kept with the row
  /// so that a list and its total always speak of the same month.
  final MonthRange? month;

  TxnView shownIn(MonthRange? m) => TxnView(
      txn: txn, account: account, category: category, spendPaise: spendPaise, givenName: givenName, logo: logo, month: m);

  /// What this row adds to the list it is in: only [month]'s part of it, or
  /// everything outside a month.
  int get spendHere => month == null ? spendPaise : spendIn(month!);

  static const Set<TxnKind> _countable = <TxnKind>{TxnKind.expense, TxnKind.fee};

  /// The months the user made it count in; null for the month it was paid.
  CountsIn? get countsIn => txn.direction == TxnDirection.debit && _countable.contains(txn.kind)
      ? CountsIn.stored(txn.countsFrom, txn.countsMonths)
      : null;

  bool paidIn(MonthRange m) => txn.occurredAt >= m.start && txn.occurredAt < m.end;

  /// Like [spendPaise], but only what counts in [m].
  int spendIn(MonthRange m) => countsIn?.shareOf(spendPaise, m) ?? (paidIn(m) ? spendPaise : 0);
}

/// What the user chose for payees (a name, an image), by merchant key.
Future<Map<String, Merchant>> loadPayees(PhoebeDatabase db) async => <String, Merchant>{
      for (final Merchant m in await db.select(db.merchants).get())
        if (m.displayName.isNotEmpty || m.logo.isNotEmpty) m.normalizedKey: m,
    };

/// The spend definition (plan §6), in one place: one row per thing that
/// changes a spend figure, as (account_id, category_id, at, paise) with the
/// months it counts in. Purchases count when made, card bills and transfers
/// never, and a refund is taken off its purchase. Refunds are added up once,
/// not once per purchase: there are thousands of rows, on a phone.
const String spendRowsSql = '''
  SELECT t.account_id, t.category_id, t.occurred_at AS at,
    t.amount_paise - COALESCE(b.back, 0) AS paise,
    t.counts_from, t.counts_months
  FROM transactions t LEFT JOIN categories c ON c.id = t.category_id
  LEFT JOIN (SELECT l.out_txn_id AS id, SUM(r.amount_paise) AS back FROM transfer_links l
    JOIN transactions r ON r.id = l.in_txn_id
    WHERE l.type = 'refund' AND r.is_hidden = 0 AND r.kind = 'refund' GROUP BY l.out_txn_id) b ON b.id = t.id
  WHERE t.is_hidden = 0 AND t.direction = 'debit' AND t.kind IN ('expense', 'fee')
    AND COALESCE(c.counts_as_spend, 1) = 1
  UNION ALL
  SELECT r.account_id, r.category_id, r.occurred_at, -r.amount_paise, NULL, 1
  FROM transactions r LEFT JOIN categories c ON c.id = r.category_id
  WHERE r.is_hidden = 0 AND r.direction = 'credit' AND r.kind = 'refund'
    AND r.id NOT IN (SELECT in_txn_id FROM transfer_links WHERE type = 'refund' AND in_txn_id IS NOT NULL)
    AND COALESCE(c.counts_as_spend, 1) = 1
''';

/// [spendRowsSql] by the months things count in (`CountsIn`): `at` is the
/// start of that month for a payment the user moved or spread, one row each.
/// For totals of a month; days and accounts go by when it was paid.
const String monthSpendRowsSql = '''
  SELECT account_id, category_id,
    CASE WHEN counts_from IS NULL THEN at ELSE CAST(strftime('%s', (counts_from + $istOffsetMs) / 1000, 'unixepoch',
      '+' || k.i || ' months') AS INTEGER) * 1000 - $istOffsetMs END AS at,
    CASE WHEN counts_from IS NULL THEN paise
      ELSE paise * (k.i + 1) / counts_months - paise * k.i / counts_months END AS paise
  FROM ($spendRowsSql) s
  JOIN (WITH RECURSIVE n(i) AS (SELECT 0 UNION ALL SELECT i + 1 FROM n WHERE i < ${CountsIn.maxMonths} - 1) SELECT i FROM n) k
    ON k.i < CASE WHEN counts_from IS NULL THEN 1 ELSE counts_months END
''';

class NewTransaction {
  const NewTransaction({
    required this.accountId,
    required this.direction,
    required this.amountPaise,
    required this.occurredAt,
    required this.kind,
    this.merchant = '',
    this.categoryId,
    this.note = '',
    this.countsIn,
  });
  final CountsIn? countsIn;
  final int accountId;
  final TxnDirection direction;
  final int amountPaise;
  final int occurredAt;
  final TxnKind kind;
  final String merchant;
  final int? categoryId;
  final String note;
}

class TransactionsRepository {
  TransactionsRepository(this._db, {int Function()? now})
    : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final PhoebeDatabase _db;
  final int Function() _now;

  /// Manual entries are certain: confidence 100, user_edited true.
  Future<int> add(NewTransaction t) async {
    if (t.amountPaise <= 0) {
      throw ArgumentError.value(t.amountPaise, 'amountPaise', 'must be positive');
    }
    final int n = _now();
    return _db.into(_db.transactions).insert(
      TransactionsCompanion.insert(
        accountId: t.accountId,
        direction: t.direction,
        amountPaise: t.amountPaise,
        occurredAt: t.occurredAt,
        kind: t.kind,
        merchantRaw: Value<String>(t.merchant),
        categoryId: Value<int?>(t.categoryId),
        note: Value<String>(t.note),
        countsFrom: Value<int?>(t.countsIn?.from.start),
        countsMonths: Value<int>(t.countsIn?.months ?? 1),
        userEdited: const Value<bool>(true),
        createdAt: n,
        updatedAt: n,
      ),
    );
  }

  /// A transaction read from a captured message, linked to its raw event
  /// through `transaction_sources`. Not user-edited; [confidence] is how sure
  /// the category is (0 without one). Call inside a DB transaction.
  Future<int> addParsed(Account account, ParsedTxn t, {required int rawEventId, int? categoryId, int confidence = 0}) async {
    if (t.amountPaise <= 0) {
      throw ArgumentError.value(t.amountPaise, 'amountPaise', 'must be positive');
    }
    final int n = _now();
    final int id = await _db.into(_db.transactions).insert(
      TransactionsCompanion.insert(
        accountId: account.id,
        direction: t.direction,
        amountPaise: t.amountPaise,
        occurredAt: t.occurredAt,
        kind: t.kind ?? parsedKind(account.type, t),
        merchantRaw: Value<String>(t.merchantRaw ?? ''),
        categoryId: Value<int?>(categoryId),
        note: Value<String>(t.note ?? ''),
        refNo: Value<String?>(t.refNo),
        counterpartyVpa: Value<String?>(t.vpa),
        confidence: Value<int>(confidence),
        userEdited: const Value<bool>(false),
        createdAt: n,
        updatedAt: n,
        availableLimitPaise: Value<int?>(t.availableLimitPaise),
        availableBalancePaise: Value<int?>(t.availableBalancePaise),
      ),
    );
    await _db.into(_db.transactionSources).insert(
          TransactionSourcesCompanion.insert(transactionId: id, rawEventId: rawEventId),
        );
    return id;
  }

  /// First guess at a parsed transaction's kind. A credit on a card is never
  /// income: it is a bill payment (transfer) or a refund. The transfer
  /// matcher (M5) refines this.
  static TxnKind parsedKind(AccountType type, ParsedTxn t) {
    if (t.direction == TxnDirection.debit) return TxnKind.expense;
    if (t.looksLikeRefund) return TxnKind.refund;
    if (RegExp(r'\bcash ?back\b', caseSensitive: false).hasMatch(t.merchantRaw ?? '')) return TxnKind.cashback;
    if (type == AccountType.creditCard) {
      return t.looksLikeCardBillPayment ? TxnKind.transfer : TxnKind.refund;
    }
    return TxnKind.income;
  }

  /// A transfer between two of the user's accounts: a debit on [fromId], a
  /// credit on [toId], joined by a transfer link. Neither counts as spend.
  Future<int> addTransfer({
    required int fromId,
    required int toId,
    required int amountPaise,
    required int occurredAt,
    String note = '',
  }) async {
    if (fromId == toId) throw ArgumentError('Transfer needs two different accounts');
    return _db.transaction(() async {
      final int out = await add(NewTransaction(
        accountId: fromId,
        direction: TxnDirection.debit,
        amountPaise: amountPaise,
        occurredAt: occurredAt,
        kind: TxnKind.transfer,
        note: note,
      ));
      final int inn = await add(NewTransaction(
        accountId: toId,
        direction: TxnDirection.credit,
        amountPaise: amountPaise,
        occurredAt: occurredAt,
        kind: TxnKind.transfer,
        note: note,
      ));
      await _db.into(_db.transferLinks).insert(TransferLinksCompanion.insert(
            outTxnId: out,
            inTxnId: Value<int?>(inn),
            type: TransferType.selfTransfer,
            matchedBy: MatchedBy.user,
            createdAt: _now(),
          ));
      return out;
    });
  }

  Future<void> updateFields(
    int id, {
    int? amountPaise,
    int? occurredAt,
    int? categoryId,
    bool clearCategory = false,
    String? merchant,
    String? note,
    int? accountId,
  }) async {
    await (_db.update(_db.transactions)..where((Transactions t) => t.id.equals(id))).write(
      TransactionsCompanion(
        amountPaise: amountPaise == null ? const Value<int>.absent() : Value<int>(amountPaise),
        occurredAt: occurredAt == null ? const Value<int>.absent() : Value<int>(occurredAt),
        categoryId: clearCategory
            ? const Value<int?>(null)
            : (categoryId == null ? const Value<int?>.absent() : Value<int?>(categoryId)),
        merchantRaw: merchant == null ? const Value<String>.absent() : Value<String>(merchant),
        note: note == null ? const Value<String>.absent() : Value<String>(note),
        accountId: accountId == null ? const Value<int>.absent() : Value<int>(accountId),
        userEdited: const Value<bool>(true),
        updatedAt: Value<int>(_now()),
      ),
    );
  }

  /// The user says what kind this is; automatic matching leaves it alone
  /// from now on.
  Future<void> setKind(int id, TxnKind kind) =>
      (_db.update(_db.transactions)..where((Transactions t) => t.id.equals(id))).write(
        TransactionsCompanion(
          kind: Value<TxnKind>(kind),
          userEdited: const Value<bool>(true),
          updatedAt: Value<int>(_now()),
        ),
      );

  /// Saves a note. A note is the user's own text, but it does not freeze the
  /// rest of the transaction, so `user_edited` is left as it is.
  Future<void> setNote(int id, String note) =>
      (_db.update(_db.transactions)..where((Transactions t) => t.id.equals(id))).write(
        TransactionsCompanion(note: Value<String>(note.trim()), updatedAt: Value<int>(_now())),
      );

  /// Makes it count in other months, or with null in the one it was paid in
  /// again. Like a note, it does not freeze the rest.
  Future<void> setCountsIn(int id, CountsIn? c) =>
      (_db.update(_db.transactions)..where((Transactions t) => t.id.equals(id))).write(
        TransactionsCompanion(
          countsFrom: Value<int?>(c?.from.start),
          countsMonths: Value<int>(c?.months ?? 1),
          updatedAt: Value<int>(_now()),
        ),
      );

  /// Deletes the transaction, its links and sources. A transfer entered by
  /// hand is one thing with two legs, so both go, as does a wallet leg
  /// Phoebe made itself. A side captured from its own message stays:
  /// deleting a refund never deletes the purchase.
  Future<void> delete(int id) => _db.transaction(() async {
        final List<TransferLink> links = await (_db.select(_db.transferLinks)
              ..where((TransferLinks l) => l.outTxnId.equals(id) | l.inTxnId.equals(id)))
            .get();
        final Set<int> ids = <int>{id};
        for (final TransferLink l in links) {
          final int? other = l.outTxnId == id ? l.inTxnId : l.outTxnId;
          if (other != null && l.type != TransferType.refund && !await _captured(other)) ids.add(other);
        }
        // A metro card recharge takes its fee with it.
        final List<Txn> fees = await (_db.select(_db.transactions)
              ..where((Transactions t) => t.refNo.isIn(<String>[
                    'fee:$id',
                    for (final TransferLink l in links) 'fee:${l.outTxnId}',
                  ])))
            .get();
        ids.addAll(fees.map((Txn t) => t.id));
        await (_db.delete(_db.transferLinks)
              ..where((TransferLinks l) => l.outTxnId.isIn(ids) | l.inTxnId.isIn(ids)))
            .go();
        await (_db.delete(_db.transactionSources)
              ..where((TransactionSources s) => s.transactionId.isIn(ids)))
            .go();
        await (_db.delete(_db.groupOverrides)..where((GroupOverrides o) => o.transactionId.isIn(ids))).go();
        // Money a fund paid for this goes back to the fund.
        await (_db.delete(_db.fundEntries)..where((FundEntries f) => f.transactionId.isIn(ids))).go();
        await (_db.delete(_db.transactions)..where((Transactions t) => t.id.isIn(ids))).go();
      });

  /// Whether a message is behind it, as opposed to typed in or made up as
  /// the other leg of a transfer.
  Future<bool> _captured(int id) async => (await (_db.select(_db.transactionSources)
            ..where((TransactionSources s) => s.transactionId.equals(id))
            ..limit(1))
          .get())
      .isNotEmpty;

  JoinedSelectStatement<HasResultSet, dynamic> _joined() {
    return _db.select(_db.transactions).join(<Join>[
      innerJoin(_db.accounts, _db.accounts.id.equalsExp(_db.transactions.accountId)),
      leftOuterJoin(_db.categories, _db.categories.id.equalsExp(_db.transactions.categoryId)),
    ])
      ..addColumns(<Expression<Object>>[_refunded, _hasPurchase]);
  }

  late final Expression<int> _refunded = CustomExpression<int>(
    "COALESCE((SELECT SUM(r.amount_paise) FROM transfer_links l JOIN transactions r ON r.id = l.in_txn_id "
    "WHERE l.type = 'refund' AND l.out_txn_id = transactions.id AND r.is_hidden = 0 AND r.kind = 'refund'), 0)",
    watchedTables: <TableInfo<Table, dynamic>>[_db.transferLinks],
  );
  late final Expression<bool> _hasPurchase = CustomExpression<bool>(
    "EXISTS (SELECT 1 FROM transfer_links l2 WHERE l2.type = 'refund' AND l2.in_txn_id = transactions.id)",
    watchedTables: <TableInfo<Table, dynamic>>[_db.transferLinks],
  );

  TxnView _view(TypedResult r, Map<String, Merchant> payees) {
    final Txn t = r.readTable(_db.transactions);
    final Category? c = r.readTableOrNull(_db.categories);
    int spend = 0;
    if (!t.isHidden && (c?.countsAsSpend ?? true)) {
      if (t.direction == TxnDirection.debit && (t.kind == TxnKind.expense || t.kind == TxnKind.fee)) {
        spend = t.amountPaise - (r.read(_refunded) ?? 0);
      } else if (t.kind == TxnKind.refund && t.direction == TxnDirection.credit && !(r.read(_hasPurchase) ?? false)) {
        spend = -t.amountPaise;
      }
    }
    return viewOf(t, r.readTable(_db.accounts), c, payees, spendPaise: spend);
  }

  static TxnView viewOf(Txn t, Account a, Category? c, Map<String, Merchant> payees, {int spendPaise = 0}) {
    final Merchant? m = payees[merchantKey(t.merchantRaw, t.counterpartyVpa)];
    return TxnView(
      txn: t,
      account: a,
      category: c,
      spendPaise: spendPaise,
      givenName: (m?.displayName ?? '').isEmpty ? null : m!.displayName,
      logo: m?.logo ?? '',
    );
  }

  /// Everything paid in [m] and everything that counts in it, newest first.
  Stream<List<TxnView>> watchMonth(MonthRange m) => _watch((Transactions t) =>
          (t.occurredAt.isBiggerOrEqualValue(m.start) & t.occurredAt.isSmallerThanValue(m.end)) |
          t.countsFrom.isSmallerThanValue(m.end))
      .map((List<TxnView> l) => <TxnView>[
            for (final TxnView v in l)
              if (v.paidIn(m) || v.countsIn?.partOf(m) != null) v.shownIn(m),
          ]);

  /// Newest first. [from] and [to] are UTC epoch millis (to exclusive).
  Stream<List<TxnView>> watch({int? from, int? to, int? limit}) => _watch(
        (Transactions t) =>
            (from == null ? const Constant<bool>(true) : t.occurredAt.isBiggerOrEqualValue(from)) &
            (to == null ? const Constant<bool>(true) : t.occurredAt.isSmallerThanValue(to)),
        limit: limit,
      );

  Stream<List<TxnView>> _watch(Expression<bool> Function(Transactions) where, {int? limit}) {
    final JoinedSelectStatement<HasResultSet, dynamic> q = _joined()
      ..where(_db.transactions.isHidden.equals(false) & where(_db.transactions))
      ..orderBy(<OrderingTerm>[
        OrderingTerm.desc(_db.transactions.occurredAt),
        OrderingTerm.desc(_db.transactions.id),
      ]);
    if (limit != null) q.limit(limit);
    return q.watch().asyncMap((List<TypedResult> rows) async {
      final Map<String, Merchant> payees = await loadPayees(_db);
      return <TxnView>[for (final TypedResult r in rows) _view(r, payees)];
    });
  }

  Stream<TxnView?> watchOne(int id) {
    final JoinedSelectStatement<HasResultSet, dynamic> q = _joined()
      ..where(_db.transactions.id.equals(id));
    return q
        .watch()
        .asyncMap((List<TypedResult> rows) async => rows.isEmpty ? null : _view(rows.first, await loadPayees(_db)));
  }

  Set<ResultSetImplementation<dynamic, dynamic>> get _spendTables =>
      <ResultSetImplementation<dynamic, dynamic>>{_db.transactions, _db.categories, _db.transferLinks};

  /// Net spend per category in the window, largest first. Uncategorised
  /// spend has a null category id. A category can be negative when refunds
  /// of unknown purchases outweigh it.
  Stream<List<CategorySpend>> watchSpendByCategory({required int from, required int to}) => _db
      .customSelect(
        'SELECT category_id, SUM(paise) AS total FROM ($monthSpendRowsSql) WHERE at >= ?1 AND at < ?2 '
        'GROUP BY category_id HAVING total <> 0 ORDER BY total DESC',
        variables: <Variable<Object>>[Variable<int>(from), Variable<int>(to)],
        readsFrom: _spendTables,
      )
      .watch()
      .map((List<QueryRow> rows) => <CategorySpend>[
            for (final QueryRow r in rows)
              CategorySpend(r.readNullable<int>('category_id'), r.read<int>('total')),
          ]);

  /// Net spend per day: index 0 is the day starting at [from]. [dayMillis]
  /// is a day's length (IST has no daylight saving, so it is constant).
  Stream<List<int>> watchDailySpend({required int from, required int days, int dayMillis = dayMs}) => _db
          .customSelect(
        'SELECT at, paise FROM ($spendRowsSql) WHERE at >= ?1 AND at < ?2',
        variables: <Variable<Object>>[Variable<int>(from), Variable<int>(from + days * dayMillis)],
        readsFrom: _spendTables,
      )
          .watch()
          .map((List<QueryRow> rows) {
        final List<int> out = List<int>.filled(days, 0);
        for (final QueryRow r in rows) {
          out[((r.read<int>('at') - from) ~/ dayMillis).clamp(0, days - 1)] += r.read<int>('paise');
        }
        return out;
      });

  /// Net spend for each of [months], which must be in order, oldest first.
  Stream<List<int>> watchMonthlySpend(List<MonthRange> months) => _db
          .customSelect(
        'SELECT at, paise FROM ($monthSpendRowsSql) WHERE at >= ?1 AND at < ?2',
        variables: <Variable<Object>>[Variable<int>(months.first.start), Variable<int>(months.last.end)],
        readsFrom: _spendTables,
      )
          .watch()
          .map((List<QueryRow> rows) {
        final Map<MonthRange, int> totals = <MonthRange, int>{for (final MonthRange m in months) m: 0};
        for (final QueryRow r in rows) {
          totals.update(MonthRange.containing(r.read<int>('at')), (int v) => v + r.read<int>('paise'), ifAbsent: () => 0);
        }
        return <int>[for (final MonthRange m in months) totals[m]!];
      });

  Future<List<int>> dailySpend({required int from, required int days}) =>
      watchDailySpend(from: from, days: days).first;

  /// Income received in the window (credits of kind income). Sensitive:
  /// always show through a masked amount.
  Stream<int> watchIncome({required int from, required int to}) {
    final Expression<int> sum = _db.transactions.amountPaise.sum();
    final JoinedSelectStatement<HasResultSet, dynamic> q = _db.selectOnly(_db.transactions)
      ..addColumns(<Expression<Object>>[sum])
      ..where(_db.transactions.isHidden.equals(false) &
          _db.transactions.direction.equals(TxnDirection.credit.name) &
          _db.transactions.kind.equals(TxnKind.income.name) &
          _db.transactions.occurredAt.isBiggerOrEqualValue(from) &
          _db.transactions.occurredAt.isSmallerThanValue(to));
    return q.watchSingle().map((TypedResult r) => r.read(sum) ?? 0);
  }
}

class CategorySpend {
  const CategorySpend(this.categoryId, this.paise);
  final int? categoryId;
  final int paise;
}
