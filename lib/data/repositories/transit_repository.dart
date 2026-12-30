import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/categorize/normalize.dart';
import '../../domain/enums.dart';
import '../../domain/time.dart';
import '../../domain/transit/one_pune.dart';
import '../../domain/transit/recharge_fee.dart';
import '../db/database.dart';
import '../db/tables.dart';
import 'transactions_repository.dart';

/// What was last read from a metro card, and what it means for its wallet.
class TransitCard {
  const TransitCard({
    required this.accountId,
    required this.lastRideAt,
    required this.chipPaise,
    required this.readAt,
    required this.since,
    required this.loadedPaise,
    this.fee = RechargeFee.onePune,
    this.payees = const <String>{},
    this.paidPaise = 0,
  });

  final int accountId;
  final int lastRideAt;

  /// On the card itself, after its last ride.
  final int chipPaise;
  final int readAt;

  /// Recharges from here on are this wallet's.
  final int since;

  /// Everything seen being put on the card since then.
  final int loadedPaise;
  final RechargeFee fee;

  /// Who recharges were paid to, as `merchantKey` writes them.
  final Set<String> payees;

  /// Recharges known, without their fees. Not stored: worked out on reading.
  final int paidPaise;

  /// Paid for, but not on the card until it is updated at a station.
  int get waitingPaise => paidPaise > loadedPaise ? paidPaise - loadedPaise : 0;

  /// On the card, but Phoebe never saw it paid for.
  int get unexplainedPaise => loadedPaise > paidPaise ? loadedPaise - paidPaise : 0;

  TransitCard copyWith({int? lastRideAt, int? chipPaise, int? readAt, int? loadedPaise, RechargeFee? fee, Set<String>? payees, int? paidPaise}) =>
      TransitCard(
        accountId: accountId,
        lastRideAt: lastRideAt ?? this.lastRideAt,
        chipPaise: chipPaise ?? this.chipPaise,
        readAt: readAt ?? this.readAt,
        since: since,
        loadedPaise: loadedPaise ?? this.loadedPaise,
        fee: fee ?? this.fee,
        payees: payees ?? this.payees,
        paidPaise: paidPaise ?? this.paidPaise,
      );

  String _toJson() => jsonEncode(<String, Object?>{
        'last': lastRideAt, 'chip': chipPaise, 'read': readAt, 'since': since,
        'loaded': loadedPaise, 'fee': fee.toJson(), 'payees': payees.toList(),
      });

  static TransitCard _fromJson(int accountId, String s) {
    final Map<String, dynamic> j = jsonDecode(s) as Map<String, dynamic>;
    return TransitCard(
      accountId: accountId,
      lastRideAt: j['last'] as int,
      chipPaise: j['chip'] as int,
      readAt: j['read'] as int,
      since: j['since'] as int,
      loadedPaise: j['loaded'] as int,
      fee: RechargeFee.fromJson(j['fee'] as Map<String, dynamic>),
      payees: (j['payees'] as List<dynamic>).cast<String>().toSet(),
    );
  }
}

class TapResult {
  const TapResult({required this.accountId, required this.rides, required this.spentPaise, required this.unexplainedPaise});
  final int accountId;

  /// New rides with their times; [spentPaise] also has the older ones.
  final int rides;
  final int spentPaise;
  final int unexplainedPaise;
}

/// `ref_no` of the fee of recharge payment [paymentId], so that undoing the
/// recharge takes its fee along.
String rechargeFeeRef(int paymentId) => 'fee:$paymentId';

const String _statePrefix = 'transit:';

/// Metro cards that have been read, by account id.
Future<Map<int, TransitCard>> loadTransitCards(PhoebeDatabase db) async {
  final List<SyncStateData> rows =
      await (db.select(db.syncState)..where((SyncState s) => s.key.like('$_statePrefix%'))).get();
  final Map<int, TransitCard> out = <int, TransitCard>{};
  for (final SyncStateData r in rows) {
    final TransitCard c = TransitCard._fromJson(int.parse(r.key.substring(_statePrefix.length)), r.value);
    final List<Txn> legs = await (db.select(db.transactions)
          ..where((Transactions t) =>
              t.accountId.equals(c.accountId) & t.isHidden.equals(false) & t.occurredAt.isBiggerOrEqualValue(c.since)))
        .get();
    int paid = 0;
    for (final Txn t in legs) {
      if (t.direction == TxnDirection.credit) paid += t.amountPaise;
      if (t.refNo?.startsWith('fee:') ?? false) paid -= t.amountPaise;
    }
    out[c.accountId] = c.copyWith(paidPaise: paid);
  }
  return out;
}

/// A metro card as a wallet: its rides, from the card itself, and its
/// recharges, from the bank's messages.
class TransitRepository {
  TransitRepository(this._db, {int Function()? now}) : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final PhoebeDatabase _db;
  final int Function() _now;

  /// How far back a recharge can be for its amount alone to give it away.
  static const int amountWindowMs = 45 * dayMs;

  Future<void> _save(TransitCard c) async {
    await _db.into(_db.syncState).insertOnConflictUpdate(
        SyncStateCompanion.insert(key: '$_statePrefix${c.accountId}', value: c._toJson()));
    // The account list does not watch settings, which change all the time.
    _db.markTablesUpdated(<TableInfo<Table, dynamic>>{_db.accounts});
  }

  Future<TransitCard?> byAccount(int accountId) async => (await loadTransitCards(_db))[accountId];

  /// The wallet of the card ending [last4], if it is in Phoebe.
  Future<int?> find(String last4) async {
    final Map<int, TransitCard> cards = await loadTransitCards(_db);
    final List<Account> a = await (_db.select(_db.accounts)
          ..where((Accounts a) =>
              a.id.isIn(cards.keys) & a.last4.equals(last4) & a.isArchived.equals(false)))
        .get();
    return a.firstOrNull?.id;
  }

  Future<void> setFee(int accountId, RechargeFee fee) async {
    final TransitCard? c = await byAccount(accountId);
    if (c != null && c.fee != fee) await _save(c.copyWith(fee: fee));
  }

  /// Takes in what the card ending [last4] remembers. A card not seen before
  /// becomes a wallet. Null if it has no rides to begin with.
  Future<TapResult?> tap(String last4, List<Ride> rides) => _db.transaction(() async {
        if (rides.isEmpty) return null;
        int? id = await find(last4);
        TransitCard? card = id == null ? null : await byAccount(id);
        final CardNews news;
        int from;
        if (card == null) {
          id = await _account(last4);
          from = rides.first.at;
          card = TransitCard(accountId: id, lastRideAt: 0, chipPaise: 0, readAt: _now(), since: 0, loadedPaise: 0);
          await _save(card);
          // Recharges made before Phoebe knew the card say where it started.
          await matchRecharges();
          final List<Txn> paid = await (_db.select(_db.transactions)
                ..where((Transactions t) =>
                    t.accountId.equals(id!) &
                    t.direction.equals(TxnDirection.credit.name) &
                    t.occurredAt.isSmallerThanValue(rides.first.at))
                ..orderBy(<OrderClauseGenerator<Transactions>>[(Transactions t) => OrderingTerm.asc(t.occurredAt)]))
              .get();
          card = (await byAccount(id))!;
          final int start = rides.first.leftPaise + rides.first.farePaise;
          int before = 0;
          for (final Txn t in paid) {
            final Txn? fee = await _feeOfLeg(t.id);
            before += t.amountPaise - (fee?.amountPaise ?? 0);
          }
          if (paid.isNotEmpty) from = paid.first.occurredAt;
          news = CardNews(
            rides: rides,
            earlierPaise: before > start ? before - start : 0,
            loadedPaise: before + loadedBetween(rides),
          );
          card = TransitCard(
            accountId: id, lastRideAt: 0, chipPaise: 0, readAt: 0, since: from, loadedPaise: 0, fee: card.fee, payees: card.payees,
          );
        } else {
          from = card.lastRideAt;
          news = newsSince(rides, lastAt: card.lastRideAt, leftPaise: card.chipPaise, waitingPaise: card.waitingPaise);
        }
        if (news.rides.isNotEmpty) {
          final int? transport = await _category('Transport');
          for (final (int at, int paise) in spreadOverMonths(news.earlierPaise, from: from, to: news.rides.first.at)) {
            await _spend(id!, at, paise, transport, note: _earlierNote(paise, news.rides));
          }
          for (final Ride r in news.rides) {
            if (r.farePaise > 0) await _spend(id!, r.at, r.farePaise, transport);
          }
        }
        await _save(card.copyWith(
          lastRideAt: rides.last.at,
          chipPaise: rides.last.leftPaise,
          readAt: _now(),
          loadedPaise: card.loadedPaise + news.loadedPaise,
        ));
        await matchRecharges();
        return TapResult(
          accountId: id!,
          rides: news.rides.length,
          spentPaise: news.earlierPaise + news.rides.fold<int>(0, (int s, Ride r) => s + r.farePaise),
          unexplainedPaise: (await byAccount(id))!.unexplainedPaise,
        );
      });

  /// How many rides that was, when the usual fare divides it exactly.
  static String _earlierNote(int paise, List<Ride> rides) {
    final Map<int, int> count = <int, int>{};
    for (final Ride r in rides) {
      count[r.farePaise] = (count[r.farePaise] ?? 0) + 1;
    }
    final int usual = count.keys.reduce((int a, int b) => count[b]! > count[a]! ? b : a);
    if (usual > 0 && paise % usual == 0) {
      final int n = paise ~/ usual;
      return n == 1 ? '1 earlier ride, day not known' : '$n earlier rides, days not known';
    }
    return 'Earlier rides, days not known';
  }

  Future<int> _account(String last4) async {
    final Account? have = await (_db.select(_db.accounts)
          ..where((Accounts a) =>
              a.last4.equals(last4) & a.type.equals(AccountType.wallet.name) & a.isArchived.equals(false))
          ..limit(1))
        .getSingleOrNull();
    return have?.id ??
        await _db.into(_db.accounts).insert(AccountsCompanion.insert(
              name: 'One Pune card',
              type: AccountType.wallet,
              last4: Value<String?>(last4),
              sortOrder: const Value<int>(1000),
            ));
  }

  Future<int?> _category(String seed) async => (await (_db.select(_db.categories)
            ..where((Categories c) => c.seedKey.equals(seed))
            ..limit(1))
          .getSingleOrNull())
      ?.id;

  Future<int> _spend(int account, int at, int paise, int? category, {String note = ''}) =>
      _db.into(_db.transactions).insert(TransactionsCompanion.insert(
            accountId: account,
            direction: TxnDirection.debit,
            amountPaise: paise,
            occurredAt: at,
            kind: TxnKind.expense,
            merchantRaw: const Value<String>('Pune Metro'),
            categoryId: Value<int?>(category),
            note: Value<String>(note),
            createdAt: _now(),
            updatedAt: _now(),
          ));

  Future<Txn?> _feeOfLeg(int leg) async {
    final TransferLink? l =
        await (_db.select(_db.transferLinks)..where((TransferLinks l) => l.inTxnId.equals(leg))..limit(1)).getSingleOrNull();
    if (l == null) return null;
    return (_db.select(_db.transactions)..where((Transactions t) => t.refNo.equals(rechargeFeeRef(l.outTxnId)))..limit(1))
        .getSingleOrNull();
  }

  static final RegExp _cardPayee = RegExp(r'\bone pune\b.*\bncmc\b', caseSensitive: false);

  /// Finds the bank payments that were recharges: by who was paid, or, for
  /// money the card shows but nobody explained, by the exact amount with its
  /// fee. Payments the user has edited are left alone. Safe to repeat.
  Future<void> matchRecharges() async {
    for (final TransitCard c in (await loadTransitCards(_db)).values) {
      final Set<int> linked = <int>{
        for (final TransferLink l in await _db.select(_db.transferLinks).get()) l.outTxnId,
      };
      final List<Txn> payments = (await (_db.select(_db.transactions)
                ..where((Transactions t) =>
                    t.accountId.equals(c.accountId).not() &
                    t.direction.equals(TxnDirection.debit.name) &
                    t.kind.equals(TxnKind.expense.name) &
                    t.userEdited.equals(false) &
                    t.isHidden.equals(false) &
                    t.occurredAt.isBiggerOrEqualValue(c.since)))
              .get())
          .where((Txn t) => !linked.contains(t.id))
          .toList();
      final Set<int> done = <int>{};
      for (final Txn t in payments) {
        final bool card = _cardPayee.hasMatch(t.merchantRaw);
        final String key = merchantKey(t.merchantRaw, t.counterpartyVpa);
        if (!card && !c.payees.contains(key)) continue;
        final ({int load, int fee})? s = c.fee.split(t.amountPaise, toTheCard: card);
        if (s == null) continue;
        await _recharge(c.accountId, t, s.fee);
        done.add(t.id);
      }
      final TransitCard now = (await byAccount(c.accountId))!;
      if (now.waitingPaise > 0) await _feeTakenOut(now);
      if (now.unexplainedPaise == 0) continue;
      // What it cost, if it is what put that on the card: the fee added or taken out.
      int? feeOf(Txn t) {
        final ({int load, int fee})? s = c.fee.split(t.amountPaise, toTheCard: false);
        if (s?.load == now.unexplainedPaise) return s!.fee;
        final int fee = t.amountPaise - now.unexplainedPaise;
        final bool whole = t.amountPaise >= 5000 && t.amountPaise % 1000 == 0;
        return whole && fee > 0 && fee == c.fee.inside(t.amountPaise) ? fee : null;
      }

      final List<Txn> exact = payments
          .where((Txn t) =>
              !done.contains(t.id) &&
              t.occurredAt >= _now() - amountWindowMs &&
              t.occurredAt <= now.lastRideAt &&
              feeOf(t) != null)
          .toList();
      if (exact.length != 1) continue;
      final Txn t = exact.single;
      await _recharge(c.accountId, t, feeOf(t)!);
      final String key = merchantKey(t.merchantRaw, t.counterpartyVpa);
      if (key.isNotEmpty) await _save(now.copyWith(payees: <String>{...now.payees, key}));
    }
  }

  /// A round payment to the card is taken for a recharge without a fee, until
  /// the card shows less than was paid. If exactly the fee is missing, it was
  /// taken out: it belongs to the newest such recharge the card has seen.
  Future<void> _feeTakenOut(TransitCard c) async {
    final List<Txn> legs = await (_db.select(_db.transactions)
          ..where((Transactions t) =>
              t.accountId.equals(c.accountId) &
              t.direction.equals(TxnDirection.credit.name) &
              t.isHidden.equals(false) &
              t.occurredAt.isBetweenValues(c.since, c.lastRideAt))
          ..orderBy(<OrderClauseGenerator<Transactions>>[(Transactions t) => OrderingTerm.desc(t.occurredAt)]))
        .get();
    for (final Txn leg in legs) {
      if (leg.amountPaise % 1000 != 0 || c.fee.inside(leg.amountPaise) != c.waitingPaise) continue;
      final TransferLink? link =
          await (_db.select(_db.transferLinks)..where((TransferLinks l) => l.inTxnId.equals(leg.id))..limit(1)).getSingleOrNull();
      if (link == null || await _feeOfLeg(leg.id) != null) continue;
      return _addFee(c.accountId, link.outTxnId, leg.occurredAt, c.waitingPaise);
    }
  }

  Future<void> _addFee(int wallet, int paymentId, int at, int fee) async {
    await _db.into(_db.transactions).insert(TransactionsCompanion.insert(
          accountId: wallet,
          direction: TxnDirection.debit,
          amountPaise: fee,
          occurredAt: at,
          kind: TxnKind.fee,
          merchantRaw: const Value<String>('Recharge fee'),
          categoryId: Value<int?>(await _category('Fees & Charges')),
          refNo: Value<String?>(rechargeFeeRef(paymentId)),
          createdAt: _now(),
          updatedAt: _now(),
        ));
  }

  /// [payment] put money on the card: a transfer, except for its [fee].
  Future<void> _recharge(int wallet, Txn payment, int fee) async {
    final int n = _now();
    final int leg = await _db.into(_db.transactions).insert(TransactionsCompanion.insert(
          accountId: wallet,
          direction: TxnDirection.credit,
          amountPaise: payment.amountPaise,
          occurredAt: payment.occurredAt,
          kind: TxnKind.transfer,
          merchantRaw: const Value<String>('Recharge'),
          createdAt: n,
          updatedAt: n,
        ));
    if (fee > 0) await _addFee(wallet, payment.id, payment.occurredAt, fee);
    await _db.into(_db.transferLinks).insert(TransferLinksCompanion.insert(
          outTxnId: payment.id,
          inTxnId: Value<int?>(leg),
          type: TransferType.walletTopup,
          matchedBy: MatchedBy.auto,
          createdAt: n,
        ));
    await (_db.update(_db.transactions)..where((Transactions t) => t.id.equals(payment.id))).write(TransactionsCompanion(
      kind: const Value<TxnKind>(TxnKind.transfer),
      categoryId: const Value<int?>(null),
      confidence: const Value<int>(0),
      updatedAt: Value<int>(n),
    ));
  }

  /// The user says [loadPaise] was put on the card, paid from [bankId]. The
  /// fee is worked out.
  Future<void> addRecharge(int accountId, {required int loadPaise, required int bankId}) => _db.transaction(() async {
        final TransitCard c = (await byAccount(accountId))!;
        final int fee = c.fee.forLoad(loadPaise);
        final int id = await TransactionsRepository(_db, now: _now).add(NewTransaction(
          accountId: bankId,
          direction: TxnDirection.debit,
          amountPaise: loadPaise + fee,
          occurredAt: c.lastRideAt,
          kind: TxnKind.transfer,
          merchant: 'One Pune card recharge',
        ));
        await _recharge(accountId, await (_db.select(_db.transactions)..where((Transactions t) => t.id.equals(id))).getSingle(), fee);
      });
}
