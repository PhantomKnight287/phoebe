/// Pure Dart enums shared by the data layer and the UI (plan §4).
/// Stored as text by name, so never rename a value; add a new one instead.
enum AccountType { bank, creditCard, wallet, cash }

enum TxnDirection { debit, credit }

enum TxnKind { expense, income, transfer, refund, fee, cashback }

enum RawSource { notification, sms, email, statement, manual }

enum RawStatus { pending, parsed, ignored, failed }

enum TransferType { ccBill, selfTransfer, walletTopup, refund }

enum MatchedBy { auto, user }

enum RuleMatchType { exact, prefix, contains, regex, vpa, words }

enum RuleOrigin { seed, user }

enum BudgetScope { category, group, total }

enum GroupKind { ongoing, event }

enum GroupOverrideMode { include, exclude }

enum SpendMode { ask, auto, never }

enum FundEntryType { deposit, withdrawal, spend, transferIn, transferOut }
