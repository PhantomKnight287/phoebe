import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import '../../domain/funds/funds.dart';
import '../db/database.dart';
import '../db/tables.dart';
import 'accounts_repository.dart';
import 'groups_repository.dart';
import 'transactions_repository.dart';

/// Funds, their entries and balances (plan §7A.2).
class FundBook {
  FundBook(this.funds, this.entries);
  final List<Fund> funds;

  /// Newest first.
  final List<FundEntry> entries;

  Fund? byId(int id) => funds.where((Fund f) => f.id == id).firstOrNull;
  Iterable<FundEntry> of(int fundId) => entries.where((FundEntry e) => e.fundId == fundId);
  int balanceOf(int fundId) => fundBalance(of(fundId).map((FundEntry e) => (e.type, e.amountPaise)));
  int get setAside => funds.fold<int>(0, (int s, Fund f) => s + balanceOf(f.id));

  /// The fund entry that paid for a transaction, if any.
  FundEntry? paidFor(int txnId) => entries.where((FundEntry e) => e.transactionId == txnId).firstOrNull;
}

/// Real money: banks, wallets and cash. Credit cards are owed, not had.
int moneyYouHave(Iterable<AccountSummary> accounts) => accounts
    .where((AccountSummary a) => !a.isCard)
    .fold<int>(0, (int s, AccountSummary a) => s + a.balancePaise);

/// The part of [moneyYouHave] that has to stay in its accounts.
int moneyReserved(Iterable<AccountSummary> accounts) =>
    accounts.fold<int>(0, (int s, AccountSummary a) => s + a.reservedPaise);

/// What funds and spending can draw on.
int moneyYouCanUse(Iterable<AccountSummary> accounts) => moneyYouHave(accounts) - moneyReserved(accounts);

/// "Pay from Travel?" for a payment in the fund's group.
class FundAsk {
  const FundAsk(this.fund, this.payment, this.balance);
  final Fund fund;
  final TxnView payment;
  final int balance;
}

/// Labels on money, not movements of it: nothing here touches an account.
class FundsRepository {
  FundsRepository(this._db, {int Function()? now})
      : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);
  final PhoebeDatabase _db;
  final int Function() _now;

  /// `sync_state` key: payments never to be paid from a fund by asking or
  /// automatically.
  static const String declinedKey = 'fund_declined';

  Future<FundBook> _load() async => FundBook(
        await (_db.select(_db.funds)
              ..where((Funds f) => f.isArchived.equals(false))
              ..orderBy(<OrderClauseGenerator<Funds>>[
                (Funds f) => OrderingTerm.asc(f.sortOrder),
                (Funds f) => OrderingTerm.asc(f.id),
              ]))
            .get(),
        await (_db.select(_db.fundEntries)
              ..orderBy(<OrderClauseGenerator<FundEntries>>[
                (FundEntries e) => OrderingTerm.desc(e.occurredAt),
                (FundEntries e) => OrderingTerm.desc(e.id),
              ]))
            .get(),
      );

  Stream<FundBook> watch() => _db
      .customSelect("SELECT 'funds'", readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.funds, _db.fundEntries})
      .watch()
      .asyncMap((_) => _load());

  Future<int> save({
    int? id,
    required String name,
    required String icon,
    required String colorToken,
    int? targetPaise,
    int? targetDate,
    int? linkedGroupId,
    SpendMode spendMode = SpendMode.ask,
  }) =>
      _db.transaction(() async {
        final String n = name.trim().replaceAll(RegExp(r'\s+'), ' ');
        if (n.isEmpty) throw ArgumentError.value(name, 'name', 'Give the fund a name');
        final List<Fund> all = await _db.select(_db.funds).get();
        if (all.any((Fund f) => f.id != id && f.name.toLowerCase() == n.toLowerCase())) {
          throw ArgumentError.value(name, 'name', 'There is already a fund called "$n"');
        }
        final Fund? old = all.where((Fund f) => f.id == id).firstOrNull;
        final FundsCompanion row = FundsCompanion(
          name: Value<String>(n),
          icon: Value<String>(icon),
          colorToken: Value<String>(colorToken),
          targetPaise: Value<int?>(targetPaise),
          targetDate: Value<int?>(targetPaise == null ? null : targetDate),
          linkedGroupId: Value<int?>(linkedGroupId),
          spendMode: Value<SpendMode>(spendMode),
          // Only payments from here on; never years of old ones.
          linkedAt: Value<int?>(linkedGroupId == null
              ? null
              : (old?.linkedGroupId == linkedGroupId ? old!.linkedAt : null) ?? _now()),
        );
        if (id == null) return _db.into(_db.funds).insert(row.copyWith(sortOrder: Value<int>(all.length)));
        await (_db.update(_db.funds)..where((Funds f) => f.id.equals(id))).write(row);
        return id;
      });

  /// Removes a fund and its history; the money is free again.
  Future<void> delete(int id) => _db.transaction(() async {
        await (_db.update(_db.fundEntries)..where((FundEntries e) => e.counterpartFundId.equals(id)))
            .write(const FundEntriesCompanion(counterpartFundId: Value<int?>(null)));
        await (_db.delete(_db.fundEntries)..where((FundEntries e) => e.fundId.equals(id))).go();
        await (_db.delete(_db.funds)..where((Funds f) => f.id.equals(id))).go();
      });

  Future<void> _entry(int fund, FundEntryType type, int paise, {int? at, int? txn, int? other, String note = ''}) =>
      _db.into(_db.fundEntries).insert(FundEntriesCompanion.insert(
            fundId: fund,
            type: type,
            amountPaise: paise,
            occurredAt: at ?? _now(),
            createdAt: _now(),
            transactionId: Value<int?>(txn),
            counterpartFundId: Value<int?>(other),
            note: Value<String>(note),
          ));

  static void _positive(int paise) {
    if (paise <= 0) throw ArgumentError.value(paise, 'paise', 'Enter an amount');
  }

  Future<void> _enough(int fund, int paise) async {
    _positive(paise);
    if ((await _load()).balanceOf(fund) < paise) {
      throw ArgumentError.value(paise, 'paise', 'There is not that much in this fund');
    }
  }

  Future<void> add(int fund, int paise, {String note = ''}) async {
    _positive(paise);
    await _entry(fund, FundEntryType.deposit, paise, note: note);
  }

  Future<void> takeOut(int fund, int paise) => _db.transaction(() async {
        await _enough(fund, paise);
        await _entry(fund, FundEntryType.withdrawal, paise);
      });

  Future<void> move({required int from, required int to, required int paise}) => _db.transaction(() async {
        await _enough(from, paise);
        await _entry(from, FundEntryType.transferOut, paise, other: to);
        await _entry(to, FundEntryType.transferIn, paise, other: from);
      });

  /// Adds to several funds at once (the salary sheet). Zeros are skipped.
  Future<void> allocate(Map<int, int> amounts) => _db.transaction(() async {
        for (final MapEntry<int, int> e in amounts.entries) {
          if (e.value > 0) await _entry(e.key, FundEntryType.deposit, e.value, note: 'Allocated');
        }
      });

  /// Pays for a transaction from a fund: all of it, or what the fund has.
  /// The expense itself is unchanged and still counts as spending.
  Future<void> pay(int fund, int txnId) => _db.transaction(() async {
        await (_db.delete(_db.fundEntries)..where((FundEntries e) => e.transactionId.equals(txnId))).go();
        final TxnView? t = await TransactionsRepository(_db).watchOne(txnId).first;
        if (t == null) return;
        final int has = (await _load()).balanceOf(fund);
        final int paise = t.spendPaise < has ? t.spendPaise : has;
        if (paise <= 0) return;
        await _entry(fund, FundEntryType.spend, paise, at: t.txn.occurredAt, txn: txnId);
      });

  /// Takes the payment back out of its fund, and leaves it alone from now on.
  Future<void> unpay(int txnId) => _db.transaction(() async {
        await (_db.delete(_db.fundEntries)..where((FundEntries e) => e.transactionId.equals(txnId))).go();
        await decline(txnId);
      });

  Future<Set<int>> _declined() async {
    final SyncStateData? s =
        await (_db.select(_db.syncState)..where((SyncState s) => s.key.equals(declinedKey))).getSingleOrNull();
    return (s?.value ?? '').split(',').map(int.tryParse).nonNulls.toSet();
  }

  Future<void> decline(int txnId) async {
    final Set<int> all = await _declined()..add(txnId);
    await _db.into(_db.syncState).insertOnConflictUpdate(
          SyncStateCompanion.insert(key: declinedKey, value: all.join(',')),
        );
    // The questions watch funds, not this list.
    _db.markTablesUpdated(<TableInfo<Table, dynamic>>{_db.fundEntries});
  }

  /// Payments in a fund's group, since it was linked, that nothing has paid
  /// for and nobody said no to.
  Future<List<FundAsk>> _open(SpendMode mode) async {
    final FundBook book = await _load();
    final List<Fund> funds = book.funds
        .where((Fund f) => f.spendMode == mode && f.linkedGroupId != null && f.linkedAt != null)
        .toList();
    if (funds.isEmpty) return const <FundAsk>[];
    final GroupBook groups = await GroupsRepository(_db).load();
    final Set<int> no = await _declined();
    final int since = funds.map((Fund f) => f.linkedAt!).reduce((int a, int b) => a < b ? a : b);
    final List<TxnView> rows = await TransactionsRepository(_db).watch(from: since).first;
    final Set<int> taken = <int>{};
    return <FundAsk>[
      for (final Fund f in funds)
        if (groups.byId(f.linkedGroupId!) case final Group g)
          for (final TxnView v in rows)
            if (v.txn.occurredAt >= f.linkedAt! &&
                v.spendPaise > 0 &&
                v.txn.direction == TxnDirection.debit &&
                groups.contains(g, v) &&
                book.paidFor(v.txn.id) == null &&
                !no.contains(v.txn.id) &&
                taken.add(v.txn.id))
              FundAsk(f, v, book.balanceOf(f.id)),
    ];
  }

  /// "Pay from this fund?", newest first. A fund with nothing in it does not
  /// ask.
  Stream<List<FundAsk>> watchQuestions() => _db
      .customSelect("SELECT 'fund questions'", readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
        _db.funds, _db.fundEntries, _db.transactions, _db.groups, _db.groupCategories, _db.groupOverrides,
      })
      .watch()
      .asyncMap((_) async => (await _open(SpendMode.ask)).where((FundAsk q) => q.balance > 0).toList());

  /// Funds set to pay by themselves do so, oldest payment first.
  Future<void> applyAutomatic() => _db.transaction(() async {
        for (final FundAsk q in (await _open(SpendMode.auto)).reversed) {
          await pay(q.fund.id, q.payment.txn.id);
        }
      });
}
