import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import '../db/database.dart';
import '../db/tables.dart';

/// A transaction row plus what the UI needs to draw it.
class TxnView {
  const TxnView({required this.txn, required this.account, this.category});
  final Txn txn;
  final Account account;
  final Category? category;
}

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

  /// Deletes the transaction and its links/sources. Manual data only in M1;
  /// parsed transactions will be hidden instead (see `is_hidden`).
  Future<void> delete(int id) => _db.transaction(() async {
        await (_db.delete(_db.transferLinks)
              ..where((TransferLinks l) => l.outTxnId.equals(id) | l.inTxnId.equals(id)))
            .go();
        await (_db.delete(_db.transactionSources)
              ..where((TransactionSources s) => s.transactionId.equals(id)))
            .go();
        await (_db.delete(_db.transactions)..where((Transactions t) => t.id.equals(id))).go();
      });

  JoinedSelectStatement<HasResultSet, dynamic> _joined() {
    return _db.select(_db.transactions).join(<Join>[
      innerJoin(_db.accounts, _db.accounts.id.equalsExp(_db.transactions.accountId)),
      leftOuterJoin(_db.categories, _db.categories.id.equalsExp(_db.transactions.categoryId)),
    ]);
  }

  TxnView _view(TypedResult r) => TxnView(
        txn: r.readTable(_db.transactions),
        account: r.readTable(_db.accounts),
        category: r.readTableOrNull(_db.categories),
      );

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
    return q.watch().map((List<TypedResult> rows) => rows.map(_view).toList());
  }

  Stream<TxnView?> watchOne(int id) {
    final JoinedSelectStatement<HasResultSet, dynamic> q = _joined()
      ..where(_db.transactions.id.equals(id));
    return q.watch().map((List<TypedResult> rows) => rows.isEmpty ? null : _view(rows.first));
  }

  /// Total spend per category (spend-counting expenses and fees only) in the
  /// window, largest first. Uncategorised spend has a null category.
  Stream<List<CategorySpend>> watchSpendByCategory({required int from, required int to}) {
    final Expression<int> sum = _db.transactions.amountPaise.sum();
    final JoinedSelectStatement<HasResultSet, dynamic> q = _db.selectOnly(_db.transactions).join(<Join>[
      leftOuterJoin(_db.categories, _db.categories.id.equalsExp(_db.transactions.categoryId)),
    ])
      ..addColumns(<Expression<Object>>[_db.transactions.categoryId, sum])
      ..where(_db.transactions.isHidden.equals(false) &
          _db.transactions.direction.equals(TxnDirection.debit.name) &
          _db.transactions.kind.isIn(<String>[TxnKind.expense.name, TxnKind.fee.name]) &
          _db.transactions.occurredAt.isBiggerOrEqualValue(from) &
          _db.transactions.occurredAt.isSmallerThanValue(to) &
          (_db.categories.countsAsSpend.equals(true) | _db.categories.id.isNull()))
      ..groupBy(<Expression<Object>>[_db.transactions.categoryId])
      ..orderBy(<OrderingTerm>[OrderingTerm.desc(sum)]);
    return q.watch().map((List<TypedResult> rows) => <CategorySpend>[
          for (final TypedResult r in rows)
            CategorySpend(r.read(_db.transactions.categoryId), r.read(sum) ?? 0),
        ]);
  }

  /// Spend per day for the window, as a map from day index (0 = [from]'s day).
  /// Days are computed by the caller's [dayMillis] (IST day length, no DST).
  Future<List<int>> dailySpend({required int from, required int days, int dayMillis = 86400000}) async {
    final List<int> out = List<int>.filled(days, 0);
    final List<Txn> rows = await (_db.select(_db.transactions)
          ..where((Transactions t) =>
              t.isHidden.equals(false) &
              t.direction.equals(TxnDirection.debit.name) &
              t.kind.isIn(<String>[TxnKind.expense.name, TxnKind.fee.name]) &
              t.occurredAt.isBiggerOrEqualValue(from) &
              t.occurredAt.isSmallerThanValue(from + days * dayMillis)))
        .get();
    for (final Txn t in rows) {
      out[((t.occurredAt - from) ~/ dayMillis).clamp(0, days - 1)] += t.amountPaise;
    }
    return out;
  }
}

class CategorySpend {
  const CategorySpend(this.categoryId, this.paise);
  final int? categoryId;
  final int paise;
}
