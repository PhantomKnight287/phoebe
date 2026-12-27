import '../../platform/sms_bridge.dart';
import '../repositories/settings_repository.dart';
import 'inbox_processor.dart';
import 'raw_inbox_source.dart';

/// Plan §5.2 historical import: Kotlin queues past bank SMS into the raw
/// inbox from the stored cursor, then the normal pipeline processes them.
/// Re-running is safe: the cursor moves forward and content hashes dedupe.
class SmsHistoryImporter {
  SmsHistoryImporter({
    required this.bridge,
    required this.settings,
    required this.processor,
    required this.inbox,
  });

  static const String cursorKey = 'last_sms_id';

  final SmsBridge bridge;
  final SettingsRepository settings;
  final InboxProcessor processor;
  final RawInboxSource inbox;

  /// Queues bank SMS that arrived since the last look, without processing.
  /// Android delivers nothing to an app that was force-stopped, so opening
  /// the app has to ask. Does nothing before the first import, which is the
  /// user's to start, or without permission.
  Future<int> catchUp() async {
    final int? after = int.tryParse(await settings.get(cursorKey) ?? '');
    if (after == null || !await bridge.hasPermission()) return 0;
    final SmsImportResult r = await bridge.importHistory(afterId: after);
    if (r.maxId > after) await settings.set(cursorKey, '${r.maxId}');
    return r.imported;
  }

  /// How many messages were queued, and whether they were processed (and so
  /// show in the app). Waits for a run that is busy; if it stays busy, the
  /// messages stay queued for the next one.
  Future<({int queued, bool processed})> run() async {
    final int after = int.tryParse(await settings.get(cursorKey) ?? '') ?? 0;
    final SmsImportResult r = await bridge.importHistory(afterId: after);
    // The rows are already durable in the raw inbox, so moving the cursor
    // now cannot lose messages.
    if (r.maxId > after) await settings.set(cursorKey, '${r.maxId}');
    final bool processed = await processor.whenFree((InboxProcessor p) => p.run(inbox));
    return (queued: r.imported, processed: processed);
  }
}
