import 'dart:ui';

import 'package:workmanager/workmanager.dart';

import 'tasks.dart';

/// WorkManager's headless entry point (plan §11). Must be top-level and kept
/// by the compiler.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((String task, Map<String, dynamic>? input) async {
    DartPluginRegistrant.ensureInitialized();
    final String? dir = input?['filesDir'] as String?;
    if (dir == null) return true; // Nothing we can do; do not retry forever.
    switch (task) {
      case processInboxTask:
        return runProcessInbox(dir);
      case imapPollTask:
        return runImapPoll(dir);
      case backupTask:
        return runBackup(dir);
      case chooseCategoryTask:
        return runChooseCategory(dir, txnId: input!['txn'] as int, categoryId: input['category'] as int);
      default:
        return true;
    }
  });
}
