import 'dart:math';

import 'package:drift/drift.dart';

import '../../domain/credit/limits.dart';
import '../../domain/enums.dart';
import '../db/database.dart';
import '../db/tables.dart';
import 'card_facts.dart';
import 'credit_lines_repository.dart';
import 'transactions_repository.dart';
import 'transit_repository.dart';

/// An account with its derived money figures (all integer paise).
class AccountSummary {
  const AccountSummary({
    required this.account,
    required this.balancePaise,
    required this.spentThisMonthPaise,
    this.line,
    this.standing,
    this.facts,
    this.transit,
    this.lastUsedAt,
  });

  final Account account;

  /// When its latest transaction was; null if it has none.
  final int? lastUsedAt;

  /// The shared credit limit this card is on, if any.
  final CreditLine? line;

  /// Credit cards only: what is owed and left on its limit, together with
  /// every card sharing that limit.
  final CardStanding? standing;

  /// Credit cards only: what [standing] was worked out from.
  final CardFacts? facts;

  /// Metro cards only: what the card itself said when last read.
  final TransitCard? transit;

  /// Bank/wallet/cash: money you have. Credit card: what is owed on its
  /// limit, 0 when unknown; see [standing].
  final int balancePaise;
  final int spentThisMonthPaise;

  bool get isCard => account.type == AccountType.creditCard;

  /// The part of the balance that has to stay in the account: its reserve, or
  /// everything it has when that is less. Money missing from a reserve is not
  /// taken from other accounts.
  int get reservedPaise => isCard ? 0 : min(account.reservePaise, max(balancePaise, 0));

  bool get belowReserve => !isCard && account.reservePaise > 0 && balancePaise < account.reservePaise;

  /// The balance without what has to stay.
  int get usablePaise => balancePaise - reservedPaise;
}

/// What the account lists show: one account, or all the cards on one
/// credit line together (plan §6.2).
class AccountEntry {
  const AccountEntry(this.members);
  final List<AccountSummary> members;

  AccountSummary get first => members.first;
  CreditLine? get line => first.line;
  bool get isCard => first.isCard;
  int? get dueDay => line == null ? first.account.dueDay : line!.dueDay;

  /// Whether the card bill due next is already paid.
  bool billPaid(int now) => first.facts?.paidBy(now) ?? false;

  /// Credit cards only.
  CardStanding get standing => first.standing ?? const CardStanding();
}

/// Cards on one line collapse into the place of the first of them.
List<AccountEntry> groupEntries(List<AccountSummary> all) {
  final Map<String, List<AccountSummary>> groups = <String, List<AccountSummary>>{};
  for (final AccountSummary s in all) {
    groups.putIfAbsent(s.line == null ? 'a${s.account.id}' : 'l${s.line!.id}', () => <AccountSummary>[]).add(s);
  }
  return <AccountEntry>[for (final List<AccountSummary> g in groups.values) AccountEntry(g)];
}

/// Net signed movement for an account: credits minus debits.
int netBalance({required int opening, required int credits, required int debits}) =>
    opening + credits - debits;

class AccountsRepository {
  AccountsRepository(this._db);

  final PhoebeDatabase _db;

  Stream<List<Account>> watchActive() {
    return (_db.select(_db.accounts)
          ..where((Accounts a) => a.isArchived.equals(false))
          ..orderBy(<OrderClauseGenerator<Accounts>>[
            (Accounts a) => OrderingTerm.asc(a.sortOrder),
            (Accounts a) => OrderingTerm.asc(a.id),
          ]))
        .watch();
  }

  Future<Account?> byId(int id) =>
      (_db.select(_db.accounts)..where((Accounts a) => a.id.equals(id))).getSingleOrNull();

  Future<int> add(AccountsCompanion account) async {
    final int next = await _nextSortOrder();
    return _db.into(_db.accounts).insert(
      account.copyWith(sortOrder: Value<int>(next)),
    );
  }

  Future<void> update(Account account) => _db.update(_db.accounts).replace(account);

  /// Records what the user says is owed on [cardId] (and the cards sharing its
  /// limit) at this moment. Everything after it is added to that.
  Future<void> setOwedNow(int cardId, int paise, {int? at}) => _db.into(_db.owedMarks).insert(
        OwedMarksCompanion.insert(accountId: cardId, at: at ?? DateTime.now().millisecondsSinceEpoch, owedPaise: paise),
      );

  /// What is owed on [cardId]'s limit, null when it is not known.
  Future<CardStanding?> standingOf(int cardId) async => (await loadCardFacts(_db))[cardId]?.standing;

  /// The active account of [type] ending [last4], such as one Phoebe added
  /// itself.
  Future<Account?> ending(String last4, AccountType type) async {
    final List<Account> found = await (_db.select(_db.accounts)
          ..where((Accounts a) =>
              a.last4.equals(last4) & a.type.equals(type.name) & a.isArchived.equals(false)))
        .get();
    return found.length == 1 ? found.single : null;
  }

  /// Links a debit card to [bankId]. If its messages already made Phoebe add
  /// it as a card, that card's payments move to the bank account.
  Future<void> addDebitCard({required String last4, required int bankId}) async {
    final Account? card = await ending(last4, AccountType.creditCard);
    if (card != null) return makeDebitCardOf(cardId: card.id, bankId: bankId);
    await _db.into(_db.accountCards).insert(
          AccountCardsCompanion.insert(accountId: bankId, last4: last4),
          mode: InsertMode.insertOrIgnore,
        );
  }

  /// "9473, 9977" -> ['9473', '9977'] (duplicates dropped). Null if any
  /// group is not exactly four digits.
  static List<String>? parseLast4List(String input) {
    final List<String> parts =
        input.split(RegExp(r'[\s,]+')).where((String p) => p.isNotEmpty).toList();
    if (parts.any((String p) => !RegExp(r'^\d{4}$').hasMatch(p))) return null;
    return parts.toSet().toList();
  }

  /// Card numbers linked to an account, e.g. its debit cards.
  Future<List<String>> linkedCards(int accountId) async => <String>[
        for (final LinkedCard c in await (_db.select(_db.accountCards)
              ..where((AccountCards c) => c.accountId.equals(accountId))
              ..orderBy(<OrderClauseGenerator<AccountCards>>[(AccountCards c) => OrderingTerm.asc(c.last4)]))
            .get())
          c.last4,
      ];

  /// Turns a card account (often auto-created from an SMS) into a debit
  /// card of [bankId]: its number is linked to the bank account, its
  /// transactions move there, and the card account is removed. Future
  /// messages for that card land on the bank account.
  Future<void> makeDebitCardOf({required int cardId, required int bankId}) => _db.transaction(() async {
        final Account? card = await byId(cardId);
        final Account? bank = await byId(bankId);
        if (card == null || card.type != AccountType.creditCard) {
          throw ArgumentError.value(cardId, 'cardId', 'not a card account');
        }
        if (bank == null || bank.type != AccountType.bank) {
          throw ArgumentError.value(bankId, 'bankId', 'not a bank account');
        }
        final String? last4 = card.last4;
        if (last4 != null && last4.isNotEmpty) {
          await _db.into(_db.accountCards).insert(
                AccountCardsCompanion.insert(accountId: bankId, last4: last4),
                mode: InsertMode.insertOrIgnore,
              );
        }
        await (_db.update(_db.transactions)..where((Transactions t) => t.accountId.equals(cardId)))
            .write(TransactionsCompanion(accountId: Value<int>(bankId)));
        await (_db.update(_db.accountCards)..where((AccountCards c) => c.accountId.equals(cardId)))
            .write(AccountCardsCompanion(accountId: Value<int>(bankId)));
        await (_db.delete(_db.owedMarks)..where((OwedMarks m) => m.accountId.equals(cardId))).go();
        await (_db.delete(_db.accounts)..where((Accounts a) => a.id.equals(cardId))).go();
        await pruneCreditLines(_db);
      });

  Future<void> setLinkedCards(int accountId, List<String> last4s) => _db.transaction(() async {
        await (_db.delete(_db.accountCards)..where((AccountCards c) => c.accountId.equals(accountId))).go();
        for (final String l in last4s) {
          await _db.into(_db.accountCards).insert(AccountCardsCompanion.insert(accountId: accountId, last4: l));
        }
      });

  /// Accounts with history are archived, not deleted, so transactions keep
  /// their account.
  Future<void> archive(int id) => _db.transaction(() async {
        await (_db.update(_db.accounts)..where((Accounts a) => a.id.equals(id)))
            .write(const AccountsCompanion(isArchived: Value<bool>(true), creditLineId: Value<int?>(null)));
        await pruneCreditLines(_db);
      });

  Future<int> _nextSortOrder() async {
    final Expression<int> maxExp = _db.accounts.sortOrder.max();
    final int? max = await (_db.selectOnly(_db.accounts)..addColumns(<Expression<Object>>[maxExp]))
        .map((TypedResult r) => r.read(maxExp))
        .getSingle();
    return (max ?? -1) + 1;
  }

  /// Active accounts with balances and this-month spend.
  /// [monthStart] and [monthEnd] are UTC epoch millis (end exclusive).
  Stream<List<AccountSummary>> watchSummaries({
    required int monthStart,
    required int monthEnd,
  }) {
    return _db
        .customSelect(
          '''
SELECT a.id AS id, MAX(t.occurred_at) AS last_used,
  COALESCE(SUM(CASE WHEN t.direction = 'credit' THEN t.amount_paise END), 0) AS credits,
  COALESCE(SUM(CASE WHEN t.direction = 'debit' THEN t.amount_paise END), 0) AS debits,
  COALESCE((SELECT SUM(s.paise) FROM ($spendRowsSql) s
    WHERE s.account_id = a.id AND s.at >= ?1 AND s.at < ?2), 0) AS spent
FROM accounts a
LEFT JOIN transactions t ON t.account_id = a.id AND t.is_hidden = 0
WHERE a.is_archived = 0
GROUP BY a.id
''',
          variables: <Variable<Object>>[
            Variable<int>(monthStart),
            Variable<int>(monthEnd),
          ],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.accounts,
            _db.transactions,
            _db.categories,
            _db.transferLinks,
            _db.creditLines,
            _db.owedMarks,
          },
        )
        .watch()
        .asyncMap((List<QueryRow> rows) async {
          final Map<int, QueryRow> byAccount = <int, QueryRow>{
            for (final QueryRow r in rows) r.read<int>('id'): r,
          };
          final List<Account> accounts = await (_db.select(_db.accounts)
                ..where((Accounts a) => a.isArchived.equals(false))
                ..orderBy(<OrderClauseGenerator<Accounts>>[
                  (Accounts a) => OrderingTerm.asc(a.sortOrder),
                  (Accounts a) => OrderingTerm.asc(a.id),
                ]))
              .get();
          final Map<int, CreditLine> lines = <int, CreditLine>{
            for (final CreditLine l in await _db.select(_db.creditLines).get()) l.id: l,
          };
          final Map<int, CardFacts> facts = await loadCardFacts(_db);
          final Map<int, TransitCard> transit = await loadTransitCards(_db);
          final Map<CardFacts, CardStanding> standings = <CardFacts, CardStanding>{};
          final List<AccountSummary> out = <AccountSummary>[];
          for (final Account a in accounts) {
            final CreditLine? line = lines[a.creditLineId];
            final CardFacts? f = facts[a.id];
            out.add(f == null
                ? transit[a.id] != null
                    ? _summary(a, byAccount[a.id], transit[a.id]!.chipPaise + transit[a.id]!.waitingPaise, transit[a.id])
                    : _summary(a, byAccount[a.id], await _balance(a, byAccount[a.id]))
                : _card(a, byAccount[a.id], line, f, standings.putIfAbsent(f, () => f.standing)));
          }
          return out;
        });
  }

  /// Active accounts that hold less than their reserve. Works out balances
  /// only when some account has one.
  Stream<List<AccountSummary>> watchBelowReserve() => _db
      .customSelect(
        'SELECT id FROM accounts WHERE is_archived = 0 AND reserve_paise > 0',
        readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.accounts, _db.transactions},
      )
      .watch()
      .asyncMap((List<QueryRow> rows) async => rows.isEmpty
          ? const <AccountSummary>[]
          : (await watchSummaries(monthStart: 0, monthEnd: 0).first)
              .where((AccountSummary s) => s.belowReserve)
              .toList());

  /// What the bank last said beats adding everything up from the start.
  Future<int> _balance(Account a, QueryRow? r) async {
    final Txn? last = await (_db.select(_db.transactions)
          ..where((Transactions t) =>
              t.accountId.equals(a.id) & t.availableBalancePaise.isNotNull() & t.isHidden.equals(false))
          ..orderBy(<OrderClauseGenerator<Transactions>>[
            (Transactions t) => OrderingTerm.desc(t.occurredAt),
            (Transactions t) => OrderingTerm.desc(t.id),
          ])
          ..limit(1))
        .getSingleOrNull();
    if (last == null) {
      return netBalance(
          opening: a.openingBalancePaise, credits: r?.read<int>('credits') ?? 0, debits: r?.read<int>('debits') ?? 0);
    }
    final List<Txn> since = await (_db.select(_db.transactions)
          ..where((Transactions t) =>
              t.accountId.equals(a.id) &
              t.isHidden.equals(false) &
              (t.occurredAt.isBiggerThanValue(last.occurredAt) |
                  (t.occurredAt.equals(last.occurredAt) & t.id.isBiggerThanValue(last.id)))))
        .get();
    return since.fold<int>(last.availableBalancePaise!,
        (int s, Txn t) => t.direction == TxnDirection.credit ? s + t.amountPaise : s - t.amountPaise);
  }

  AccountSummary _summary(Account a, QueryRow? r, int balance, [TransitCard? transit]) => AccountSummary(
        account: a,
        balancePaise: balance,
        spentThisMonthPaise: r?.read<int>('spent') ?? 0,
        transit: transit,
        lastUsedAt: r?.readNullable<int>('last_used'),
      );

  AccountSummary _card(Account a, QueryRow? r, CreditLine? line, CardFacts facts, CardStanding standing) => AccountSummary(
        account: a,
        balancePaise: standing.owed ?? 0,
        spentThisMonthPaise: r?.read<int>('spent') ?? 0,
        line: line,
        standing: standing,
        facts: facts,
        lastUsedAt: r?.readNullable<int>('last_used'),
      );
}
