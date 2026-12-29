import 'package:workmanager/workmanager.dart';

import '../data/backup/backup_service.dart';
import '../data/db/database.dart';
import '../data/db/open.dart';
import '../data/email/email_sync.dart';
import '../data/email/mail_source.dart';
import '../data/fx/fx_rates.dart';
import '../data/fx/reprice.dart';
import '../data/inbox/inbox_processor.dart';
import '../data/notify/category_notifier.dart';
import '../data/notify/reserve_alerts.dart';
import '../data/repositories/categorization_repository.dart';
import '../data/repositories/funds_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../domain/parsing/parsers/all.dart';
import '../domain/parsing/registry.dart';
import '../platform/home_widgets.dart';
import '../platform/mail_password.dart';
import '../platform/note_poster.dart';
import '../platform/raw_inbox_sqlite.dart';

/// Task names shared with Kotlin (`capture/InboxWork.kt`). Never rename.
const String processInboxTask = 'process_inbox';
const String processInboxPeriodicTask = 'process_inbox_periodic';
const String chooseCategoryTask = 'choose_category';
const String imapPollTask = 'imap_poll';
const String backupTask = 'backup';

/// Registers the periodic safety net: if an expedited run was dropped, the
/// inbox still drains within 15 minutes (plan §11).
Future<void> scheduleBackgroundWork(String filesDir) async {
  await Workmanager().registerPeriodicTask(
    processInboxPeriodicTask,
    processInboxTask,
    frequency: const Duration(minutes: 15),
    inputData: <String, Object>{'filesDir': filesDir},
    existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
  );
  // Bank emails, only when there is a connection. Does nothing until a
  // mailbox is connected.
  await Workmanager().registerPeriodicTask(
    imapPollTask,
    imapPollTask,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
    inputData: <String, Object>{'filesDir': filesDir},
    existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
  );
  await Workmanager().registerPeriodicTask(
    backupTask,
    backupTask,
    frequency: const Duration(hours: 12),
    inputData: <String, Object>{'filesDir': filesDir},
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

/// Makes the weekly backup when it is due. Kotlin's `BackupCopyWorker` saves it.
Future<bool> runBackup(String filesDir) async {
  final PhoebeDatabase db = await openEncryptedDatabase(filesDir: filesDir);
  try {
    await BackupService(filesDir: filesDir, db: db).makeIfDue();
    return true;
  } finally {
    await db.close();
  }
}

/// Reads new bank emails with the app closed.
Future<bool> runImapPoll(String filesDir) async {
  final PhoebeDatabase db = await openEncryptedDatabase(filesDir: filesDir);
  try {
    final int read = await EmailSync(
      settings: SettingsRepository(db),
      password: const SecureMailPassword(),
      processor: InboxProcessor(db, ParserRegistry(allParsers)),
      source: ImapMailSource.new,
    ).run();
    if (read > 0) {
      await FundsRepository(db).applyAutomatic();
      await _syncNotes(db, filesDir);
      await updateHomeWidgets(db);
    }
    return true;
  } finally {
    await db.close();
  }
}

/// Queues a category picked on a notification. Each choice is its own work
/// item, so two quick taps are both kept.
Future<void> scheduleChooseCategory(String filesDir, {required int txnId, required int categoryId}) =>
    Workmanager().registerOneOffTask(
      '$chooseCategoryTask-$txnId',
      chooseCategoryTask,
      inputData: <String, Object>{'filesDir': filesDir, 'txn': txnId, 'category': categoryId},
      existingWorkPolicy: ExistingWorkPolicy.replace,
      outOfQuotaPolicy: OutOfQuotaPolicy.runAsNonExpeditedWorkRequest,
    );

/// Applies that choice, then refreshes the shade: other notifications for
/// the same merchant go away, and a failed choice is asked again.
Future<bool> runChooseCategory(String filesDir, {required int txnId, required int categoryId}) async {
  final PhoebeDatabase db = await openEncryptedDatabase(filesDir: filesDir);
  try {
    try {
      await CategorizationRepository(db).choose(txnId, categoryId);
    } catch (_) {
      // The transaction or category was deleted meanwhile.
    }
    await _syncNotes(db, filesDir);
    await updateHomeWidgets(db);
    return true;
  } finally {
    await db.close();
  }
}

Future<void> _syncNotes(PhoebeDatabase db, String filesDir) async {
  final LocalNotePoster poster = LocalNotePoster(filesDir);
  await poster.init();
  await CategoryNotifier(CategorizationRepository(db), poster, SettingsRepository(db)).sync();
  await ReserveAlerts(db).sync(poster);
}

/// The `process_inbox` task body for a background isolate. Opens its own
/// connection to the encrypted database and closes it when done.
///
/// A run that is busy elsewhere (the open app) may have drained the queue
/// before a new SMS arrived, so this waits for it rather than skipping, and
/// if it stays busy returns false: WorkManager then tries again later.
Future<bool> runProcessInbox(String filesDir) async {
  final PhoebeDatabase db = await openEncryptedDatabase(filesDir: filesDir);
  try {
    final bool ran = await InboxProcessor(db, ParserRegistry(allParsers))
        .whenFree((InboxProcessor p) => p.run(SqliteRawInbox('$filesDir/${SqliteRawInbox.fileName}')));
    if (!ran) return false;
    await repriceEstimates(db, fetchMarketRate);
    await FundsRepository(db).applyAutomatic();
    await _syncNotes(db, filesDir);
    await updateHomeWidgets(db);
    return true;
  } finally {
    await db.close();
  }
}
