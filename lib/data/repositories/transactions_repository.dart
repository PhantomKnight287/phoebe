import 'package:drift/drift.dart';

import '../../domain/categorize/normalize.dart';
import '../../domain/enums.dart';
import '../../domain/parsing/parsed_txn.dart';
import '../../domain/time.dart';
import '../db/database.dart';
import '../db/tables.dart';

/// A transaction row plus what the UI needs to draw it.
class TxnView {
  const TxnView({required this.txn, required this.account, this.category, this.spendPaise = 0, this.givenName});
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
}

/// Names the user gave payees, by merchant key.
Future<Map<String, String>> loadPayeeNames(PhoebeDatabase db) async => <String, String>{
      for (final Merchant m in await db.select(db.merchants).get())
        if (m.displayName.isNotEmpty) m.normalizedKey: m.displayName,
    };

/// The spend definition (plan §6), in one place: one row per thing that
/// changes a spend figure, as (account_id, category_id, at, paise).
/// Purchases count when made, card bills and transfers never, and a refund
/// is taken off the day, category and account of its purchase.
const String spendRowsSql = '''
  SELECT t.account_id, t.category_id, t.occurred_at AS at, t.amount_paise AS paise
  FROM transactions t LEFT JOIN categories c ON c.id = t.category_id
  WHERE t.is_hidden = 0 AND t.direction = 'debit' AND t.kind IN ('expense', 'fee')
    AND COALESCE(c.counts_as_spend, 1) = 1
  UNION ALL
  SELECT COALESCE(o.account_id, r.account_id),
    CASE WHEN o.id IS NULL THEN r.category_id ELSE o.category_id END,
    COALESCE(o.occurred_at, r.occurred_at), -r.amount_paise
  FROM transactions r
  LEFT JOIN transfer_links l ON l.in_txn_id = r.id AND l.type = 'refund'
  LEFT JOIN transactions o ON o.id = l.out_txn_id
  LEFT JOIN categories c ON c.id = CASE WHEN o.id IS NULL THEN r.category_id ELSE o.category_id END
  WHERE r.is_hidden = 0 AND r.direction = 'credit' AND r.kind = 'refund'
    AND (o.id IS NULL OR (o.is_hidden = 0 AND o.kind IN ('expense', 'fee')))
    AND COALESCE(c.counts_as_spend, 1) = 1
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
  });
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

  TxnView _view(TypedResult r, Map<String, String> names) {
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
    return TxnView(txn: t, account: r.readTable(_db.accounts), category: c, spendPaise: spend, givenName: names[merchantKey(t.merchantRaw, t.counterpartyVpa)]);
  }

  /// Newest first. [from] and [to] are UTC epoch millis (to exclusive).
  Stream<List<TxnView>> watch({int? from, int? to, int? limit}) {
    final JoinedSelectStatement<HasResultSet, dynamic> q = _joined()
      ..where(_db.transactions.isHidden.equals(false))
      ..orderBy(<OrderingTerm>[
        OrderingTerm.desc(_db.transactions.occurredAt),
        OrderingTerm.desc(_db.transactions.id),
      ]);
    if (from != null) q.where(_db.transactions.occurredAt.isBiggerOrEqualValue(from));
    if (to != null) q.where(_db.transactions.occurredAt.isSmallerThanValue(to));
    if (limit != null) q.limit(limit);
    return q.watch().asyncMap((List<TypedResult> rows) async {
      final Map<String, String> names = await loadPayeeNames(_db);
      return <TxnView>[for (final TypedResult r in rows) _view(r, names)];
    });
  }

  Stream<TxnView?> watchOne(int id) {
    final JoinedSelectStatement<HasResultSet, dynamic> q = _joined()
      ..where(_db.transactions.id.equals(id));
    return q
        .watch()
        .asyncMap((List<TypedResult> rows) async => rows.isEmpty ? null : _view(rows.first, await loadPayeeNames(_db)));
  }

  Set<ResultSetImplementation<dynamic, dynamic>> get _spendTables =>
      <ResultSetImplementation<dynamic, dynamic>>{_db.transactions, _db.categories, _db.transferLinks};

  /// Net spend per category in the window, largest first. Uncategorised
  /// spend has a null category id. A category can be negative when refunds
  /// of unknown purchases outweigh it.
  Stream<List<CategorySpend>> watchSpendByCategory({required int from, required int to}) => _db
      .customSelect(
        'SELECT category_id, SUM(paise) AS total FROM ($spendRowsSql) WHERE at >= ?1 AND at < ?2 '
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
        'SELECT at, paise FROM ($spendRowsSql) WHERE at >= ?1 AND at < ?2',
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
