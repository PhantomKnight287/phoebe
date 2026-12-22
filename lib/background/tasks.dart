import 'package:workmanager/workmanager.dart';

import '../data/db/database.dart';
import '../data/db/open.dart';
import '../data/inbox/inbox_processor.dart';
import '../domain/parsing/parsers/all.dart';
import '../domain/parsing/registry.dart';
import '../platform/raw_inbox_sqlite.dart';

/// Task names shared with Kotlin (`capture/InboxWork.kt`). Never rename.
const String processInboxTask = 'process_inbox';
const String processInboxPeriodicTask = 'process_inbox_periodic';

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

/// The `process_inbox` task body for a background isolate. Opens its own
/// connection to the encrypted database and closes it when done.
Future<bool> runProcessInbox(String filesDir) async {
  final PhoebeDatabase db = await openEncryptedDatabase(filesDir: filesDir);
  try {
    await InboxProcessor(db, ParserRegistry(allParsers))
        .run(SqliteRawInbox('$filesDir/${SqliteRawInbox.fileName}'));
    return true;
  } finally {
    await db.close();
  }
}
