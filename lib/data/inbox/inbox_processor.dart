import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';

import '../../domain/categorize/categorizer.dart';
import '../../domain/categorize/normalize.dart';
import '../../domain/categorize/seed_rules.dart';
import '../../domain/credit/foreign.dart';
import '../../domain/dedup/dedup.dart';
import '../../domain/enums.dart';
import '../../domain/parsing/bill.dart';
import '../../domain/parsing/parsed_txn.dart';
import '../../domain/parsing/raw_message.dart';
import '../../domain/parsing/registry.dart';
import '../db/database.dart';
import '../db/tables.dart';
import '../repositories/card_facts.dart';
import '../repositories/categorization_repository.dart';
import '../repositories/raw_events_repository.dart';
import '../repositories/transactions_repository.dart';
import '../repositories/transfers_repository.dart';
import '../repositories/transit_repository.dart';
import 'raw_inbox_source.dart';

/// What the last processing run did, shown in the debug inbox.
class RunSummary {
  const RunSummary({required this.at, required this.processed, required this.failed, this.error});
  final int at;
  final int processed;
  final int failed;
  final String? error;

  String toJson() => jsonEncode(<String, Object?>{'at': at, 'processed': processed, 'failed': failed, 'error': error});

  static RunSummary? fromJson(String? s) {
    if (s == null) return null;
    try {
      final Map<String, dynamic> m = jsonDecode(s) as Map<String, dynamic>;
      return RunSummary(
        at: m['at'] as int,
        processed: m['processed'] as int,
        failed: m['failed'] as int,
        error: m['error'] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}

/// What an import did, for the user.
class ImportResult {
  const ImportResult({
    required this.added,
    required this.alreadyImported,
    required this.newTransactions,
    required this.merged,
    required this.unresolved,
  });

  /// Rows stored for the first time.
  final int added;

  /// Rows seen in an earlier import (same content), skipped.
  final int alreadyImported;
  final int newTransactions;

  /// Rows that matched a transaction already in the app.
  final int merged;

  /// Rows that could not be placed (left in the debug inbox).
  final int unresolved;
}

/// The plan §6 pipeline: drain, parse, resolve the account, dedupe,
/// categorise, store, then match transfers and refunds.
///
/// Safe to run twice and to be killed mid-way: each event is handled in its
/// own database transaction, and an event that already has a transaction is
/// never given another.
class InboxProcessor {
  InboxProcessor(
    this._db,
    this._registry, {
    int Function()? now,
    this.lockPatience = const Duration(milliseconds: lockStaleMs + 10 * 1000),
    this.lockPoll = const Duration(seconds: 2),
  })  : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch),
        _raw = RawEventsRepository(_db),
        _txns = TransactionsRepository(_db, now: now),
        _cats = CategorizationRepository(_db, now: now),
        _transfers = TransfersRepository(_db, now: now);

  static const String lockKey = 'inbox_lock';

  /// Set when an account changes; the next run that gets the lock reads
  /// failed events again, even if the change's own retry found it busy.
  static const String accountsChangedKey = 'accounts_changed';

  /// How long [whenFree] waits for a busy run. Longer than [lockStaleMs], so
  /// a killed run's lock goes stale and is taken over within it.
  final Duration lockPatience;

  /// How often [whenFree] looks again.
  final Duration lockPoll;

  /// The parser ids the last run used. When it changes (an app update with
  /// new or fixed parsers), every unparsed event is read again.
  static const String parserSetKey = 'parser_set';

  /// The seed dictionary version last applied to stored transactions.
  static const String seedRulesKey = 'seed_rules';

  /// Set once transactions stored before available limits and balances were
  /// kept have been looked at again.
  static const String limitsReadKey = 'balances_read';

  /// Bump when account resolution changes, so failed events are retried.
  static const int resolverVersion = 6;

  /// A run refreshes its lock as it goes; a lock not refreshed for this long
  /// belongs to a run that was killed (force-stop, app update) and is taken
  /// over.
  static const int lockStaleMs = 90 * 1000;

  static const String lastRunKey = 'last_run';

  static Future<RunSummary?> lastRun(PhoebeDatabase db) async => RunSummary.fromJson(
        (await (db.select(db.syncState)..where((SyncState s) => s.key.equals(lastRunKey))).getSingleOrNull())?.value,
      );

  /// Identifies this processor's lock among isolates and processes.
  final String _owner = '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 30)}';
  int _lastBeat = 0;

  final PhoebeDatabase _db;
  final ParserRegistry _registry;
  final int Function() _now;
  final RawEventsRepository _raw;
  final TransactionsRepository _txns;
  final CategorizationRepository _cats;
  final TransfersRepository _transfers;

  /// Drain [inbox], then process everything pending. False if another run
  /// holds the lock.
  Future<bool> run(RawInboxSource inbox) => _locked(() async {
        await drain(inbox);
        await _retryIfParsersChanged();
        await processPending();
      }, summarise: true);

  /// Runs [op], one of the locked operations, until it gets the lock: for
  /// a person waiting on a button, where "busy" must not look like "done".
  /// False if a run was still busy after [lockPatience].
  Future<bool> whenFree(Future<bool> Function(InboxProcessor p) op) async {
    final Stopwatch waited = Stopwatch()..start();
    while (true) {
      if (await op(this)) return true;
      if (waited.elapsed >= lockPatience) return false;
      await Future<void>.delayed(lockPoll);
    }
  }

  /// Reads failed events again if an account changed since the last look.
  /// Every locked operation ends with this, so a change made while a run is
  /// busy is picked up by that run.
  Future<void> _retryIfAccountsChanged() async {
    while (true) {
      final int cleared = await (_db.delete(_db.syncState)
            ..where((SyncState s) => s.key.equals(accountsChangedKey)))
          .go();
      if (cleared == 0) return;
      // Cleared before the reset: a change after this point marks it again,
      // and the loop looks again.
      await _raw.resetFailed();
      await processPending();
    }
  }

  Future<void> _retryIfParsersChanged() async {
    final String current = '${<String>[..._registry.parserIds, ..._registry.billParserIds].join(',')}|resolver:$resolverVersion';
    final SyncStateData? stored = await (_db.select(_db.syncState)
          ..where((SyncState s) => s.key.equals(parserSetKey)))
        .getSingleOrNull();
    if (stored?.value == current) return;
    await _raw.resetUnparsed(from: 0);
    await _db.into(_db.syncState).insertOnConflictUpdate(
          SyncStateCompanion.insert(key: parserSetKey, value: current),
        );
  }

  /// Re-runs the current parsers over unparsed events since [from] (UTC
  /// millis). Running it twice changes nothing.
  Future<bool> reprocess({required int from}) => _locked(() async {
        await _raw.resetUnparsed(from: from);
        await processPending();
      });

  /// Tries failed events again after an account changed. Ignored ones (OTPs,
  /// promos) do not depend on accounts, and there are thousands of them.
  /// Marks the change first: if a run is busy, it does this as it finishes.
  Future<bool> retryFailed() async {
    await _db.into(_db.syncState).insertOnConflictUpdate(
          SyncStateCompanion.insert(key: accountsChangedKey, value: '${_now()}'),
        );
    return _locked(() async {});
  }

  Future<bool> reprocessOne(int rawEventId) => _locked(() async {
        await _raw.resetOne(rawEventId);
        await processPending();
      });

  /// Stores imported messages (e.g. Axio export rows) as raw events and
  /// processes them like captured ones, so they dedupe against SMS.
  Future<ImportResult> importMessages(List<RawMessage> messages) async {
    ImportResult? result;
    final bool ran = await _locked(() async {
      final int before = await _txnCount();
      final List<int> fresh = <int>[];
      int old = 0;
      await _db.transaction(() async {
        for (final RawMessage m in messages) {
          final (int id, bool isNew) = await _raw.insertIfNew(m);
          if (isNew) {
            fresh.add(id);
          } else {
            old++;
          }
        }
      });
      await processPending();
      final int created = await _txnCount() - before;
      final List<RawEvent> done = fresh.isEmpty
          ? const <RawEvent>[]
          : await (_db.select(_db.rawEvents)..where((RawEvents r) => r.id.isIn(fresh))).get();
      final int parsed = done.where((RawEvent e) => e.status == RawStatus.parsed).length;
      result = ImportResult(
        added: fresh.length,
        alreadyImported: old,
        newTransactions: created,
        merged: parsed - created,
        unresolved: done.where((RawEvent e) => e.status != RawStatus.parsed).length,
      );
    });
    if (!ran) throw StateError('Processing is already running; try again in a moment');
    return result!;
  }

  Future<int> _txnCount() async {
    final Expression<int> n = _db.transactions.id.count();
    return (await (_db.selectOnly(_db.transactions)..addColumns(<Expression<Object>>[n])).getSingle()).read(n) ?? 0;
  }

  /// The category for a transaction of [kind], and how sure we are. A user
  /// rule wins, then the [named] category the message came with, then the
  /// rest of plan §7.2.
  Guess _guess(Categorizer c, {required TxnKind kind, required String merchant, String? vpa, String? named}) {
    final int? own = c.categoryIds[named];
    final Guess g = CategorizationRepository.guessedKinds.contains(kind)
        ? c.guess(merchant: merchant, vpa: vpa)
        : Guess.none;
    return own != null && g.confidence < 100 ? Guess(own, sourceConfidence) : g;
  }

  Future<void> _applyNewSeedRules() async {
    final SyncStateData? stored =
        await (_db.select(_db.syncState)..where((SyncState s) => s.key.equals(seedRulesKey))).getSingleOrNull();
    if (stored?.value == '$seedRulesVersion') return;
    await _cats.categorizeMissing();
    await _db.into(_db.syncState).insertOnConflictUpdate(
          SyncStateCompanion.insert(key: seedRulesKey, value: '$seedRulesVersion'),
        );
  }

  Future<void> _readOldLimits() async {
    final SyncStateData? done =
        await (_db.select(_db.syncState)..where((SyncState s) => s.key.equals(limitsReadKey))).getSingleOrNull();
    if (done != null) return;
    final List<TypedResult> rows = await (_db.select(_db.transactionSources).join(<Join>[
      innerJoin(_db.rawEvents, _db.rawEvents.id.equalsExp(_db.transactionSources.rawEventId)),
      innerJoin(_db.transactions, _db.transactions.id.equalsExp(_db.transactionSources.transactionId)),
    ])
          ..where(_db.transactions.availableLimitPaise.isNull() &
              _db.transactions.availableBalancePaise.isNull() &
              _db.rawEvents.source.equals(RawSource.sms.name) &
              (_db.rawEvents.body.lower().like('%limit%') | _db.rawEvents.body.lower().like('%bal%'))))
        .get();
    await _db.transaction(() async {
      for (final TypedResult r in rows) {
        final RawEvent e = r.readTable(_db.rawEvents);
        final ParseOutcome o = _registry.run(RawMessage(
            source: e.source, origin: e.origin, receivedAt: e.receivedAt, title: e.title, body: e.body));
        if (o is! Parsed || (o.txn.availableLimitPaise ?? o.txn.availableBalancePaise) == null) continue;
        await (_db.update(_db.transactions)
              ..where((Transactions t) => t.id.equals(r.read(_db.transactionSources.transactionId)!)))
            .write(TransactionsCompanion(
          availableLimitPaise: Value<int?>(o.txn.availableLimitPaise),
          availableBalancePaise: Value<int?>(o.txn.availableBalancePaise),
        ));
      }
      await _db.into(_db.syncState).insertOnConflictUpdate(
            SyncStateCompanion.insert(key: limitsReadKey, value: 'true'),
          );
    });
  }

  /// Moves inbox rows into `raw_events`; returns how many were new. Rows are
  /// deleted from the inbox only after they are committed here.
  Future<int> drain(RawInboxSource inbox) async {
    int fresh = 0;
    while (true) {
      final List<InboxRow> rows = await inbox.read();
      if (rows.isEmpty) return fresh;
      await _db.transaction(() async {
        for (final InboxRow r in rows) {
          final (int _, bool isNew) = await _raw.insertIfNew(RawMessage(
            source: r.source,
            origin: r.origin,
            receivedAt: r.receivedAt,
            title: r.title,
            body: r.body,
          ));
          if (isNew) fresh++;
        }
      });
      await inbox.delete(<int>[for (final InboxRow r in rows) r.id]);
    }
  }

  int _processed = 0;
  int _failedHere = 0;

  /// Events committed together. One commit each is slow on a phone; a run
  /// that is killed redoes at most this many.
  static const int batchSize = 50;

  /// Processes every pending event. Each has its own nested transaction, so
  /// an error undoes and fails only that event and never stops the rest.
  Future<void> processPending() async {
    await _applyNewSeedRules();
    await _readOldLimits();
    _knownAs.clear();
    final Categorizer categorizer = await _cats.load();
    _unplaced.clear();
    await _processAll(await _raw.pending(), categorizer);
    // Messages that name a card only as "Pixel Play" may have come before the
    // one that says which card that is. Now that all are read, try again.
    final List<RawEvent> again = _unplaced.toList();
    _unplaced.clear();
    _knownAs.clear();
    await _processAll(again, categorizer);
    await _transfers.apply();
    await learnFromBank(_db);
    await TransitRepository(_db, now: _now).matchRecharges();
  }

  /// Events whose card product nobody knew yet, in this pass.
  final List<RawEvent> _unplaced = <RawEvent>[];

  Future<void> _processAll(List<RawEvent> pending, Categorizer categorizer) async {
    for (int i = 0; i < pending.length; i += batchSize) {
      await _db.transaction(() async {
        for (final RawEvent e in pending.skip(i).take(batchSize)) {
          try {
            await _db.transaction(() => _processOne(e, categorizer));
          } catch (err) {
            _failedHere++;
            await _raw.mark(e.id, RawStatus.failed, error: 'Internal error: $err', at: _now());
          }
          _processed++;
        }
      });
      await _heartbeat();
    }
  }

  Future<void> _heartbeat() async {
    final int at = _now();
    if (at - _lastBeat < 10000) return;
    _lastBeat = at;
    await (_db.update(_db.syncState)..where((SyncState s) => s.key.equals(lockKey) & s.value.like('$_owner|%')))
        .write(SyncStateCompanion(value: Value<String>('$_owner|$at')));
  }

  Future<void> _processOne(RawEvent e, Categorizer categorizer) async {
    final int at = _now();
    final TransactionSource? linked = await (_db.select(_db.transactionSources)
          ..where((TransactionSources s) => s.rawEventId.equals(e.id))
          ..limit(1))
        .getSingleOrNull();
    if (linked != null) {
      await _raw.mark(e.id, RawStatus.parsed, parserId: e.parserId, at: at);
      return;
    }

    final ParseOutcome outcome = _registry.run(RawMessage(
      source: e.source,
      origin: e.origin,
      receivedAt: e.receivedAt,
      title: e.title,
      body: e.body,
    ));
    switch (outcome) {
      case Billed(:final CardBill bill, :final String parserId):
        await _storeBill(e, bill, parserId, at);
      case Ignored(:final String reason):
        await _raw.mark(e.id, RawStatus.ignored, parserId: reason, at: at);
      case Unhandled(:final String error):
        await _raw.mark(e.id, RawStatus.failed, error: error, at: at);
      case Parsed(txn: final ParsedTxn read, :final String parserId):
        ParsedTxn txn = read;
        final (Account? account, String? why) = await _resolveAccount(txn, parserId);
        if (account == null) {
          if (txn.accountLast4 == null && txn.cardProduct != null) _unplaced.add(e);
          await _raw.mark(e.id, RawStatus.failed, parserId: parserId, error: why, at: at);
          return;
        }
        if (txn.foreignCurrency != null) {
          final ParsedTxn? priced = await _price(account, txn);
          if (priced == null) {
            await _raw.mark(e.id, RawStatus.failed,
                parserId: parserId, error: 'No rupee amount, and no rate for ${txn.foreignCurrency}', at: at);
            return;
          }
          txn = priced;
        }
        final Txn? existing = txn.foreignCurrency != null
            ? await _samePurchaseAbroad(account, txn, parserId)
            : await _findSame(account, txn, parserId);
        if (existing != null) {
          await _attach(existing, txn, e.id, categorizer);
        } else {
          final Guess g = _guess(
            categorizer,
            kind: txn.kind ?? TransactionsRepository.parsedKind(account.type, txn),
            merchant: txn.merchantRaw ?? '',
            vpa: txn.vpa,
            named: txn.category,
          );
          await _txns.addParsed(account, txn, rawEventId: e.id, categoryId: g.categoryId, confidence: g.confidence);
        }
        await _raw.mark(e.id, RawStatus.parsed, parserId: parserId, at: at);
    }
  }

  /// Keeps what a bill says is owed, on its card.
  Future<void> _storeBill(RawEvent e, CardBill bill, String parserId, int at) async {
    final String? last4 = bill.last4;
    final bool closed = last4 != null && ((await (_db.select(_db.accounts)..where((Accounts a) => a.last4.equals(last4))).get())
        .where((Account a) => a.type == AccountType.creditCard)
        .fold<bool?>(null, (bool? all, Account a) => (all ?? true) && a.isArchived) ??
        false);
    if (closed) {
      await _raw.mark(e.id, RawStatus.ignored, parserId: parserId, at: at);
      return;
    }
    final (Account? card, String? why) = await _resolveAccount(
      ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: bill.totalPaise,
        occurredAt: e.receivedAt,
        accountLast4: last4,
        cardProduct: bill.cardProduct,
        instrument: InstrumentHint.creditCard,
        institution: bill.institution,
      ),
      parserId,
    );
    if (card == null) {
      if (last4 == null) _unplaced.add(e);
      await _raw.mark(e.id, RawStatus.failed, parserId: parserId, error: why, at: at);
      return;
    }
    // The same bill comes by SMS and email, and sometimes again a day later.
    // It says what was owed the first time; a payment since still counts.
    final List<int> cards = card.creditLineId == null
        ? <int>[card.id]
        : (await (_db.select(_db.accounts)..where((Accounts a) => a.creditLineId.equals(card.creditLineId!))).get())
            .map((Account a) => a.id)
            .toList();
    final OwedMarkRow? same = bill.dueAt == null
        ? null
        : await (_db.select(_db.owedMarks)
              ..where((OwedMarks m) =>
                  m.accountId.isIn(cards) &
                  m.rawEventId.isNotNull() &
                  m.owedPaise.equals(bill.totalPaise) &
                  m.dueAt.equals(bill.dueAt!))
              ..limit(1))
            .getSingleOrNull();
    if (same != null) {
      if (e.receivedAt < same.at) {
        await (_db.update(_db.owedMarks)..where((OwedMarks m) => m.id.equals(same.id)))
            .write(OwedMarksCompanion(at: Value<int>(e.receivedAt)));
      }
      await _raw.mark(e.id, RawStatus.parsed, parserId: parserId, at: at);
      return;
    }
    await _db.into(_db.owedMarks).insert(
          OwedMarksCompanion.insert(
            accountId: card.id,
            rawEventId: Value<int?>(e.id),
            at: e.receivedAt,
            owedPaise: bill.totalPaise,
            dueAt: Value<int?>(bill.dueAt),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await _raw.mark(e.id, RawStatus.parsed, parserId: parserId, at: at);
  }

  static bool _sameShop(Txn t, ParsedTxn p) =>
      (t.occurredAt - p.occurredAt).abs() <= dedupWindowMs &&
      merchantKey(t.merchantRaw, t.counterpartyVpa) == merchantKey(p.merchantRaw ?? '', p.vpa);

  /// Fills in the rupees of a foreign payment: what the card's available
  /// limit fell by since the last message that stated it, or an estimate.
  Future<ParsedTxn?> _price(Account account, ParsedTxn t) async {
    final String cur = t.foreignCurrency!;
    final int minor = t.foreignMinor!;
    final String shown = '$cur ${minor ~/ 100}.${(minor % 100).toString().padLeft(2, '0')}';
    final String rateKey = 'fx_$cur';

    int? drop;
    if (t.availableLimitPaise != null) {
      final List<int> cards = account.creditLineId == null
          ? <int>[account.id]
          : await (_db.select(_db.accounts)..where((Accounts a) => a.creditLineId.equals(account.creditLineId!)))
              .map((Account a) => a.id)
              .get();
      final List<Txn> before = (await (_db.select(_db.transactions)
                ..where((Transactions x) =>
                    x.accountId.isIn(cards) &
                    x.isHidden.equals(false) &
                    x.occurredAt.isSmallerOrEqualValue(t.occurredAt + dedupWindowMs))
                ..orderBy(<OrderClauseGenerator<Transactions>>[
                  (Transactions x) => OrderingTerm.desc(x.occurredAt),
                  (Transactions x) => OrderingTerm.desc(x.id),
                ]))
              .get())
          // The same purchase from another source is not a step in between.
          .where((Txn x) => x.availableLimitPaise != null || !_sameShop(x, t))
          .toList();
      int moved = 0;
      for (final Txn x in before) {
        if (x.availableLimitPaise != null) {
          drop = x.availableLimitPaise! + moved - t.availableLimitPaise!;
          break;
        }
        moved += x.direction == TxnDirection.debit ? -x.amountPaise : x.amountPaise;
      }
    }
    final int? exact = rupeesFromDrop(cur, minor, drop);
    if (exact != null) {
      await _db.into(_db.syncState).insertOnConflictUpdate(
            SyncStateCompanion.insert(key: rateKey, value: '${(exact * 100 / minor).round()}'),
          );
      return t.inRupees(exact, note: shown);
    }
    final SyncStateData? last =
        await (_db.select(_db.syncState)..where((SyncState s) => s.key.equals(rateKey))).getSingleOrNull();
    final int? guess = estimateRupees(cur, minor, lastRate: int.tryParse(last?.value ?? ''));
    return guess == null ? null : t.inRupees(guess, note: '$shown, rupees estimated');
  }

  /// Another source's record of this foreign purchase: it converted the
  /// amount its own way, so it is close rather than equal. Ours comes from
  /// the bank, so it replaces theirs.
  Future<Txn?> _samePurchaseAbroad(Account account, ParsedTxn t, String parserId) async {
    final List<Txn> near = await (_db.select(_db.transactions)
          ..where((Transactions x) =>
              x.accountId.equals(account.id) &
              x.direction.equals(t.direction.name) &
              x.occurredAt.isBetweenValues(t.occurredAt - dedupWindowMs, t.occurredAt + dedupWindowMs)))
        .get();
    for (final Txn x in near) {
      if (!_sameShop(x, t) || (x.amountPaise - t.amountPaise).abs() * 10 > t.amountPaise) continue;
      // The same format twice is a second purchase (see dedup.dart).
      final List<String> sources = await _sourceParsers(x.id);
      if (sources.isEmpty || sources.contains(parserId)) continue;
      if (!x.userEdited && !t.note!.endsWith('estimated')) {
        await (_db.update(_db.transactions)..where((Transactions y) => y.id.equals(x.id)))
            .write(TransactionsCompanion(amountPaise: Value<int>(t.amountPaise)));
      }
      return x;
    }
    return null;
  }

  /// An existing parsed transaction this message is another sighting of
  /// (plan §6 step 3), closest in time first.
  Future<Txn?> _findSame(Account account, ParsedTxn t, String parserId) async {
    final List<Txn> candidates = await (_db.select(_db.transactions)
          ..where((Transactions x) =>
              x.accountId.equals(account.id) &
              x.direction.equals(t.direction.name) &
              x.amountPaise.equals(t.amountPaise) &
              x.occurredAt.isBetweenValues(t.occurredAt - cardBillWindowMs, t.occurredAt + cardBillWindowMs)))
        .get();
    if (candidates.isEmpty) return null;
    candidates.sort((Txn a, Txn b) =>
        (a.occurredAt - t.occurredAt).abs().compareTo((b.occurredAt - t.occurredAt).abs()));
    final bool importRow = parserId.startsWith('statement.');
    final Sighting incoming = Sighting(
      occurredAt: t.occurredAt,
      refNo: t.refNo,
      parserIds: <String>{parserId},
      cardBill: t.looksLikeCardBillPayment,
      isImportRow: importRow,
    );
    for (final Txn c in candidates) {
      final List<String> sources = await _sourceParsers(c.id);
      if (sources.isEmpty) continue; // manual entries are never merged
      final int imported = sources.where((String p) => p.startsWith('statement.')).length;
      final Sighting known = Sighting(
        occurredAt: c.occurredAt,
        refNo: c.refNo,
        parserIds: sources.toSet(),
        cardBill: c.kind == TxnKind.transfer && c.direction == TxnDirection.credit,
        capturedSources: sources.length - imported,
        importedRows: imported,
      );
      if (sameTransaction(known, incoming)) return c;
    }
    return null;
  }

  /// Parser ids of every source of a transaction (one per raw event).
  Future<List<String>> _sourceParsers(int txnId) async {
    final List<TypedResult> rows = await (_db.select(_db.transactionSources).join(<Join>[
      innerJoin(_db.rawEvents, _db.rawEvents.id.equalsExp(_db.transactionSources.rawEventId)),
    ])
          ..where(_db.transactionSources.transactionId.equals(txnId)))
        .get();
    return <String>[
      for (final TypedResult r in rows)
        if (r.readTable(_db.rawEvents).parserId != null) r.readTable(_db.rawEvents).parserId!,
    ];
  }

  /// Links the raw event to [existing] and fills fields it lacks. Never
  /// touches a transaction the user edited (plan §6).
  Future<void> _attach(Txn existing, ParsedTxn t, int rawEventId, Categorizer categorizer) async {
    await _db.into(_db.transactionSources).insert(
          TransactionSourcesCompanion.insert(transactionId: existing.id, rawEventId: rawEventId),
        );
    if (existing.userEdited) return;
    final String? merchant = t.merchantRaw;
    final Guess g = _guess(
      categorizer,
      kind: t.kind ?? existing.kind,
      merchant: existing.merchantRaw.isEmpty ? merchant ?? '' : existing.merchantRaw,
      vpa: existing.counterpartyVpa ?? t.vpa,
      named: t.category,
    );
    final bool better = g.categoryId != null && (existing.categoryId == null || g.confidence > existing.confidence);
    await (_db.update(_db.transactions)..where((Transactions x) => x.id.equals(existing.id))).write(
      TransactionsCompanion(
        merchantRaw: existing.merchantRaw.isEmpty && merchant != null
            ? Value<String>(merchant)
            : const Value<String>.absent(),
        refNo: existing.refNo == null && t.refNo != null ? Value<String?>(t.refNo) : const Value<String?>.absent(),
        counterpartyVpa: existing.counterpartyVpa == null && t.vpa != null
            ? Value<String?>(t.vpa)
            : const Value<String?>.absent(),
        categoryId: better ? Value<int?>(g.categoryId) : const Value<int?>.absent(),
        confidence: better ? Value<int>(g.confidence) : const Value<int>.absent(),
        // A source that knows the kind (the user's own past classification)
        // corrects the direction-based guess.
        kind: t.kind != null ? Value<TxnKind>(t.kind!) : const Value<TxnKind>.absent(),
        availableLimitPaise: existing.availableLimitPaise == null && t.availableLimitPaise != null
            ? Value<int?>(t.availableLimitPaise)
            : const Value<int?>.absent(),
        availableBalancePaise: existing.availableBalancePaise == null && t.availableBalancePaise != null
            ? Value<int?>(t.availableBalancePaise)
            : const Value<int?>.absent(),
        note: existing.note.isEmpty && t.note != null ? Value<String>(t.note!) : const Value<String>.absent(),
        updatedAt: Value<int>(_now()),
      ),
    );
  }

  /// The account a message belongs to (plan §6 step 4). Matches the last 4
  /// on the account itself or on a linked card, narrowed by the instrument
  /// hint. An unknown number creates an account: a card for card numbers,
  /// a bank account for account numbers. Two or more matches stay failed.
  Future<(Account?, String?)> _resolveAccount(ParsedTxn t, String parserId) async {
    final String? last4 = t.accountLast4;
    final String? product = t.cardProduct;
    if (last4 == null && product != null) {
      final List<Account> named = (await (_db.select(_db.accounts)
                ..where((Accounts a) => a.isArchived.equals(false) & a.type.equals(AccountType.creditCard.name)))
              .get())
          .where((Account a) => nameMatchesCardProduct(a.name, product))
          .toList();
      if (named.length == 1) return (named.single, null);
      if (named.isEmpty) {
        final Account? known = _knownAs.containsKey(product)
            ? _knownAs[product]
            : _knownAs[product] = await _cardKnownAs(product);
        if (known != null) return (known, null);
      }
      return (
        null,
        named.isEmpty
            ? 'Message names the card only as "$product": include "$product" in that card\'s name'
            : 'more than one card is named "$product"',
      );
    }
    if (last4 == null && t.instrument == InstrumentHint.bank && t.institution != null) {
      // "UPI LITE Top-up ... - HDFC Bank": the user's one account there.
      final List<Account> there = await (_db.select(_db.accounts)
            ..where((Accounts a) =>
                a.isArchived.equals(false) &
                a.type.equals(AccountType.bank.name) &
                a.institution.equals(t.institution!)))
          .get();
      if (there.length == 1) return (there.single, null);
    }
    if (last4 == null) return (null, 'Message names no account (no last 4 digits)');
    final Set<int> linked = (await (_db.selectOnly(_db.accountCards)
              ..addColumns(<Expression<Object>>[_db.accountCards.accountId])
              ..where(_db.accountCards.last4.equals(last4)))
            .map((TypedResult r) => r.read(_db.accountCards.accountId)!)
            .get())
        .toSet();
    final Set<AccountType>? types = switch (t.instrument) {
      InstrumentHint.bank => <AccountType>{AccountType.bank},
      InstrumentHint.debitCard => <AccountType>{AccountType.bank, AccountType.creditCard},
      InstrumentHint.creditCard => <AccountType>{AccountType.creditCard},
      InstrumentHint.wallet => <AccountType>{AccountType.wallet},
      InstrumentHint.unknown => null,
    };
    List<Account> found = (await (_db.select(_db.accounts)
              ..where((Accounts a) =>
                  (a.last4.equals(last4) | a.id.isIn(linked)) & a.isArchived.equals(false)))
            .get())
        .where((Account a) => types == null || types.contains(a.type))
        .toList();
    if (found.length > 1 && t.instrument == InstrumentHint.debitCard) {
      // A debit card linked to a bank account beats a standalone card.
      final List<Account> banks =
          found.where((Account a) => a.type == AccountType.bank && linked.contains(a.id)).toList();
      if (banks.length == 1) found = banks;
    }
    if (found.length > 1) return (null, 'more than one account ends $last4');
    if (found.length == 1) return (found.single, null);
    return (await _createAccount(t, last4, parserId), null);
  }

  /// Answers of [_cardKnownAs] for the current pass. It searches every stored
  /// message, far too slow to repeat for each of hundreds of events.
  final Map<String, Account?> _knownAs = <String, Account?>{};

  /// The card whose own messages (which do give a number) call it [product].
  /// One product can come as two numbers, a card and its RuPay twin on the
  /// same bill, so the one used most stands for both.
  Future<Account?> _cardKnownAs(String product) async {
    final List<QueryRow> rows = await _db.customSelect(
      '''
SELECT t.account_id AS id, COUNT(*) AS named,
  (SELECT COUNT(*) FROM transactions x WHERE x.account_id = t.account_id) AS uses
FROM raw_events r
JOIN transaction_sources s ON s.raw_event_id = r.id
JOIN transactions t ON t.id = s.transaction_id
JOIN accounts a ON a.id = t.account_id
WHERE r.source IN ('sms', 'email') AND r.body LIKE ?1 AND a.type = 'creditCard' AND a.is_archived = 0
GROUP BY t.account_id ORDER BY uses DESC LIMIT 1
''',
      variables: <Variable<Object>>[Variable<String>('%HDFC Bank $product %card%')],
    ).get();
    if (rows.isEmpty) return null;
    return (_db.select(_db.accounts)..where((Accounts a) => a.id.equals(rows.single.read<int>('id')))).getSingle();
  }

  Future<Account> _createAccount(ParsedTxn t, String last4, String parserId) async {
    final AccountType type = switch (t.instrument) {
      InstrumentHint.bank => AccountType.bank,
      InstrumentHint.wallet => AccountType.wallet,
      _ => AccountType.creditCard,
    };
    final String inst = t.institution ?? institutionFor(parserId);
    final String kind = switch (type) {
      AccountType.bank => 'A/c',
      AccountType.wallet => 'Wallet',
      _ => 'Card',
    };
    final int id = await _db.into(_db.accounts).insert(AccountsCompanion.insert(
          name: '$inst $kind $last4',
          type: type,
          institution: Value<String>(inst),
          last4: Value<String?>(last4),
          sortOrder: const Value<int>(1000),
        ));
    return (_db.select(_db.accounts)..where((Accounts a) => a.id.equals(id))).getSingle();
  }

  /// "sms.hdfc.upi_sent.v1" -> "HDFC Bank".
  static String institutionFor(String parserId) {
    final List<String> parts = parserId.split('.');
    final String key = parts.length > 1 ? parts[1] : parserId;
    return const <String, String>{'hdfc': 'HDFC Bank', 'axis': 'Axis Bank', 'payzapp': 'HDFC Bank'}[key] ?? key.toUpperCase();
  }

  Future<bool> _locked(Future<void> Function() body, {bool summarise = false}) async {
    final int at = _now();
    final bool got = await _db.transaction(() async {
      final SyncStateData? held = await (_db.select(_db.syncState)
            ..where((SyncState s) => s.key.equals(lockKey)))
          .getSingleOrNull();
      if (held != null) {
        // "owner|millis", or plain millis from older versions.
        final int beat = int.tryParse(held.value.split('|').last) ?? 0;
        if (at - beat < lockStaleMs) return false;
      }
      await _db.into(_db.syncState).insertOnConflictUpdate(
            SyncStateCompanion.insert(key: lockKey, value: '$_owner|$at'),
          );
      return true;
    });
    if (!got) return false;
    _lastBeat = at;
    _processed = 0;
    _failedHere = 0;
    String? error;
    try {
      await body();
      await _retryIfAccountsChanged();
    } catch (e) {
      error = '$e';
      rethrow;
    } finally {
      await (_db.delete(_db.syncState)..where((SyncState s) => s.key.equals(lockKey))).go();
      if (summarise) {
        await _db.into(_db.syncState).insertOnConflictUpdate(SyncStateCompanion.insert(
              key: lastRunKey,
              value: RunSummary(at: _now(), processed: _processed, failed: _failedHere, error: error).toJson(),
            ));
      }
    }
    return true;
  }
}
