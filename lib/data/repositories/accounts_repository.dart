import 'package:drift/drift.dart';

import '../../domain/credit/limits.dart';
import '../../domain/enums.dart';
import '../db/database.dart';
import '../db/tables.dart';
import 'credit_lines_repository.dart';
import 'transactions_repository.dart';

/// An account with its derived money figures (all integer paise).
class AccountSummary {
  const AccountSummary({
    required this.account,
    required this.balancePaise,
    required this.spentThisMonthPaise,
    this.line,
    this.stated,
    this.lastUsedAt,
  });

  final Account account;

  /// When its latest transaction was; null if it has none.
  final int? lastUsedAt;

  /// The shared credit limit this card is on, if any.
  final CreditLine? line;

  /// The latest available limit a message gave for this card or its line, or
  /// the balance it gave for this bank account.
  final StatedLimit? stated;

  /// Bank/wallet/cash: money you have. Credit card: amount you owe
  /// (outstanding), because that is what a card balance means to the user.
  final int balancePaise;
  final int spentThisMonthPaise;

  bool get isCard => account.type == AccountType.creditCard;
}

class StatedLimit {
  const StatedLimit(this.availablePaise, {required this.debitsSince, required this.creditsSince});
  final int availablePaise;
  final int debitsSince;
  final int creditsSince;
}

/// What the account lists show: one account, or all the cards on one
/// credit line together (plan §6.2).
class AccountEntry {
  const AccountEntry(this.members);
  final List<AccountSummary> members;

  AccountSummary get first => members.first;
  CreditLine? get line => first.line;
  bool get isCard => first.isCard;
  int get outstandingPaise => members.fold<int>(0, (int s, AccountSummary m) => s + m.balancePaise);
  int? get dueDay => line == null ? first.account.dueDay : line!.dueDay;
  LimitStatus get status => limitStatus(
        outstanding: outstandingPaise,
        limit: line == null ? first.account.creditLimitPaise : line!.limitPaise,
        stated: first.stated?.availablePaise,
        debitsSince: first.stated?.debitsSince ?? 0,
        creditsSince: first.stated?.creditsSince ?? 0,
      );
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

/// For a credit card the opening figure is what was already owed, debits grow
/// the debt and credits (payments, refunds) shrink it.
int cardOutstanding({required int opening, required int credits, required int debits}) =>
    opening + debits - credits;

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
          final List<AccountSummary> out = <AccountSummary>[];
          for (final Account a in accounts) {
            final CreditLine? line = lines[a.creditLineId];
            final StatedLimit? stated = await _stated(a.type == AccountType.creditCard, line == null
                    ? <int>[a.id]
                    : <int>[for (final Account x in accounts) if (x.creditLineId == line.id) x.id]);
            out.add(_summary(a, byAccount[a.id], line, stated));
          }
          return out;
        });
  }

  /// The latest available limit (or a bank account's balance) stated for any
  /// of [cards], and what moved on all of them after that message.
  Future<StatedLimit?> _stated(bool isCard, List<int> cards) async {
    GeneratedColumn<int> said(Transactions t) => (isCard
        ? _db.transactions.availableLimitPaise
        : _db.transactions.availableBalancePaise);
    final Txn? last = await (_db.select(_db.transactions)
          ..where((Transactions t) =>
              t.accountId.isIn(cards) & said(t).isNotNull() & t.isHidden.equals(false))
          ..orderBy(<OrderClauseGenerator<Transactions>>[
            (Transactions t) => OrderingTerm.desc(t.occurredAt),
            (Transactions t) => OrderingTerm.desc(t.id),
          ])
          ..limit(1))
        .getSingleOrNull();
    if (last == null) return null;
    final List<Txn> since = await (_db.select(_db.transactions)
          ..where((Transactions t) =>
              t.accountId.isIn(cards) &
              t.isHidden.equals(false) &
              (t.occurredAt.isBiggerThanValue(last.occurredAt) |
                  (t.occurredAt.equals(last.occurredAt) & t.id.isBiggerThanValue(last.id)))))
        .get();
    int sum(TxnDirection d) =>
        since.where((Txn t) => t.direction == d).fold<int>(0, (int s, Txn t) => s + t.amountPaise);
    return StatedLimit((isCard ? last.availableLimitPaise : last.availableBalancePaise)!,
        debitsSince: sum(TxnDirection.debit), creditsSince: sum(TxnDirection.credit));
  }

  AccountSummary _summary(Account a, QueryRow? r, CreditLine? line, StatedLimit? stated) {
    final int credits = r?.read<int>('credits') ?? 0;
    final int debits = r?.read<int>('debits') ?? 0;
    final int spent = r?.read<int>('spent') ?? 0;
    final int balance = a.type == AccountType.creditCard
        ? cardOutstanding(opening: a.openingBalancePaise, credits: credits, debits: debits)
        // What the bank last said beats adding everything up from the start.
        : stated != null
            ? stated.availablePaise + stated.creditsSince - stated.debitsSince
            : netBalance(opening: a.openingBalancePaise, credits: credits, debits: debits);
    return AccountSummary(account: a, balancePaise: balance, spentThisMonthPaise: spent, line: line, stated: stated, lastUsedAt: r?.readNullable<int>('last_used'));
  }
}
