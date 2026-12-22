import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import '../db/database.dart';
import '../db/tables.dart';

/// An account with its derived money figures (all integer paise).
class AccountSummary {
  const AccountSummary({
    required this.account,
    required this.balancePaise,
    required this.spentThisMonthPaise,
  });

  final Account account;

  /// Bank/wallet/cash: money you have. Credit card: amount you owe
  /// (outstanding), because that is what a card balance means to the user.
  final int balancePaise;
  final int spentThisMonthPaise;

  bool get isCard => account.type == AccountType.creditCard;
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
      });

  Future<void> setLinkedCards(int accountId, List<String> last4s) => _db.transaction(() async {
        await (_db.delete(_db.accountCards)..where((AccountCards c) => c.accountId.equals(accountId))).go();
        for (final String l in last4s) {
          await _db.into(_db.accountCards).insert(AccountCardsCompanion.insert(accountId: accountId, last4: l));
        }
      });

  /// Accounts with history are archived, not deleted, so transactions keep
  /// their account.
  Future<void> archive(int id) => (_db.update(_db.accounts)
        ..where((Accounts a) => a.id.equals(id)))
      .write(const AccountsCompanion(isArchived: Value<bool>(true)));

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
SELECT a.id AS id,
  COALESCE(SUM(CASE WHEN t.direction = 'credit' THEN t.amount_paise END), 0) AS credits,
  COALESCE(SUM(CASE WHEN t.direction = 'debit' THEN t.amount_paise END), 0) AS debits,
  COALESCE(SUM(CASE WHEN t.direction = 'debit'
        AND t.kind IN ('expense', 'fee')
        AND t.occurred_at >= ?1 AND t.occurred_at < ?2
        AND COALESCE(c.counts_as_spend, 1) = 1
      THEN t.amount_paise END), 0) AS spent
FROM accounts a
LEFT JOIN transactions t ON t.account_id = a.id AND t.is_hidden = 0
LEFT JOIN categories c ON c.id = t.category_id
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
          return <AccountSummary>[
            for (final Account a in accounts)
              _summary(a, byAccount[a.id]),
          ];
        });
  }

  AccountSummary _summary(Account a, QueryRow? r) {
    final int credits = r?.read<int>('credits') ?? 0;
    final int debits = r?.read<int>('debits') ?? 0;
    final int spent = r?.read<int>('spent') ?? 0;
    final int balance = a.type == AccountType.creditCard
        ? cardOutstanding(opening: a.openingBalancePaise, credits: credits, debits: debits)
        : netBalance(opening: a.openingBalancePaise, credits: credits, debits: debits);
    return AccountSummary(account: a, balancePaise: balance, spentThisMonthPaise: spent);
  }
}
