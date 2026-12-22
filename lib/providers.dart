import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/db/database.dart';
import 'data/inbox/inbox_processor.dart';
import 'data/inbox/raw_inbox_source.dart';
import 'data/inbox/sms_import.dart';
import 'data/repositories/raw_events_repository.dart';
import 'data/repositories/accounts_repository.dart';
import 'data/repositories/categories_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/transactions_repository.dart';
import 'domain/enums.dart';
import 'domain/parsing/parsers/all.dart';
import 'domain/parsing/registry.dart';
import 'domain/time.dart';
import 'platform/auth.dart';
import 'platform/file_picker.dart';
import 'platform/sms_bridge.dart';

/// Overridden in `main` once the encrypted database is open.
final Provider<PhoebeDatabase> databaseProvider = Provider<PhoebeDatabase>(
  (Ref ref) => throw StateError('databaseProvider must be overridden'),
);

final Provider<int Function()> clockProvider = Provider<int Function()>(
  (Ref ref) => () => DateTime.now().millisecondsSinceEpoch,
);

final Provider<Authenticator> authenticatorProvider = Provider<Authenticator>(
  (Ref ref) => LocalAuthenticator(),
);

final Provider<AccountsRepository> accountsRepositoryProvider =
    Provider<AccountsRepository>(
      (Ref ref) => AccountsRepository(ref.watch(databaseProvider)),
    );

final Provider<TransactionsRepository> transactionsRepositoryProvider =
    Provider<TransactionsRepository>(
      (Ref ref) => TransactionsRepository(
        ref.watch(databaseProvider),
        now: ref.watch(clockProvider),
      ),
    );

final Provider<CategoriesRepository> categoriesRepositoryProvider =
    Provider<CategoriesRepository>(
      (Ref ref) => CategoriesRepository(ref.watch(databaseProvider)),
    );

final StreamProvider<List<Category>> categoriesProvider =
    StreamProvider<List<Category>>(
      (Ref ref) => ref.watch(categoriesRepositoryProvider).watchAll(),
    );

final StreamProvider<List<Account>> activeAccountsProvider =
    StreamProvider<List<Account>>(
      (Ref ref) => ref.watch(accountsRepositoryProvider).watchActive(),
    );

/// The month shown on Home, Activity and Insights (IST).
class SelectedMonth extends Notifier<MonthRange> {
  @override
  MonthRange build() => MonthRange.containing(ref.read(clockProvider)());

  void select(MonthRange m) => state = m;
}

final NotifierProvider<SelectedMonth, MonthRange> selectedMonthProvider =
    NotifierProvider<SelectedMonth, MonthRange>(SelectedMonth.new);

final StreamProvider<List<AccountSummary>> accountSummariesProvider =
    StreamProvider<List<AccountSummary>>((Ref ref) {
      final MonthRange m = ref.watch(selectedMonthProvider);
      return ref
          .watch(accountsRepositoryProvider)
          .watchSummaries(monthStart: m.start, monthEnd: m.end);
    });

final StreamProvider<List<TxnView>> monthTransactionsProvider =
    StreamProvider<List<TxnView>>((Ref ref) {
      final MonthRange m = ref.watch(selectedMonthProvider);
      return ref
          .watch(transactionsRepositoryProvider)
          .watch(from: m.start, to: m.end);
    });

final StreamProvider<List<TxnView>> recentTransactionsProvider =
    StreamProvider<List<TxnView>>(
      (Ref ref) =>
          ref.watch(transactionsRepositoryProvider).watch(limit: 8),
    );

final StreamProvider<List<CategorySpend>> spendByCategoryProvider =
    StreamProvider<List<CategorySpend>>((Ref ref) {
      final MonthRange m = ref.watch(selectedMonthProvider);
      return ref
          .watch(transactionsRepositoryProvider)
          .watchSpendByCategory(from: m.start, to: m.end);
    });

final StreamProvider<int> monthIncomeProvider = StreamProvider<int>((Ref ref) {
  final MonthRange m = ref.watch(selectedMonthProvider);
  return ref
      .watch(transactionsRepositoryProvider)
      .watchIncome(from: m.start, to: m.end);
});

/// Last 30 days ending today (IST), oldest first, for the Home bars.
final StreamProvider<List<int>> last30DaysProvider =
    StreamProvider<List<int>>((Ref ref) {
      final int today = istStartOfDay(ref.watch(clockProvider)());
      return ref
          .watch(transactionsRepositoryProvider)
          .watchDailySpend(from: today - 29 * dayMs, days: 30);
    });

final Provider<SettingsRepository> settingsRepositoryProvider =
    Provider<SettingsRepository>(
      (Ref ref) => SettingsRepository(ref.watch(databaseProvider)),
    );

final FutureProvider<bool> allowScreenshotsProvider = FutureProvider<bool>(
  (Ref ref) => ref
      .watch(settingsRepositoryProvider)
      .getBool(SettingsRepository.allowScreenshotsKey),
);

// ---- Capture and parsing (M2) ----

/// Overridden in `main` with the Kotlin-written `raw_inbox.db`.
final Provider<RawInboxSource> rawInboxProvider = Provider<RawInboxSource>(
  (Ref ref) => const EmptyRawInbox(),
);

final Provider<ParserRegistry> parserRegistryProvider = Provider<ParserRegistry>(
  (Ref ref) => ParserRegistry(allParsers),
);

final Provider<InboxProcessor> inboxProcessorProvider = Provider<InboxProcessor>(
  (Ref ref) => InboxProcessor(
    ref.watch(databaseProvider),
    ref.watch(parserRegistryProvider),
    now: ref.watch(clockProvider),
  ),
);

final Provider<RawEventsRepository> rawEventsRepositoryProvider =
    Provider<RawEventsRepository>(
      (Ref ref) => RawEventsRepository(ref.watch(databaseProvider)),
    );

final Provider<SmsBridge> smsBridgeProvider = Provider<SmsBridge>(
  (Ref ref) => const MethodChannelSmsBridge(),
);

final Provider<SmsHistoryImporter> smsHistoryImporterProvider =
    Provider<SmsHistoryImporter>(
      (Ref ref) => SmsHistoryImporter(
        bridge: ref.watch(smsBridgeProvider),
        settings: ref.watch(settingsRepositoryProvider),
        processor: ref.watch(inboxProcessorProvider),
        inbox: ref.watch(rawInboxProvider),
      ),
    );

final FutureProvider<bool> smsPermissionProvider = FutureProvider<bool>(
  (Ref ref) => ref.watch(smsBridgeProvider).hasPermission(),
);

/// Drains and processes captured messages in this isolate. Errors are
/// swallowed: failed events stay visible in the debug inbox instead.
Future<void> processInboxNow(WidgetRef ref) async {
  try {
    final bool ran = await ref.read(inboxProcessorProvider).run(ref.read(rawInboxProvider));
    debugPrint('Phoebe: process_inbox ${ran ? 'ran' : 'skipped (another run holds the lock)'}');
  } catch (e, st) {
    debugPrint('Phoebe: process_inbox failed: $e\n$st');
  }
  ref.invalidate(lastRunProvider);
}

/// Drains new messages, then re-reads every failed or ignored event with the
/// current parsers and accounts. Returns false if another run is busy.
Future<bool> retryAllNow(WidgetRef ref) async {
  bool ran = false;
  try {
    final InboxProcessor p = ref.read(inboxProcessorProvider);
    ran = await p.run(ref.read(rawInboxProvider));
    if (ran) ran = await p.reprocess(from: 0);
    debugPrint('Phoebe: retry all ${ran ? 'ran' : 'skipped (busy)'}');
  } catch (e, st) {
    debugPrint('Phoebe: retry all failed: $e\n$st');
  }
  ref.invalidate(lastRunProvider);
  return ran;
}

final FutureProvider<RunSummary?> lastRunProvider = FutureProvider<RunSummary?>(
  (Ref ref) => InboxProcessor.lastRun(ref.watch(databaseProvider)),
);

/// Filter for the debug inbox: which statuses are listed.
const Set<RawStatus> debugInboxDefault = <RawStatus>{RawStatus.failed, RawStatus.pending, RawStatus.ignored};

final Provider<TextFilePicker> textFilePickerProvider = Provider<TextFilePicker>(
  (Ref ref) => const MethodChannelTextFilePicker(),
);
