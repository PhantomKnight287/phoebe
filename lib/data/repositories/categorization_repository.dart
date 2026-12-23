import 'package:drift/drift.dart';

import '../../domain/categorize/categorizer.dart';
import '../../domain/categorize/normalize.dart';
import '../../domain/enums.dart';
import '../db/database.dart';
import '../db/tables.dart';
import 'transactions_repository.dart';

/// Applies plan §7 to stored data: loads the rules, records the user's
/// choices and finds what still needs one.
class CategorizationRepository {
  CategorizationRepository(this._db, {int Function()? now})
      : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final PhoebeDatabase _db;
  final int Function() _now;

  /// Only these are ever guessed. Income, transfers and cashback are not
  /// purchases.
  static const Set<TxnKind> guessedKinds = <TxnKind>{TxnKind.expense, TxnKind.fee, TxnKind.refund};

  /// Only these are ever asked about (plan §7.4).
  static final List<String> _askedKinds = <String>[TxnKind.expense.name, TxnKind.fee.name];

  Future<Categorizer> load() async {
    final List<Category> cats = await _db.select(_db.categories).get();
    final List<MerchantRule> rules = await (_db.select(_db.merchantRules)
          ..where((MerchantRules r) => r.origin.equals(RuleOrigin.user.name))
          ..orderBy(<OrderClauseGenerator<MerchantRules>>[(MerchantRules r) => OrderingTerm.desc(r.id)]))
        .get();
    final List<Merchant> merchants = await (_db.select(_db.merchants)
          ..where((Merchants m) => m.defaultCategoryId.isNotNull()))
        .get();
    return Categorizer(
      categoryIds: <String, int>{for (final Category c in cats) c.name: c.id},
      userRules: <UserRule>[
        for (final MerchantRule r in rules)
          UserRule(matchType: r.matchType, pattern: r.pattern, categoryId: r.categoryId, priority: r.priority),
      ],
      learned: <String, int>{for (final Merchant m in merchants) m.normalizedKey: m.defaultCategoryId!},
    );
  }

  Expression<bool> _needs() =>
      _db.transactions.isHidden.equals(false) &
      _db.transactions.direction.equals(TxnDirection.debit.name) &
      _db.transactions.kind.isIn(_askedKinds) &
      (_db.transactions.categoryId.isNull() |
          (_db.transactions.confidence.isSmallerThanValue(minConfidence) & _db.transactions.userEdited.equals(false)));

  /// Expenses and fees without a trusted category, newest first.
  Stream<List<TxnView>> watchNeedsCategory() {
    final JoinedSelectStatement<HasResultSet, dynamic> q = _db.select(_db.transactions).join(<Join>[
      innerJoin(_db.accounts, _db.accounts.id.equalsExp(_db.transactions.accountId)),
      leftOuterJoin(_db.categories, _db.categories.id.equalsExp(_db.transactions.categoryId)),
    ])
      ..where(_needs())
      ..orderBy(<OrderingTerm>[
        OrderingTerm.desc(_db.transactions.occurredAt),
        OrderingTerm.desc(_db.transactions.id),
      ]);
    return q.watch().map((List<TypedResult> rows) => <TxnView>[
          for (final TypedResult r in rows)
            TxnView(
              txn: r.readTable(_db.transactions),
              account: r.readTable(_db.accounts),
              category: r.readTableOrNull(_db.categories),
            ),
        ]);
  }

  /// The user picked [categoryId] for a transaction. Remembers it for the
  /// merchant (a user rule plus the merchant's default) and gives it to the
  /// merchant's other transactions that need a category. Returns the ids
  /// that changed, [txnId] included.
  ///
  /// `user_edited` is left alone: confidence 100 already protects the
  /// category, and later messages may still fill in other fields.
  Future<List<int>> choose(int txnId, int categoryId) => _db.transaction(() async {
        final Txn t = await (_db.select(_db.transactions)..where((Transactions x) => x.id.equals(txnId))).getSingle();
        final String key = merchantKey(t.merchantRaw, t.counterpartyVpa);
        final Set<int> ids = <int>{txnId};
        if (key.isNotEmpty) {
          await _remember(key, t, categoryId);
          final List<Txn> waiting = await (_db.select(_db.transactions)..where((_) => _needs())).get();
          ids.addAll(<int>[
            for (final Txn w in waiting)
              if (merchantKey(w.merchantRaw, w.counterpartyVpa) == key) w.id,
          ]);
        }
        await (_db.update(_db.transactions)..where((Transactions x) => x.id.isIn(ids))).write(TransactionsCompanion(
          categoryId: Value<int?>(categoryId),
          confidence: const Value<int>(100),
          updatedAt: Value<int>(_now()),
        ));
        return ids.toList();
      });

  Future<void> _remember(String key, Txn t, int categoryId) async {
    final RuleMatchType type = key.contains('@') ? RuleMatchType.vpa : RuleMatchType.exact;
    await (_db.delete(_db.merchantRules)
          ..where((MerchantRules r) =>
              r.origin.equals(RuleOrigin.user.name) & r.matchType.equals(type.name) & r.pattern.equals(key)))
        .go();
    await _db.into(_db.merchantRules).insert(MerchantRulesCompanion.insert(
          matchType: type,
          pattern: key,
          categoryId: categoryId,
          origin: RuleOrigin.user,
          createdAt: _now(),
        ));
    await _db.into(_db.merchants).insert(
          MerchantsCompanion.insert(
            normalizedKey: key,
            displayName: t.merchantRaw.isEmpty ? key : t.merchantRaw,
            defaultCategoryId: Value<int?>(categoryId),
          ),
          onConflict: DoUpdate<$MerchantsTable, Merchant>(
            (_) => MerchantsCompanion(defaultCategoryId: Value<int?>(categoryId)),
            target: <Column<Object>>[_db.merchants.normalizedKey],
          ),
        );
  }

  /// Looks again at captured transactions that have no category. Anything
  /// that has one, or that the user edited, is left as it is.
  Future<void> categorizeMissing() => _db.transaction(() async {
        final Categorizer c = await load();
        final List<Txn> missing = await (_db.select(_db.transactions)
              ..where((Transactions t) =>
                  t.categoryId.isNull() &
                  t.userEdited.equals(false) &
                  t.kind.isIn(<String>[for (final TxnKind k in guessedKinds) k.name])))
            .get();
        for (final Txn t in missing) {
          final Guess g = c.guess(merchant: t.merchantRaw, vpa: t.counterpartyVpa);
          if (g.categoryId == null && t.confidence == 0) continue;
          await (_db.update(_db.transactions)..where((Transactions x) => x.id.equals(t.id))).write(
            TransactionsCompanion(categoryId: Value<int?>(g.categoryId), confidence: Value<int>(g.confidence)),
          );
        }
      });
}
