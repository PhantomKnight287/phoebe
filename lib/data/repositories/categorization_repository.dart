import 'package:drift/drift.dart';

import '../../domain/categorize/categorizer.dart';
import '../../domain/categorize/normalize.dart';
import '../../domain/enums.dart';
import '../../domain/time.dart';
import '../db/database.dart';
import '../db/tables.dart';
import 'transactions_repository.dart';

/// `sync_state` key: the open "Card bill payment?" questions, as JSON pairs
/// of [debit id, card credit id or null].
const String billQuestionsKey = 'bill_questions';

/// One question for the user: the waiting transactions of one merchant.
class ReviewItem {
  const ReviewItem(this.newest, this.count);
  final TxnView newest;
  final int count;
}

/// A payee the user always wants in one category.
class RuleView {
  const RuleView({required this.rule, required this.category, required this.name, required this.payments});
  final MerchantRule rule;
  final Category category;

  /// The payee as people would write it.
  final String name;

  /// How many payments to them there are.
  final int payments;
}

/// Groups [waiting] (newest first) by merchant, since one answer settles
/// them all. Transactions that name no merchant each stay on their own.
List<ReviewItem> groupForReview(List<TxnView> waiting) {
  final Map<String, List<TxnView>> groups = <String, List<TxnView>>{};
  for (final TxnView v in waiting) {
    final String key = merchantKey(v.txn.merchantRaw, v.txn.counterpartyVpa);
    groups.putIfAbsent(key.isEmpty ? '#${v.txn.id}' : key, () => <TxnView>[]).add(v);
  }
  return <ReviewItem>[for (final List<TxnView> g in groups.values) ReviewItem(g.first, g.length)];
}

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
      // Names for the user's own; built-in ones also keep their first name,
      // which wins, so renaming one does not break its rules.
      categoryIds: <String, int>{
        for (final Category c in cats) c.name: c.id,
        for (final Category c in cats) ?c.seedKey: c.id,
      },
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
      // "Card bill payment?" comes first; a category only if the answer is no.
      const CustomExpression<bool>("transactions.id NOT IN (SELECT json_extract(q.value, '\$[0]') FROM json_each("
          "COALESCE((SELECT value FROM sync_state WHERE key = '$billQuestionsKey'), '[]')) q)") &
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
    return q.watch().asyncMap((List<TypedResult> rows) async {
      final Map<String, Merchant> payees = await loadPayees(_db);
      return <TxnView>[
        for (final TypedResult r in rows)
          TransactionsRepository.viewOf(
            r.readTable(_db.transactions),
            r.readTable(_db.accounts),
            r.readTableOrNull(_db.categories),
            payees,
          ),
      ];
    });
  }

  /// The user picked [categoryId] for a transaction. Remembers it for the
  /// merchant (a user rule plus the merchant's default) and gives it to the
  /// merchant's other transactions that need a category. Choosing again
  /// also moves the ones the earlier choice sorted, so a wrong tap can be
  /// put right. Returns the ids that changed, [txnId] included.
  ///
  /// `user_edited` is left alone: confidence 100 already protects the
  /// category, and later messages may still fill in other fields.
  Future<List<int>> choose(int txnId, int categoryId) => _db.transaction(() async {
        final Txn t = await (_db.select(_db.transactions)..where((Transactions x) => x.id.equals(txnId))).getSingle();
        final String key = merchantKey(t.merchantRaw, t.counterpartyVpa);
        final Set<int> ids = <int>{txnId};
        if (key.isNotEmpty) {
          final int? before = (await _ruleQuery(key).getSingleOrNull())?.categoryId;
          await _remember(key, t, categoryId);
          final List<Txn> waiting = await (_db.select(_db.transactions)
                ..where((Transactions x) => before == null
                    ? _needs()
                    : _needs() |
                        (x.categoryId.equals(before) & x.confidence.equals(100) & x.userEdited.equals(false))))
              .get();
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

  /// Calls this payment's payee [name] everywhere, from now on. An empty name
  /// goes back to the bank's. False when the payment names no payee.
  Future<bool> rename(int txnId, String name) {
    final Value<String> n = Value<String>(name.trim().replaceAll(RegExp(r'\s+'), ' '));
    return _setPayee(txnId, MerchantsCompanion(displayName: n));
  }

  /// Gives a transaction's payee an image everywhere, see `VendorImage`.
  /// False when the message names nobody.
  Future<bool> setLogo(int txnId, String logo) => _setPayee(txnId, MerchantsCompanion(logo: Value<String>(logo)));

  Future<bool> _setPayee(int txnId, MerchantsCompanion what) => _db.transaction(() async {
        final Txn t = await (_db.select(_db.transactions)..where((Transactions x) => x.id.equals(txnId))).getSingle();
        final String key = merchantKey(t.merchantRaw, t.counterpartyVpa);
        if (key.isEmpty) return false;
        await _db.into(_db.merchants).insert(
              MerchantsCompanion.insert(
                normalizedKey: key,
                displayName: what.displayName.present ? what.displayName.value : '',
                logo: what.logo,
              ),
              onConflict: DoUpdate<$MerchantsTable, Merchant>(
                (_) => what,
                target: <Column<Object>>[_db.merchants.normalizedKey],
              ),
            );
        // Lists read these along with their transactions.
        _db.markTablesUpdated(<TableInfo<Table, dynamic>>{_db.transactions});
        return true;
      });

  static RuleMatchType _ruleType(String key) => key.contains('@') ? RuleMatchType.vpa : RuleMatchType.exact;

  /// The user rule made for exactly this merchant, if any.
  SimpleSelectStatement<$MerchantRulesTable, MerchantRule> _ruleQuery(String key) => _db.select(_db.merchantRules)
    ..where((MerchantRules r) =>
        r.origin.equals(RuleOrigin.user.name) & r.matchType.equals(_ruleType(key).name) & r.pattern.equals(key))
    ..limit(1);

  /// The category this transaction's merchant always gets, or null.
  Stream<int?> watchRuleFor(int txnId) async* {
    final Txn? t = await (_db.select(_db.transactions)..where((Transactions x) => x.id.equals(txnId))).getSingleOrNull();
    if (t == null) return;
    yield* _ruleQuery(merchantKey(t.merchantRaw, t.counterpartyVpa))
        .watchSingleOrNull()
        .map((MerchantRule? r) => r?.categoryId);
  }

  /// Stops categorising this transaction's merchant automatically. What is
  /// already categorised stays.
  Future<void> forget(int txnId) => _db.transaction(() async {
        final Txn t = await (_db.select(_db.transactions)..where((Transactions x) => x.id.equals(txnId))).getSingle();
        final String key = merchantKey(t.merchantRaw, t.counterpartyVpa);
        await _deleteRule(key);
        await (_db.update(_db.merchants)..where((Merchants m) => m.normalizedKey.equals(key)))
            .write(const MerchantsCompanion(defaultCategoryId: Value<int?>(null)));
      });

  static bool _about(MerchantRule r, Txn t) =>
      Categorizer.applies(r.matchType, r.pattern, merchant: t.merchantRaw, vpa: t.counterpartyVpa);

  /// The user's rules, by name.
  Stream<List<RuleView>> watchRules() {
    final JoinedSelectStatement<HasResultSet, dynamic> q = _db.select(_db.merchantRules).join(<Join>[
      innerJoin(_db.categories, _db.categories.id.equalsExp(_db.merchantRules.categoryId)),
    ])
      ..where(_db.merchantRules.origin.equals(RuleOrigin.user.name));
    return q.watch().asyncMap((List<TypedResult> rows) async {
      final Map<String, Merchant> payees = await loadPayees(_db);
      // One payment for each payee, and how many there are.
      final Map<String, (Txn, int)> seen = <String, (Txn, int)>{};
      for (final Txn t in await (_db.select(_db.transactions)..where((Transactions t) => t.isHidden.equals(false))).get()) {
        final String key = merchantKey(t.merchantRaw, t.counterpartyVpa);
        if (key.isNotEmpty) seen[key] = (t, (seen[key]?.$2 ?? 0) + 1);
      }
      return <RuleView>[
        for (final TypedResult r in rows)
          () {
            final MerchantRule rule = r.readTable(_db.merchantRules);
            final bool words = rule.matchType == RuleMatchType.words;
            final String given = payees[rule.pattern]?.displayName ?? '';
            final Txn? one = seen[rule.pattern]?.$1;
            final String written = one == null ? '' : displayMerchant(one.merchantRaw);
            return RuleView(
              rule: rule,
              category: r.readTable(_db.categories),
              name: words
                  ? 'Any “${rule.pattern}”'
                  : (given.isNotEmpty ? given : (written.isNotEmpty ? written : rule.pattern)),
              payments: words
                  ? seen.values
                      .where(((Txn, int) s) => _about(rule, s.$1))
                      .fold<int>(0, (int n, (Txn, int) s) => n + s.$2)
                  : seen[rule.pattern]?.$2 ?? 0,
            );
          }(),
      ]..sort((RuleView a, RuleView b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    });
  }

  /// Whether a payment is one that [rule] is about.
  static bool isAbout(MerchantRule rule, TxnView v) => _about(rule, v.txn);

  /// Every payee with [name] in it belongs in [categoryId]: the user's own
  /// addition to the built-in names. Sorts the payments that were waiting or
  /// that only a built-in name had sorted, and returns how many. A rule for one
  /// payee alone still comes first. Throws [ArgumentError] on an unusable name.
  Future<int> addName(String name, int categoryId) => _db.transaction(() async {
        final String words = normalizeMerchant(name);
        if (words.length < 3) throw ArgumentError('Use at least 3 letters.');
        final List<MerchantRule> rules = await (_db.select(_db.merchantRules)
              ..where((MerchantRules r) => r.origin.equals(RuleOrigin.user.name)))
            .get();
        if (rules.any((MerchantRule r) => r.matchType == RuleMatchType.words && r.pattern == words)) {
          throw ArgumentError('You already have a rule for that.');
        }
        await _db.into(_db.merchantRules).insert(MerchantRulesCompanion.insert(
              matchType: RuleMatchType.words,
              pattern: words,
              categoryId: categoryId,
              priority: const Value<int>(-1),
              origin: RuleOrigin.user,
              createdAt: _now(),
            ));
        final Categorizer c = await load();
        final List<int> ids = <int>[
          for (final Txn t in await (_db.select(_db.transactions)
                ..where((Transactions x) =>
                    x.userEdited.equals(false) &
                    (x.categoryId.isNull() | x.confidence.isSmallerThanValue(sourceConfidence)) &
                    x.kind.isIn(<String>[for (final TxnKind k in guessedKinds) k.name])))
              .get())
            if (Categorizer.applies(RuleMatchType.words, words, merchant: t.merchantRaw, vpa: t.counterpartyVpa) &&
                c.guess(merchant: t.merchantRaw, vpa: t.counterpartyVpa).categoryId == categoryId)
              t.id,
        ];
        await _sortInto(ids, categoryId);
        return ids.length;
      });

  Future<void> _sortInto(List<int> ids, int categoryId) =>
      (_db.update(_db.transactions)..where((Transactions x) => x.id.isIn(ids))).write(TransactionsCompanion(
        categoryId: Value<int?>(categoryId),
        confidence: const Value<int>(100),
        updatedAt: Value<int>(_now()),
      ));

  /// Changes a rule, and moves what it had sorted. Payments the user gave
  /// another category stay there.
  Future<void> changeRule(MerchantRule rule, int categoryId) => _db.transaction(() async {
        await (_db.update(_db.merchantRules)..where((MerchantRules r) => r.id.equals(rule.id)))
            .write(MerchantRulesCompanion(categoryId: Value<int>(categoryId)));
        await (_db.update(_db.merchants)..where((Merchants m) => m.normalizedKey.equals(rule.pattern)))
            .write(MerchantsCompanion(defaultCategoryId: Value<int?>(categoryId)));
        // Payees with a rule of their own are not this one's.
        final Categorizer c = await load();
        await _sortInto(<int>[
          for (final Txn t in await (_db.select(_db.transactions)
                ..where((Transactions x) => x.categoryId.equals(rule.categoryId) & x.userEdited.equals(false)))
              .get())
            if (_about(rule, t) && c.guess(merchant: t.merchantRaw, vpa: t.counterpartyVpa).categoryId == categoryId) t.id,
        ], categoryId);
      });

  /// New payments to this payee are asked about again. What is sorted stays.
  Future<void> removeRule(MerchantRule rule) => _db.transaction(() async {
        await (_db.delete(_db.merchantRules)..where((MerchantRules r) => r.id.equals(rule.id))).go();
        await (_db.update(_db.merchants)..where((Merchants m) => m.normalizedKey.equals(rule.pattern)))
            .write(const MerchantsCompanion(defaultCategoryId: Value<int?>(null)));
      });

  Future<void> _deleteRule(String key) => (_db.delete(_db.merchantRules)
        ..where((MerchantRules r) =>
            r.origin.equals(RuleOrigin.user.name) & r.matchType.equals(_ruleType(key).name) & r.pattern.equals(key)))
      .go();

  /// Offered first when nothing has been used yet.
  static const List<String> _defaults = <String>['Food & Dining', 'Groceries', 'Shopping'];

  /// The categories to offer as one-tap answers: the most used on expenses
  /// in the last 30 days, topped up with common ones.
  Future<List<Category>> topCategories({int limit = 3}) async {
    final Expression<int> uses = _db.transactions.id.count();
    final List<int> used = await (_db.selectOnly(_db.transactions)
          ..addColumns(<Expression<Object>>[_db.transactions.categoryId, uses])
          ..where(_db.transactions.categoryId.isNotNull() &
              _db.transactions.kind.equals(TxnKind.expense.name) &
              _db.transactions.isHidden.equals(false) &
              _db.transactions.occurredAt.isBiggerOrEqualValue(_now() - 30 * dayMs))
          ..groupBy(<Expression<Object>>[_db.transactions.categoryId])
          ..orderBy(<OrderingTerm>[OrderingTerm.desc(uses), OrderingTerm.asc(_db.transactions.categoryId)])
          ..limit(limit))
        .map((TypedResult r) => r.read(_db.transactions.categoryId)!)
        .get();
    final List<Category> all = await (_db.select(_db.categories)
          ..orderBy(<OrderClauseGenerator<Categories>>[(Categories c) => OrderingTerm.asc(c.sortOrder)]))
        .get();
    final Map<int, Category> byId = <int, Category>{for (final Category c in all) c.id: c};
    return <Category>{
      for (final int id in used) byId[id]!,
      for (final String n in _defaults) ...all.where((Category c) => c.seedKey == n),
    }.take(limit).toList();
  }

  Future<void> _remember(String key, Txn t, int categoryId) async {
    await _deleteRule(key);
    await _db.into(_db.merchantRules).insert(MerchantRulesCompanion.insert(
          matchType: _ruleType(key),
          pattern: key,
          categoryId: categoryId,
          origin: RuleOrigin.user,
          createdAt: _now(),
        ));
    await _db.into(_db.merchants).insert(
          MerchantsCompanion.insert(
            normalizedKey: key,
            // Empty until the user names it.
            displayName: '',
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
