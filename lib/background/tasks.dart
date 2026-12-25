import 'package:workmanager/workmanager.dart';

import '../data/db/database.dart';
import '../data/db/open.dart';
import '../data/fx/fx_rates.dart';
import '../data/fx/reprice.dart';
import '../data/inbox/inbox_processor.dart';
import '../data/notify/category_notifier.dart';
import '../data/repositories/categorization_repository.dart';
import '../data/repositories/funds_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../domain/parsing/parsers/all.dart';
import '../domain/parsing/registry.dart';
import '../platform/home_widgets.dart';
import '../platform/note_poster.dart';
import '../platform/raw_inbox_sqlite.dart';

/// Task names shared with Kotlin (`capture/InboxWork.kt`). Never rename.
const String processInboxTask = 'process_inbox';
const String processInboxPeriodicTask = 'process_inbox_periodic';
const String chooseCategoryTask = 'choose_category';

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
}

/// The `process_inbox` task body for a background isolate. Opens its own
/// connection to the encrypted database and closes it when done.
Future<bool> runProcessInbox(String filesDir) async {
  final PhoebeDatabase db = await openEncryptedDatabase(filesDir: filesDir);
  try {
    await InboxProcessor(db, ParserRegistry(allParsers))
        .run(SqliteRawInbox('$filesDir/${SqliteRawInbox.fileName}'));
    await repriceEstimates(db, fetchMarketRate);
    await FundsRepository(db).applyAutomatic();
    await _syncNotes(db, filesDir);
    await updateHomeWidgets(db);
    return true;
  } finally {
    await db.close();
  }
}
