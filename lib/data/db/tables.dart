import 'package:drift/drift.dart';

import '../../domain/brands.dart';
import '../../domain/enums.dart';

/// All amounts are integer paise; all timestamps UTC epoch millis (plan §4).

/// One credit limit shared by several card accounts (plan §6.2, added in
/// schema v3). Its limit and days replace the cards' own.
class CreditLines extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get institution => text().withDefault(const Constant(''))();
  IntColumn get limitPaise => integer().nullable()();

  /// When the limit was set or proven, see `Accounts.limitAt` (v11).
  IntColumn get limitAt => integer().nullable()();
  IntColumn get statementDay => integer().nullable()();
  IntColumn get dueDay => integer().nullable()();
  IntColumn get createdAt => integer()();
}

class Accounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get type => textEnum<AccountType>()();
  TextColumn get institution => text().withDefault(const Constant(''))();
  TextColumn get last4 => text().nullable()();
  IntColumn get openingBalancePaise => integer().withDefault(const Constant(0))();

  /// Kept in the account and never counted as usable, such as a bank's
  /// minimum balance. Never for cards (v14).
  IntColumn get reservePaise => integer().withDefault(const Constant(0))();
  IntColumn get creditLimitPaise => integer().nullable()();

  /// When the user typed the limit or the bank's messages proved it; only
  /// newer proof replaces it. Null before v11.
  IntColumn get limitAt => integer().nullable()();
  IntColumn get statementDay => integer().nullable()();
  IntColumn get dueDay => integer().nullable()();

  /// Cards only (v3).
  IntColumn get creditLineId => integer().nullable().references(CreditLines, #id)();

  /// Cards only, null when unknown (v9).
  TextColumn get network => textEnum<CardNetwork>().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// Extra card numbers that move money in an account, e.g. a debit card on a
/// bank account (added in schema v2). Messages naming the card's last 4
/// resolve to the account.
@DataClassName('LinkedCard')
class AccountCards extends Table {
  IntColumn get accountId => integer().references(Accounts, #id)();
  TextColumn get last4 => text()();

  @override
  Set<Column> get primaryKey => {accountId, last4};
}

/// What a credit card owed at one moment (v11): the total of a bill, or, with
/// no message behind it, what the user said. On a shared limit it is the
/// figure for all its cards.
@DataClassName('OwedMarkRow')
class OwedMarks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get accountId => integer().references(Accounts, #id)();
  IntColumn get rawEventId => integer().nullable().unique().references(RawEvents, #id)();
  IntColumn get at => integer()();
  IntColumn get owedPaise => integer()();
  IntColumn get dueAt => integer().nullable()();
}

class RawEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get source => textEnum<RawSource>()();
  TextColumn get origin => text().withDefault(const Constant(''))();
  IntColumn get receivedAt => integer()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get body => text()();
  TextColumn get contentHash => text().unique()();
  TextColumn get status =>
      textEnum<RawStatus>().withDefault(Constant(RawStatus.pending.name))();
  TextColumn get parserId => text().nullable()();
  TextColumn get error => text().nullable()();
  IntColumn get processedAt => integer().nullable()();
}

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get icon => text()();
  TextColumn get colorToken => text()();
  IntColumn get parentId => integer().nullable().references(Categories, #id)();
  BoolColumn get countsAsSpend => boolean().withDefault(const Constant(true))();

  /// What belongs here, in the user's words; may be empty (v12).
  TextColumn get description => text().withDefault(const Constant(''))();

  /// A picture in place of the icon, see `VendorImage`; empty for the icon
  /// (v13).
  TextColumn get image => text().withDefault(const Constant(''))();

  /// The built-in category this started as (its seed name), so merchant
  /// rules still find it after a rename. Null for the user's own (v3).
  TextColumn get seedKey => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class Merchants extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get normalizedKey => text().unique()();
  TextColumn get displayName => text()();

  /// The image the user chose, see `VendorImage`; empty is automatic (v10).
  TextColumn get logo => text().withDefault(const Constant(''))();
  IntColumn get defaultCategoryId =>
      integer().nullable().references(Categories, #id)();
}

class MerchantRules extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get matchType => textEnum<RuleMatchType>()();
  TextColumn get pattern => text()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  TextColumn get merchantDisplayName => text().nullable()();
  IntColumn get priority => integer().withDefault(const Constant(0))();
  TextColumn get origin => textEnum<RuleOrigin>()();
  IntColumn get createdAt => integer()();
}

@DataClassName('Txn')
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get accountId => integer().references(Accounts, #id)();
  TextColumn get direction => textEnum<TxnDirection>()();
  IntColumn get amountPaise => integer()();
  IntColumn get occurredAt => integer()();
  TextColumn get kind => textEnum<TxnKind>()();
  TextColumn get merchantRaw => text().withDefault(const Constant(''))();
  IntColumn get merchantId => integer().nullable().references(Merchants, #id)();
  IntColumn get categoryId => integer().nullable().references(Categories, #id)();
  TextColumn get refNo => text().nullable()();
  TextColumn get counterpartyVpa => text().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
  IntColumn get confidence => integer().withDefault(const Constant(100))();

  /// The card's available limit right after this, when the message said (v3).
  IntColumn get availableLimitPaise => integer().nullable()();

  /// The bank account's balance right after this, when the message said (v8).
  IntColumn get availableBalancePaise => integer().nullable()();

  /// The first month it counts in as spending, by its start, when that is
  /// not the month it was paid in; and over how many months (v10, `CountsIn`).
  IntColumn get countsFrom => integer().nullable()();
  IntColumn get countsMonths => integer().withDefault(const Constant(1))();
  BoolColumn get userEdited => boolean().withDefault(const Constant(false))();
  BoolColumn get isHidden => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
}

class TransactionSources extends Table {
  IntColumn get transactionId => integer().references(Transactions, #id)();
  IntColumn get rawEventId => integer().references(RawEvents, #id)();

  @override
  Set<Column> get primaryKey => {transactionId, rawEventId};
}

class TransferLinks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get outTxnId => integer().references(Transactions, #id)();
  IntColumn get inTxnId => integer().nullable().references(Transactions, #id)();
  TextColumn get type => textEnum<TransferType>()();
  TextColumn get matchedBy => textEnum<MatchedBy>()();
  IntColumn get createdAt => integer()();
}

class Budgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get scope => textEnum<BudgetScope>()();
  IntColumn get scopeId => integer()();

  /// `YYYY-MM`, or null for "every month".
  TextColumn get month => text().nullable()();
  IntColumn get amountPaise => integer()();
}

class Groups extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get icon => text()();
  TextColumn get colorToken => text()();
  TextColumn get kind => textEnum<GroupKind>()();
  IntColumn get startsAt => integer().nullable()();
  IntColumn get endsAt => integer().nullable()();
  BoolColumn get autoTagActive => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class GroupCategories extends Table {
  IntColumn get groupId => integer().references(Groups, #id)();
  IntColumn get categoryId => integer().references(Categories, #id)();

  @override
  Set<Column> get primaryKey => {groupId, categoryId};
}

class GroupOverrides extends Table {
  IntColumn get groupId => integer().references(Groups, #id)();
  IntColumn get transactionId => integer().references(Transactions, #id)();
  TextColumn get mode => textEnum<GroupOverrideMode>()();

  @override
  Set<Column> get primaryKey => {groupId, transactionId};
}

class Funds extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get icon => text()();
  TextColumn get colorToken => text()();
  IntColumn get targetPaise => integer().nullable()();
  IntColumn get targetDate => integer().nullable()();
  IntColumn get linkedGroupId => integer().nullable().references(Groups, #id)();
  TextColumn get spendMode =>
      textEnum<SpendMode>().withDefault(Constant(SpendMode.ask.name))();

  /// Since when [linkedGroupId]'s payments may be paid from this fund (v8).
  IntColumn get linkedAt => integer().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class FundEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get fundId => integer().references(Funds, #id)();
  TextColumn get type => textEnum<FundEntryType>()();

  /// Always positive; the [type] says which way it moves.
  IntColumn get amountPaise => integer()();
  IntColumn get occurredAt => integer()();
  IntColumn get transactionId =>
      integer().nullable().references(Transactions, #id)();
  IntColumn get counterpartFundId =>
      integer().nullable().references(Funds, #id)();
  TextColumn get note => text().withDefault(const Constant(''))();
  IntColumn get createdAt => integer()();
}

class SyncState extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
