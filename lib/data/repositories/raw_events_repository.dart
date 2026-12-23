import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import '../../domain/parsing/content_hash.dart';
import '../../domain/parsing/raw_message.dart';
import '../db/database.dart';
import '../db/tables.dart';

/// Immutable captured messages (plan §2, §4). Bodies are never edited;
/// only the processing columns change.
class RawEventsRepository {
  RawEventsRepository(this._db);
  final PhoebeDatabase _db;

  /// Stores [m] unless an event with the same content hash exists.
  /// Returns the event id and whether it was new. Selects first because
  /// drift's `insertOrIgnore` returns a stale row id on conflict.
  Future<(int, bool)> insertIfNew(RawMessage m) => _db.transaction(() async {
        final String hash = contentHash(m);
        final RawEvent? existing = await (_db.select(_db.rawEvents)
              ..where((RawEvents r) => r.contentHash.equals(hash)))
            .getSingleOrNull();
        if (existing != null) return (existing.id, false);
        final int id = await _db.into(_db.rawEvents).insert(RawEventsCompanion.insert(
              source: m.source,
              origin: Value<String>(m.origin),
              receivedAt: m.receivedAt,
              title: Value<String>(m.title),
              body: m.body,
              contentHash: hash,
            ));
        return (id, true);
      });

  Future<List<RawEvent>> pending() => (_db.select(_db.rawEvents)
        ..where((RawEvents r) => r.status.equals(RawStatus.pending.name))
        ..orderBy(<OrderClauseGenerator<RawEvents>>[
          (RawEvents r) => OrderingTerm.asc(r.receivedAt),
          (RawEvents r) => OrderingTerm.asc(r.id),
        ]))
      .get();

  Future<void> mark(int id, RawStatus status, {String? parserId, String? error, required int at}) =>
      (_db.update(_db.rawEvents)..where((RawEvents r) => r.id.equals(id))).write(RawEventsCompanion(
        status: Value<RawStatus>(status),
        parserId: Value<String?>(parserId),
        error: Value<String?>(error),
        processedAt: Value<int?>(at),
      ));

  /// Puts every not-yet-parsed event received at or after [from] back to
  /// pending, so the current parsers see it again. Parsed events keep their
  /// transactions and are left alone.
  Future<int> resetUnparsed({required int from}) =>
      (_db.update(_db.rawEvents)
            ..where((RawEvents r) =>
                r.receivedAt.isBiggerOrEqualValue(from) & r.status.equals(RawStatus.parsed.name).not()))
          .write(const RawEventsCompanion(status: Value<RawStatus>(RawStatus.pending)));

  /// Only the failed ones, for when something other than the parsers changed.
  Future<int> resetFailed() => (_db.update(_db.rawEvents)
        ..where((RawEvents r) => r.status.equals(RawStatus.failed.name)))
      .write(const RawEventsCompanion(status: Value<RawStatus>(RawStatus.pending)));

  Future<void> resetOne(int id) => (_db.update(_db.rawEvents)
        ..where((RawEvents r) => r.id.equals(id) & r.status.equals(RawStatus.parsed.name).not()))
      .write(const RawEventsCompanion(status: Value<RawStatus>(RawStatus.pending)));

  /// The messages a transaction was read from, oldest first.
  Stream<List<RawEvent>> watchForTxn(int txnId) => (_db.select(_db.rawEvents).join(<Join>[
        innerJoin(_db.transactionSources, _db.transactionSources.rawEventId.equalsExp(_db.rawEvents.id)),
      ])
            ..where(_db.transactionSources.transactionId.equals(txnId))
            ..orderBy(<OrderingTerm>[OrderingTerm.asc(_db.rawEvents.receivedAt), OrderingTerm.asc(_db.rawEvents.id)]))
          .watch()
          .map((List<TypedResult> rows) => <RawEvent>[for (final TypedResult r in rows) r.readTable(_db.rawEvents)]);

  /// Newest first, for the debug inbox.
  Stream<List<RawEvent>> watch({Set<RawStatus>? statuses, String? origin, int limit = 500}) {
    final SimpleSelectStatement<RawEvents, RawEvent> q = _db.select(_db.rawEvents)
      ..orderBy(<OrderClauseGenerator<RawEvents>>[
        (RawEvents r) => OrderingTerm.desc(r.receivedAt),
        (RawEvents r) => OrderingTerm.desc(r.id),
      ])
      ..limit(limit);
    if (statuses != null) {
      q.where((RawEvents r) => r.status.isIn(<String>[for (final RawStatus s in statuses) s.name]));
    }
    if (origin != null) q.where((RawEvents r) => r.origin.equals(origin));
    return q.watch();
  }

  /// Distinct origins, for the debug inbox filter.
  Stream<List<String>> watchOrigins() {
    final JoinedSelectStatement<HasResultSet, dynamic> q = _db.selectOnly(_db.rawEvents, distinct: true)
      ..addColumns(<Expression<Object>>[_db.rawEvents.origin])
      ..orderBy(<OrderingTerm>[OrderingTerm.asc(_db.rawEvents.origin)]);
    return q.watch().map((List<TypedResult> rows) => <String>[
          for (final TypedResult r in rows) r.read(_db.rawEvents.origin)!,
        ]);
  }
}
