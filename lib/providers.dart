import 'dart:convert';
import 'dart:io' show File;

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/backup/backup_service.dart';
import 'data/db/database.dart';
import 'data/email/email_sync.dart';
import 'data/email/mail_source.dart';
import 'data/fx/fx_rates.dart';
import 'data/fx/reprice.dart';
import 'data/inbox/inbox_processor.dart';
import 'data/inbox/raw_inbox_source.dart';
import 'data/inbox/sms_import.dart';
import 'data/logos/logo_search.dart';
import 'data/logos/logo_store.dart';
import 'data/logos/photo_store.dart';
import 'data/notify/category_notifier.dart';
import 'data/notify/reserve_alerts.dart';
import 'data/repositories/funds_repository.dart';
import 'data/repositories/groups_repository.dart';
import 'data/repositories/raw_events_repository.dart';
import 'data/repositories/accounts_repository.dart';
import 'data/repositories/categories_repository.dart';
import 'data/repositories/categorization_repository.dart';
import 'data/repositories/bank_logos_repository.dart';
import 'data/repositories/budgets_repository.dart';
import 'data/repositories/credit_lines_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/transactions_repository.dart';
import 'data/repositories/transfers_repository.dart';
import 'data/repositories/transit_repository.dart';
import 'data/update/app_update.dart';
import 'platform/card_reader.dart';
import 'domain/categorize/categorizer.dart';
import 'domain/brands.dart';
import 'domain/enums.dart';
import 'domain/parsing/parsers/all.dart';
import 'domain/parsing/registry.dart';
import 'domain/time.dart';
import 'platform/auth.dart';
import 'platform/file_picker.dart';
import 'platform/note_capture.dart';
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

final Provider<NoteCapture> noteCaptureProvider = Provider<NoteCapture>((Ref ref) => const NoteCapture());
final FutureProvider<bool> noteAccessProvider =
    FutureProvider<bool>((Ref ref) => ref.watch(noteCaptureProvider).allowed());
final FutureProvider<List<NoteApp>> noteAppsProvider =
    FutureProvider<List<NoteApp>>((Ref ref) => ref.watch(noteCaptureProvider).apps());

/// How many payments each built-in name has sorted, by name.
final builtInCountsProvider = Provider.autoDispose<Map<String, int>>((Ref ref) {
  final Map<String, String?> known = <String, String?>{};
  final Map<String, int> out = <String, int>{};
  for (final TxnView v in ref.watch(allTransactionsProvider).value ?? const <TxnView>[]) {
    final String? name = known.putIfAbsent('${v.txn.merchantRaw}\n${v.txn.counterpartyVpa}',
        () => Categorizer.builtInFor(v.txn.merchantRaw, v.txn.counterpartyVpa)?.pattern);
    if (name != null) out[name] = (out[name] ?? 0) + 1;
  }
  return out;
});

// Counted again each time it is opened.
final rulesProvider = StreamProvider.autoDispose<List<RuleView>>((Ref ref) => ref.watch(categorizationRepositoryProvider).watchRules());

final Provider<FileSaver> fileSaverProvider = Provider<FileSaver>((Ref ref) => const MethodChannelFileSaver());

/// Null in tests that do not need it.
final Provider<BackupService?> backupServiceProvider = Provider<BackupService?>((Ref ref) => null);

final FutureProvider<BackupState?> backupStateProvider =
    FutureProvider<BackupState?>((Ref ref) async => ref.watch(backupServiceProvider)?.state());

/// Null in tests that do not need it: nothing is asked for then.
final Provider<AppUpdates?> appUpdatesProvider = Provider<AppUpdates?>((Ref ref) => null);

/// A newer Phoebe, if there is one. Invalidated whenever the app opens.
final FutureProvider<AppRelease?> appReleaseProvider =
    FutureProvider<AppRelease?>((Ref ref) async => ref.watch(appUpdatesProvider)?.check());

/// Null where there is no card reader (tests).
final Provider<CardReader?> cardReaderProvider = Provider<CardReader?>((Ref ref) => null);

final Provider<TransitRepository> transitRepositoryProvider = Provider<TransitRepository>(
  (Ref ref) => TransitRepository(ref.watch(databaseProvider), now: ref.watch(clockProvider)),
);

/// Null where logos are not wanted (tests): the usual icons show.
final Provider<LogoStore?> logoStoreProvider = Provider<LogoStore?>((Ref ref) => null);

/// The user's own pictures for vendors. Null in tests that do not need them.
final Provider<PhotoStore?> photoStoreProvider = Provider<PhotoStore?>((Ref ref) => null);

/// Looks for logos that are not built in, when asked to. Null hides it.
final Provider<LogoSearch?> logoSearchProvider = Provider<LogoSearch?>((Ref ref) => null);

final Provider<BankLogosRepository> bankLogosRepositoryProvider =
    Provider<BankLogosRepository>((Ref ref) => BankLogosRepository(ref.watch(databaseProvider)));

/// Images chosen for banks and wallets, by `BankLogosRepository.keyOf`.
final StreamProvider<Map<String, String>> bankLogosProvider =
    StreamProvider<Map<String, String>>((Ref ref) => ref.watch(bankLogosRepositoryProvider).watch());

/// A brand's logo file; null until it is on the phone.
final logoProvider = FutureProvider.family<File?, Brand>(
  (Ref ref, Brand b) async => ref.watch(logoStoreProvider)?.get(b),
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

final Provider<CategorizationRepository> categorizationRepositoryProvider =
    Provider<CategorizationRepository>(
      (Ref ref) => CategorizationRepository(
        ref.watch(databaseProvider),
        now: ref.watch(clockProvider),
      ),
    );

final Provider<TransfersRepository> transfersRepositoryProvider =
    Provider<TransfersRepository>(
      (Ref ref) => TransfersRepository(
        ref.watch(databaseProvider),
        now: ref.watch(clockProvider),
      ),
    );

final Provider<CreditLinesRepository> creditLinesRepositoryProvider =
    Provider<CreditLinesRepository>(
      (Ref ref) => CreditLinesRepository(
        ref.watch(databaseProvider),
        now: ref.watch(clockProvider),
      ),
    );

/// Cards whose messages suggest they share a limit.
final StreamProvider<List<ShareSuggestion>> shareSuggestionsProvider =
    StreamProvider<List<ShareSuggestion>>(
      (Ref ref) => ref.watch(creditLinesRepositoryProvider).watchSuggestions(),
    );

/// Open "Card bill payment?" questions, newest first.
final StreamProvider<List<BillAsk>> billQuestionsProvider =
    StreamProvider<List<BillAsk>>(
      (Ref ref) => ref.watch(transfersRepositoryProvider).watchQuestions(),
    );

final FutureProvider<Set<String>> ownVpasProvider = FutureProvider<Set<String>>(
  (Ref ref) => ref.watch(transfersRepositoryProvider).ownVpas(),
);

/// Overridden in `main` with the phone's notifications.
final Provider<NotePoster> notePosterProvider = Provider<NotePoster>((Ref ref) => const NoNotes());

/// Asks for permission to post; overridden together with the poster.
final Provider<Future<bool> Function()> requestNotesPermissionProvider =
    Provider<Future<bool> Function()>((Ref ref) => () async => false);

final FutureProvider<bool> notesEnabledProvider = FutureProvider<bool>(
  (Ref ref) => ref.watch(notePosterProvider).enabled(),
);

final FutureProvider<bool> categoryRemindersProvider = FutureProvider<bool>(
  (Ref ref) => ref.watch(settingsRepositoryProvider).getBool(CategoryNotifier.enabledKey, fallback: true),
);

/// Brings the category notifications up to date (plan §7.4).
Future<void> syncCategoryNotes(WidgetRef ref) async {
  try {
    await CategoryNotifier(
      ref.read(categorizationRepositoryProvider),
      ref.read(notePosterProvider),
      ref.read(settingsRepositoryProvider),
      now: ref.read(clockProvider),
    ).sync();
  } catch (e) {
    debugPrint('Phoebe: category notifications failed: $e');
  }
}

final Provider<ReserveAlerts> reserveAlertsProvider =
    Provider<ReserveAlerts>((Ref ref) => ReserveAlerts(ref.watch(databaseProvider)));

/// Accounts below their reserve, until answered in Review.
final StreamProvider<List<AccountSummary>> reserveQuestionsProvider =
    StreamProvider<List<AccountSummary>>((Ref ref) => ref.watch(reserveAlertsProvider).watchQuestions());

/// Older uncategorised payments (years of them after an import) do not ask
/// for attention; Review keeps them behind a button.
int reviewSince(int nowMs) => nowMs - 30 * dayMs;

/// Expenses waiting for the user to pick a category, newest first.
final StreamProvider<List<TxnView>> needsCategoryProvider =
    StreamProvider<List<TxnView>>(
      (Ref ref) => ref.watch(categorizationRepositoryProvider).watchNeedsCategory(),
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
          .watchMonth(m);
    });

final StreamProvider<List<TxnView>> recentTransactionsProvider =
    StreamProvider<List<TxnView>>(
      (Ref ref) =>
          ref.watch(transactionsRepositoryProvider).watch(limit: 15),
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

/// Net spend of the last 24 months ending with this one, oldest first.
final StreamProvider<List<(MonthRange, int)>> monthlySpendProvider =
    StreamProvider<List<(MonthRange, int)>>((Ref ref) {
      final List<MonthRange> months = <MonthRange>[MonthRange.containing(ref.watch(clockProvider)())];
      while (months.length < 24) {
        months.insert(0, months.first.previous);
      }
      return ref.watch(transactionsRepositoryProvider).watchMonthlySpend(months).map(
            (List<int> v) => <(MonthRange, int)>[for (int i = 0; i < v.length; i++) (months[i], v[i])],
          );
    });

/// The messages behind a transaction.
final sourceMessagesProvider = StreamProvider.family<List<RawEvent>, int>(
  (Ref ref, int txnId) => ref.watch(rawEventsRepositoryProvider).watchForTxn(txnId),
);

final Provider<BudgetsRepository> budgetsRepositoryProvider =
    Provider<BudgetsRepository>((Ref ref) => BudgetsRepository(ref.watch(databaseProvider)));

final StreamProvider<MonthlyBudgets> budgetsProvider =
    StreamProvider<MonthlyBudgets>((Ref ref) => ref.watch(budgetsRepositoryProvider).watch());

final Provider<GroupsRepository> groupsRepositoryProvider =
    Provider<GroupsRepository>((Ref ref) => GroupsRepository(ref.watch(databaseProvider)));

final StreamProvider<GroupBook> groupsProvider =
    StreamProvider<GroupBook>((Ref ref) => ref.watch(groupsRepositoryProvider).watch());

final Provider<FundsRepository> fundsRepositoryProvider = Provider<FundsRepository>(
  (Ref ref) => FundsRepository(ref.watch(databaseProvider), now: ref.watch(clockProvider)),
);

final StreamProvider<FundBook> fundsProvider =
    StreamProvider<FundBook>((Ref ref) => ref.watch(fundsRepositoryProvider).watch());

final StreamProvider<List<FundAsk>> fundQuestionsProvider =
    StreamProvider<List<FundAsk>>((Ref ref) => ref.watch(fundsRepositoryProvider).watchQuestions());

/// Every transaction, for a trip that spans months.
final allTransactionsProvider = StreamProvider.autoDispose<List<TxnView>>(
  (Ref ref) => ref.watch(transactionsRepositoryProvider).watch(),
);

/// Overridden in `main`.
final Provider<MailPassword> mailPasswordProvider =
    Provider<MailPassword>((Ref ref) => const NoMailPassword());
final Provider<MailSource Function()> mailSourceProvider =
    Provider<MailSource Function()>((Ref ref) => ImapMailSource.new);

final Provider<EmailSync> emailSyncProvider = Provider<EmailSync>(
  (Ref ref) => EmailSync(
    settings: ref.watch(settingsRepositoryProvider),
    password: ref.watch(mailPasswordProvider),
    processor: ref.watch(inboxProcessorProvider),
    source: ref.watch(mailSourceProvider),
    now: ref.watch(clockProvider),
  ),
);

/// The connected mailboxes.
final FutureProvider<List<EmailStatus>> mailboxesProvider =
    FutureProvider<List<EmailStatus>>((Ref ref) => ref.watch(emailSyncProvider).boxes());

bool _readingMail = false;

/// Reads new bank emails if a mailbox is connected. On opening the app, not
/// more often than every five minutes ([force] is the user asking). Null when
/// a read is already going on.
Future<int?> readMailNow(WidgetRef ref, {bool force = false, void Function(int done, int of)? onProgress}) async {
  if (_readingMail) return null;
  final List<EmailStatus> boxes = await ref.read(emailSyncProvider).boxes();
  if (boxes.isEmpty || !ref.context.mounted || _readingMail) return boxes.isEmpty ? 0 : null;
  final int recent = ref.read(clockProvider)() - 5 * 60 * 1000;
  if (!force && boxes.every((EmailStatus b) => b.needsUser || (b.olderSince == null && (b.lastOk ?? 0) > recent))) {
    return 0;
  }
  _readingMail = true;
  try {
    final int n = await ref.read(emailSyncProvider).run(onProgress: onProgress);
    debugPrint('Phoebe: read $n bank emails');
    return n;
  } finally {
    _readingMail = false;
    if (ref.context.mounted) ref.invalidate(mailboxesProvider);
  }
}

/// Reloads every list and total built from transactions. They follow the
/// database by themselves; screens call this after an edit as well, so a
/// missed signal can never leave old figures on screen.
void refreshTransactions(ProviderContainer c) {
  c
    ..invalidate(monthTransactionsProvider)
    ..invalidate(allTransactionsProvider)
    ..invalidate(monthlySpendProvider)
    ..invalidate(recentTransactionsProvider)
    ..invalidate(spendByCategoryProvider)
    ..invalidate(monthIncomeProvider)
    ..invalidate(last30DaysProvider)
    ..invalidate(dayTransactionsProvider)
    ..invalidate(accountSummariesProvider);
}

/// One day's transactions, newest first, by the day's start (IST).
final dayTransactionsProvider = StreamProvider.autoDispose.family<List<TxnView>, int>(
  (Ref ref, int day) => ref.watch(transactionsRepositoryProvider).watch(from: day, to: day + dayMs),
);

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

/// Overridden in `main`; tests stay offline.
final Provider<MarketRate> marketRateProvider = Provider<MarketRate>((Ref ref) => (_, _) async => null);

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
    // A background isolate may have written since the last look; streams
    // here only notice their own connection's writes.
    final PhoebeDatabase db = ref.read(databaseProvider);
    db.markTablesUpdated(db.allTables);
    try {
      final int missed = await ref.read(smsHistoryImporterProvider).catchUp();
      if (missed > 0) debugPrint('Phoebe: caught up on $missed SMS');
    } catch (e) {
      debugPrint('Phoebe: SMS catch-up failed: $e');
    }
    final Stopwatch sw = Stopwatch()..start();
    final bool ran = await ref.read(inboxProcessorProvider).run(ref.read(rawInboxProvider));
    debugPrint('Phoebe: process_inbox ${ran ? 'ran in ${sw.elapsedMilliseconds} ms' : 'skipped (another run holds the lock)'}');
    await repriceEstimates(db, ref.read(marketRateProvider));
    await ref.read(fundsRepositoryProvider).applyAutomatic();
    if (!ran) {
      // The holder may be a run that was killed; its lock goes stale, so
      // try once more after that instead of waiting for the next resume.
      Future<void>.delayed(const Duration(milliseconds: InboxProcessor.lockStaleMs + 5000), () {
        if (ref.context.mounted) processInboxNow(ref);
      });
    }
    if (kDebugMode) await _logInboxState(ref.read(databaseProvider));
  } catch (e, st) {
    debugPrint('Phoebe: process_inbox failed: $e\n$st');
  }
  if (!ref.context.mounted) return;
  ref.invalidate(lastRunProvider);
  ref.invalidate(notesEnabledProvider);
  await syncCategoryNotes(ref);
}

/// Debug builds only: status counts and the commonest failure reasons, so
/// the phone's log shows what processing did without opening the database.
Future<void> _logInboxState(PhoebeDatabase db) async {
  final List<RawEvent> all = await db.select(db.rawEvents).get();
  final Map<String, int> byStatus = <String, int>{};
  final Map<String, int> reasons = <String, int>{};
  for (final RawEvent e in all) {
    byStatus[e.status.name] = (byStatus[e.status.name] ?? 0) + 1;
    if (e.status == RawStatus.failed) {
      final String k = '${e.origin} ${e.parserId ?? '-'}: ${e.error}';
      reasons[k] = (reasons[k] ?? 0) + 1;
    }
  }
  debugPrint('Phoebe: events ${all.length} $byStatus');
  final List<MapEntry<String, int>> top = reasons.entries.toList()..sort((a, b) => b.value - a.value);
  for (final MapEntry<String, int> r in top.take(12)) {
    debugPrint('Phoebe: failed x${r.value} ${r.key}');
  }
  final Map<String, int> shapes = <String, int>{};
  for (final RawEvent e in all) {
    if (e.status != RawStatus.failed || !RegExp('HDFC|PAYZAP', caseSensitive: false).hasMatch(e.origin)) continue;
    final String t = e.body.replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r'\d'), '9');
    final String k = t.substring(0, t.length < 50 ? t.length : 50);
    shapes[k] = (shapes[k] ?? 0) + 1;
  }
  final List<MapEntry<String, int>> ts = shapes.entries.toList()..sort((a, b) => b.value - a.value);
  for (final MapEntry<String, int> r in ts.take(25)) {
    debugPrint('Phoebe: hdfc-failed x${r.value} ${r.key}');
  }
  for (final RawEvent e in all.where((RawEvent e) => e.status == RawStatus.failed && e.body.startsWith('Credit Alert!')).take(3)) {
    debugPrint('Phoebe: sample ${e.origin} at=${e.receivedAt} err=${e.error} body=${jsonEncode(e.body)}');
  }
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

final Provider<ImageFilePicker> imageFilePickerProvider = Provider<ImageFilePicker>(
  (Ref ref) => const MethodChannelImageFilePicker(),
);

final Provider<TextFilePicker> textFilePickerProvider = Provider<TextFilePicker>(
  (Ref ref) => const MethodChannelTextFilePicker(),
);
