import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import '../../domain/parsing/parsed_txn.dart';
import '../../domain/parsing/raw_message.dart';
import '../../domain/parsing/registry.dart';
import '../db/database.dart';
import '../db/tables.dart';
import '../repositories/raw_events_repository.dart';
import '../repositories/transactions_repository.dart';
import 'raw_inbox_source.dart';

/// The plan §6 pipeline as far as M2 goes: drain, parse, resolve the
/// account, store. Dedup, categories and transfers arrive in M4 and M5.
///
/// Safe to run twice and to be killed mid-way: each event is handled in its
/// own database transaction, and an event that already has a transaction is
/// never given another.
class InboxProcessor {
  InboxProcessor(this._db, this._registry, {int Function()? now})
      : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch),
        _raw = RawEventsRepository(_db),
        _txns = TransactionsRepository(_db, now: now);

  static const String lockKey = 'inbox_lock';

  /// A lock older than this is from a killed run and may be taken over.
  static const int lockTimeoutMs = 10 * 60 * 1000;

  final PhoebeDatabase _db;
  final ParserRegistry _registry;
  final int Function() _now;
  final RawEventsRepository _raw;
  final TransactionsRepository _txns;

  /// Drain [inbox], then process everything pending. False if another run
  /// holds the lock.
  Future<bool> run(RawInboxSource inbox) => _locked(() async {
        await drain(inbox);
        await processPending();
      });

  /// Re-runs the current parsers over unparsed events since [from] (UTC
  /// millis). Running it twice changes nothing.
  Future<bool> reprocess({required int from}) => _locked(() async {
        await _raw.resetUnparsed(from: from);
        await processPending();
      });

  Future<bool> reprocessOne(int rawEventId) => _locked(() async {
        await _raw.resetOne(rawEventId);
        await processPending();
      });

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

  Future<void> processPending() async {
    for (final RawEvent e in await _raw.pending()) {
      await _db.transaction(() => _processOne(e));
    }
  }

  Future<void> _processOne(RawEvent e) async {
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
      case Ignored(:final String reason):
        await _raw.mark(e.id, RawStatus.ignored, parserId: reason, at: at);
      case Unhandled(:final String error):
        await _raw.mark(e.id, RawStatus.failed, error: error, at: at);
      case Parsed(:final ParsedTxn txn, :final String parserId):
        final (Account? account, String? why) = await _resolveAccount(txn);
        if (account == null) {
          await _raw.mark(e.id, RawStatus.failed, parserId: parserId, error: why, at: at);
          return;
        }
        await _txns.addParsed(account, txn, rawEventId: e.id);
        await _raw.mark(e.id, RawStatus.parsed, parserId: parserId, at: at);
    }
  }

  /// The one active account with the message's last4 (narrowed by the
  /// instrument hint). Anything else stays failed for the user to fix; the
  /// Review queue for draft accounts comes in M4.
  Future<(Account?, String?)> _resolveAccount(ParsedTxn t) async {
    final String? last4 = t.accountLast4;
    if (last4 == null) return (null, 'Message names no account (no last 4 digits)');
    final AccountType? type = switch (t.instrument) {
      InstrumentHint.bank => AccountType.bank,
      InstrumentHint.creditCard => AccountType.creditCard,
      InstrumentHint.wallet => AccountType.wallet,
      InstrumentHint.unknown => null,
    };
    final SimpleSelectStatement<Accounts, Account> q = _db.select(_db.accounts)
      ..where((Accounts a) => a.last4.equals(last4) & a.isArchived.equals(false));
    if (type != null) q.where((Accounts a) => a.type.equals(type.name));
    final List<Account> found = await q.get();
    if (found.isEmpty) return (null, 'No account ending $last4');
    if (found.length > 1) return (null, 'more than one account ends $last4');
    return (found.single, null);
  }

  Future<bool> _locked(Future<void> Function() body) async {
    final int at = _now();
    final bool got = await _db.transaction(() async {
      final SyncStateData? held = await (_db.select(_db.syncState)
            ..where((SyncState s) => s.key.equals(lockKey)))
          .getSingleOrNull();
      if (held != null && at - (int.tryParse(held.value) ?? 0) < lockTimeoutMs) return false;
      await _db.into(_db.syncState).insertOnConflictUpdate(
            SyncStateCompanion.insert(key: lockKey, value: '$at'),
          );
      return true;
    });
    if (!got) return false;
    try {
      await body();
    } finally {
      await (_db.delete(_db.syncState)..where((SyncState s) => s.key.equals(lockKey))).go();
    }
    return true;
  }
}
