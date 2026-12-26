import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/categorize/categorizer.dart';
import '../../domain/enums.dart';
import '../../domain/time.dart';
import '../../domain/transfers/matcher.dart';
import '../db/database.dart';
import '../db/tables.dart';
import 'categorization_repository.dart';
import 'transactions_repository.dart';
import 'transit_repository.dart';

/// "Card bill payment?" with what the Review card needs to ask it.
class BillAsk {
  const BillAsk(this.debit, this.credit);
  final TxnView debit;

  /// The card credit it seems to have paid, if one was seen.
  final TxnView? credit;
}

/// The other side of a linked transaction, for the detail sheet.
class LinkedSide {
  const LinkedSide(this.type, this.other);
  final TransferType type;
  final TxnView? other;
}

/// Applies the transfer matcher (plan §6.1) to stored data, asks about what
/// it cannot be sure of, and undoes links.
class TransfersRepository {
  TransfersRepository(this._db, {int Function()? now})
      : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch),
        _txns = TransactionsRepository(_db, now: now);

  final PhoebeDatabase _db;
  final int Function() _now;
  final TransactionsRepository _txns;

  static const String ownVpasKey = 'own_vpas';

  /// A possible bill with no card side is only asked about while recent.
  static const int askWindowMs = 90 * dayMs;

  Future<String?> _state(String key) async =>
      (await (_db.select(_db.syncState)..where((SyncState s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _setState(String key, String value) =>
      _db.into(_db.syncState).insertOnConflictUpdate(SyncStateCompanion.insert(key: key, value: value));

  /// The user's own UPI ids, lower case.
  Future<Set<String>> ownVpas() async => _split(await _state(ownVpasKey) ?? '');

  static Set<String> _split(String s) =>
      s.toLowerCase().split(RegExp(r'[\s,]+')).where((String v) => v.contains('@')).toSet();

  Future<void> setOwnVpas(String input) => _setState(ownVpasKey, _split(input).join(', '));

  /// Finds and stores new links. Safe to run any number of times.
  Future<void> apply() => _db.transaction(() async {
        final List<Txn> rows =
            await (_db.select(_db.transactions)..where((Transactions t) => t.isHidden.equals(false))).get();
        final List<Account> accounts = await _db.select(_db.accounts).get();
        final Map<int, Category> cats = <int, Category>{
          for (final Category c in await _db.select(_db.categories).get()) c.id: c,
        };
        final List<TransferLink> stored = await _db.select(_db.transferLinks).get();
        final Categorizer categorizer = await CategorizationRepository(_db).load();

        bool isShop(int? category, int confidence) =>
            category != null &&
            confidence >= 70 &&
            (cats[category]?.countsAsSpend ?? true) &&
            cats[category]?.seedKey != 'Transfers';
        bool known(Txn t) {
          if (t.categoryId != null) return isShop(t.categoryId, t.confidence);
          if (t.kind != TxnKind.income) return false;
          final Guess g = categorizer.guess(merchant: t.merchantRaw, vpa: t.counterpartyVpa);
          return isShop(g.categoryId, g.confidence);
        }

        final Map<int, Txn> byId = <int, Txn>{for (final Txn t in rows) t.id: t};
        final MatchResult r = matchTransfers(
          txns: <MatchTxn>[
            for (final Txn t in rows)
              MatchTxn(
                id: t.id,
                accountId: t.accountId,
                direction: t.direction,
                amountPaise: t.amountPaise,
                occurredAt: t.occurredAt,
                kind: t.kind,
                merchant: t.merchantRaw,
                vpa: t.counterpartyVpa,
                refNo: t.refNo,
                userEdited: t.userEdited,
                knownPurchase: known(t),
              ),
          ],
          accounts: <MatchAccount>[
            for (final Account a in accounts) MatchAccount(id: a.id, type: a.type, name: a.name, last4: a.last4, institution: a.institution),
          ],
          links: <MatchLink>[
            for (final TransferLink l in stored) MatchLink(l.outTxnId, l.inTxnId, l.type),
          ],
          ownVpas: await ownVpas(),
        );
        for (final MatchLink l in r.links) {
          await _store(l, MatchedBy.auto);
        }
        for (final (int debit, int wallet) in r.topUps) {
          await _topUp(byId[debit]!, wallet);
        }
        final int recent = _now() - askWindowMs;
        final String questions = jsonEncode(<List<int?>>[
          for (final BillQuestion q in r.questions)
            if ((q.creditId != null || byId[q.debitId]!.occurredAt >= recent) &&
                !(byId[q.debitId]!.categoryId != null && byId[q.debitId]!.confidence == 100))
              <int?>[q.debitId, q.creditId],
        ]);
        if (questions != (await _state(billQuestionsKey) ?? '[]')) {
          await _setState(billQuestionsKey, questions);
          // The "needs a category" list leaves these out, but watches only
          // transactions.
          _db.markTablesUpdated(<TableInfo<Table, dynamic>>{_db.transactions});
        }
      });

  Future<void> _store(MatchLink l, MatchedBy by) async {
    final int completed = l.inId == null
        ? 0
        : await (_db.update(_db.transferLinks)
              ..where((TransferLinks x) =>
                  x.outTxnId.equals(l.outId) & x.inTxnId.isNull() & x.type.equals(l.type.name)))
            .write(TransferLinksCompanion(inTxnId: Value<int?>(l.inId)));
    if (completed == 0) {
      await _db.into(_db.transferLinks).insert(TransferLinksCompanion.insert(
            outTxnId: l.outId,
            inTxnId: Value<int?>(l.inId),
            type: l.type,
            matchedBy: by,
            createdAt: _now(),
          ));
    }
    if (l.type == TransferType.refund) {
      final Txn purchase = await _one(l.outId);
      await _write(l.inId!, TransactionsCompanion(
        kind: const Value<TxnKind>(TxnKind.refund),
        categoryId: Value<int?>(purchase.categoryId),
        confidence: Value<int>(purchase.confidence),
      ));
      return;
    }
    for (final int? id in <int?>[l.outId, l.inId]) {
      if (id != null) await _write(id, _asTransfer);
    }
  }

  static const TransactionsCompanion _asTransfer = TransactionsCompanion(
    kind: Value<TxnKind>(TxnKind.transfer),
    categoryId: Value<int?>(null),
    confidence: Value<int>(0),
  );

  /// The wallet sends no message of its own, so its side is made here.
  Future<void> _topUp(Txn debit, int walletId) async {
    final int n = _now();
    final int leg = await _db.into(_db.transactions).insert(TransactionsCompanion.insert(
          accountId: walletId,
          direction: TxnDirection.credit,
          amountPaise: debit.amountPaise,
          occurredAt: debit.occurredAt,
          kind: TxnKind.transfer,
          merchantRaw: const Value<String>('Top-up'),
          createdAt: n,
          updatedAt: n,
        ));
    await _store(MatchLink(debit.id, leg, TransferType.walletTopup), MatchedBy.auto);
  }

  Future<Txn> _one(int id) => (_db.select(_db.transactions)..where((Transactions t) => t.id.equals(id))).getSingle();

  Future<void> _write(int id, TransactionsCompanion c) =>
      (_db.update(_db.transactions)..where((Transactions t) => t.id.equals(id)))
          .write(c.copyWith(updatedAt: Value<int>(_now())));

  Stream<List<BillAsk>> watchQuestions() =>
      (_db.select(_db.syncState)..where((SyncState s) => s.key.equals(billQuestionsKey)))
          .watchSingleOrNull()
          .map((SyncStateData? s) => s?.value ?? '[]')
          .distinct()
          .asyncMap((String json) async {
        final List<BillAsk> out = <BillAsk>[];
        for (final dynamic pair in jsonDecode(json) as List<dynamic>) {
          final List<dynamic> p = pair as List<dynamic>;
          final TxnView? d = await _txns.watchOne(p[0] as int).first;
          if (d == null) continue;
          out.add(BillAsk(d, p[1] == null ? null : await _txns.watchOne(p[1] as int).first));
        }
        return out..sort((BillAsk a, BillAsk b) => b.debit.txn.occurredAt.compareTo(a.debit.txn.occurredAt));
      });

  Future<void> answerBill(BillAsk q, {required bool isBill}) => _db.transaction(() async {
        if (isBill) {
          await _store(MatchLink(q.debit.txn.id, q.credit?.txn.id, TransferType.ccBill), MatchedBy.user);
        } else {
          await _write(q.debit.txn.id, const TransactionsCompanion(userEdited: Value<bool>(true)));
        }
        await apply();
      });

  /// The user says what kind this is. Marking a transfer also finds its
  /// other side.
  Future<void> setKind(int txnId, TxnKind kind) => _db.transaction(() async {
        await _txns.setKind(txnId, kind);
        await apply();
      });

  Future<TransferLink?> _linkOf(int txnId) => (_db.select(_db.transferLinks)
        ..where((TransferLinks l) => l.outTxnId.equals(txnId) | l.inTxnId.equals(txnId))
        // A purchase can have several refunds; its row shows the first.
        ..limit(1))
      .getSingleOrNull();

  Stream<LinkedSide?> watchLinked(int txnId) => (_db.select(_db.transferLinks)
        ..where((TransferLinks l) => l.outTxnId.equals(txnId) | l.inTxnId.equals(txnId))
        ..limit(1))
      .watchSingleOrNull()
      .asyncMap((TransferLink? l) async {
        if (l == null) return null;
        final int? other = l.outTxnId == txnId ? l.inTxnId : l.outTxnId;
        return LinkedSide(l.type, other == null ? null : await _txns.watchOne(other).first);
      });

  /// Undoes the link [txnId] is part of. Both sides go back to what they
  /// were on their own, and the matcher leaves them alone from now on.
  Future<void> unlink(int txnId) => _db.transaction(() async {
        final TransferLink? l = await _linkOf(txnId);
        if (l == null) return;
        await (_db.delete(_db.transferLinks)..where((TransferLinks x) => x.id.equals(l.id))).go();
        if (l.type != TransferType.refund) {
          await _write(l.outTxnId, const TransactionsCompanion(
            kind: Value<TxnKind>(TxnKind.expense),
            userEdited: Value<bool>(true),
          ));
        }
        if (l.inTxnId == null) return;
        final Txn credit = await _one(l.inTxnId!);
        if (l.type == TransferType.walletTopup && l.matchedBy == MatchedBy.auto) {
          await _txns.delete(credit.id);
          await (_db.delete(_db.transactions)..where((Transactions t) => t.refNo.equals(rechargeFeeRef(l.outTxnId)))).go();
          return;
        }
        final Account a =
            await (_db.select(_db.accounts)..where((Accounts x) => x.id.equals(credit.accountId))).getSingle();
        if (a.type == AccountType.creditCard) {
          // Money into a card is a payment or a refund either way. A bill
          // payment may still belong to another debit, so it stays free.
          if (l.type == TransferType.refund) {
            await _write(credit.id, const TransactionsCompanion(userEdited: Value<bool>(true)));
          }
          return;
        }
        await _write(credit.id, const TransactionsCompanion(
          kind: Value<TxnKind>(TxnKind.income),
          categoryId: Value<int?>(null),
          confidence: Value<int>(0),
          userEdited: Value<bool>(true),
        ));
      });
}
