import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/credit/limits.dart';
import '../../domain/enums.dart';
import '../db/database.dart';
import '../db/tables.dart';

/// "These cards share a limit: combine?"
class ShareSuggestion {
  const ShareSuggestion(this.a, this.b);
  final Account a;
  final Account b;
}

/// Removes lines left with fewer than two cards; a last card takes the
/// line's limit and days with it. Call inside a transaction.
Future<void> pruneCreditLines(PhoebeDatabase db) async {
  for (final CreditLine l in await db.select(db.creditLines).get()) {
    final List<Account> members =
        await (db.select(db.accounts)..where((Accounts a) => a.creditLineId.equals(l.id))).get();
    if (members.length > 1) continue;
    await (db.update(db.accounts)..where((Accounts a) => a.creditLineId.equals(l.id))).write(AccountsCompanion(
      creditLineId: const Value<int?>(null),
      creditLimitPaise: Value<int?>(l.limitPaise),
      limitAt: Value<int?>(l.limitAt),
      statementDay: Value<int?>(l.statementDay),
      dueDay: Value<int?>(l.dueDay),
    ));
    await (db.delete(db.creditLines)..where((CreditLines x) => x.id.equals(l.id))).go();
  }
}

/// Credit limits shared by several cards (plan §6.2). The cards stay
/// separate accounts; only the limit and the bill's days are shared.
class CreditLinesRepository {
  CreditLinesRepository(this._db, {int Function()? now})
      : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final PhoebeDatabase _db;
  final int Function() _now;

  /// `sync_state` key: pairs of account ids the user said do not share.
  static const String dismissedKey = 'separate_limits';

  Future<Account> _card(int id) async {
    final Account? a = await (_db.select(_db.accounts)..where((Accounts x) => x.id.equals(id))).getSingleOrNull();
    if (a == null || a.type != AccountType.creditCard) throw ArgumentError.value(id, 'id', 'not a card');
    return a;
  }

  Future<CreditLine?> lineOf(int accountId) async {
    final int? id = (await (_db.select(_db.accounts)..where((Accounts a) => a.id.equals(accountId)))
            .getSingleOrNull())
        ?.creditLineId;
    return id == null ? null : (_db.select(_db.creditLines)..where((CreditLines l) => l.id.equals(id))).getSingle();
  }

  /// Puts [cardId] on the same limit as [otherId], joining a line either is
  /// already on. Returns the line's id.
  Future<int> share(int cardId, int otherId) => _db.transaction(() async {
        if (cardId == otherId) throw ArgumentError('A card cannot share with itself');
        final Account a = await _card(cardId), b = await _card(otherId);
        final int line = b.creditLineId ??
            a.creditLineId ??
            await _db.into(_db.creditLines).insert(CreditLinesCompanion.insert(
                  name: '', // See `lineName`.
                  institution: Value<String>(b.institution.isEmpty ? a.institution : b.institution),
                  limitPaise: Value<int?>(b.creditLimitPaise ?? a.creditLimitPaise),
                  limitAt: Value<int?>(b.creditLimitPaise == null ? a.limitAt : b.limitAt),
                  statementDay: Value<int?>(b.statementDay ?? a.statementDay),
                  dueDay: Value<int?>(b.dueDay ?? a.dueDay),
                  createdAt: _now(),
                ));
        await (_db.update(_db.accounts)..where((Accounts x) => x.id.isIn(<int>[cardId, otherId])))
            .write(AccountsCompanion(creditLineId: Value<int?>(line)));
        await pruneCreditLines(_db);
        return line;
      });

  Future<void> update(CreditLine line) => _db.update(_db.creditLines).replace(line);

  /// Takes a card off its line.
  Future<void> leave(int cardId) => _db.transaction(() async {
        await (_db.update(_db.accounts)..where((Accounts a) => a.id.equals(cardId)))
            .write(const AccountsCompanion(creditLineId: Value<int?>(null)));
        await pruneCreditLines(_db);
      });

  static String _pair(int a, int b) => a < b ? '$a-$b' : '$b-$a';

  Future<Set<String>> _dismissed() async {
    final SyncStateData? s =
        await (_db.select(_db.syncState)..where((SyncState s) => s.key.equals(dismissedKey))).getSingleOrNull();
    return s == null ? <String>{} : (jsonDecode(s.value) as List<dynamic>).cast<String>().toSet();
  }

  Future<void> dismiss(ShareSuggestion s) async {
    final Set<String> all = await _dismissed()..add(_pair(s.a.id, s.b.id));
    await _db.into(_db.syncState).insertOnConflictUpdate(
          SyncStateCompanion.insert(key: dismissedKey, value: jsonEncode(all.toList())),
        );
    // The suggestion list watches cards, not this setting.
    _db.markTablesUpdated(<TableInfo<Table, dynamic>>{_db.accounts});
  }

  /// Pairs of cards from one bank whose messages show a single limit.
  Stream<List<ShareSuggestion>> watchSuggestions() {
    final JoinedSelectStatement<HasResultSet, dynamic> q = _db.select(_db.transactions).join(<Join>[
      innerJoin(_db.accounts, _db.accounts.id.equalsExp(_db.transactions.accountId)),
    ])
      ..where(_db.transactions.availableLimitPaise.isNotNull() &
          _db.transactions.direction.equals(TxnDirection.debit.name) &
          _db.accounts.type.equals(AccountType.creditCard.name) &
          _db.accounts.isArchived.equals(false));
    return q.watch().asyncMap((List<TypedResult> rows) async {
      final Map<int, Account> cards = <int, Account>{};
      final Map<int, List<LimitPoint>> points = <int, List<LimitPoint>>{};
      for (final TypedResult r in rows) {
        final Txn t = r.readTable(_db.transactions);
        final Account a = r.readTable(_db.accounts);
        cards[a.id] = a;
        points.putIfAbsent(a.id, () => <LimitPoint>[]).add(LimitPoint(
              cardId: a.id,
              at: t.occurredAt,
              spentPaise: t.amountPaise,
              availablePaise: t.availableLimitPaise!,
            ));
      }
      final Set<String> no = await _dismissed();
      final List<Account> list = cards.values.toList()..sort((Account a, Account b) => a.id.compareTo(b.id));
      return <ShareSuggestion>[
        for (int i = 0; i < list.length; i++)
          for (int j = i + 1; j < list.length; j++)
            if (list[i].institution == list[j].institution &&
                !(list[i].creditLineId != null && list[i].creditLineId == list[j].creditLineId) &&
                !no.contains(_pair(list[i].id, list[j].id)) &&
                sharesLimit(<LimitPoint>[...points[list[i].id]!, ...points[list[j].id]!]))
              ShareSuggestion(list[i], list[j]),
      ];
    });
  }
}
