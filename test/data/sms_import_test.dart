import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/db/tables.dart';
import 'package:phoebe/data/inbox/inbox_processor.dart';
import 'package:phoebe/data/inbox/raw_inbox_source.dart';
import 'package:phoebe/data/inbox/sms_import.dart';
import 'package:phoebe/data/repositories/settings_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/parsing/parser.dart';
import 'package:phoebe/domain/parsing/registry.dart';
import 'package:phoebe/platform/sms_bridge.dart';

class MemInbox implements RawInboxSource {
  final List<InboxRow> rows = <InboxRow>[];
  @override
  Future<List<InboxRow>> read({int limit = 200}) async => rows.take(limit).toList();
  @override
  Future<void> delete(List<int> ids) async => rows.removeWhere((InboxRow r) => ids.contains(r.id));
  @override
  Future<void> clearAll() async => rows.clear();
}

/// Stands in for Kotlin: "imports" queued messages with ids above the cursor.
class FakeBridge implements SmsBridge {
  FakeBridge(this.inbox, this.phone);
  final MemInbox inbox;
  final Map<int, String> phone; // sms _id -> body
  final List<int> cursors = <int>[];
  @override
  Future<bool> hasPermission() async => true;
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<SmsImportResult> importHistory({required int afterId}) async {
    cursors.add(afterId);
    int max = afterId;
    int n = 0;
    for (final MapEntry<int, String> e in phone.entries) {
      if (e.key <= afterId) continue;
      if (e.key > max) max = e.key;
      inbox.rows.add(InboxRow(id: e.key, source: RawSource.sms, origin: 'AB-TESTER', receivedAt: e.key, body: e.value));
      n++;
    }
    return SmsImportResult(imported: n, maxId: max);
  }
}

void main() {
  late PhoebeDatabase db;
  setUp(() => db = PhoebeDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('imports from the stored cursor, saves the new cursor, and processes', () async {
    final MemInbox inbox = MemInbox();
    final FakeBridge bridge = FakeBridge(inbox, <int, String>{1: 'one', 2: 'two'});
    final SettingsRepository settings = SettingsRepository(db);
    final InboxProcessor proc = InboxProcessor(db, ParserRegistry(const <TxnParser>[]), now: () => 1);
    final SmsHistoryImporter importer =
        SmsHistoryImporter(bridge: bridge, settings: settings, processor: proc, inbox: inbox);

    expect(await importer.run(), (queued: 2, processed: true));
    expect(await settings.get(SmsHistoryImporter.cursorKey), '2');
    expect(inbox.rows, isEmpty);
    expect(await db.select(db.rawEvents).get(), hasLength(2));

    bridge.phone[3] = 'three';
    expect(await importer.run(), (queued: 1, processed: true));
    expect(bridge.cursors, <int>[0, 2]);
    expect(await db.select(db.rawEvents).get(), hasLength(3));
  });

  group('while another run holds the pipeline', () {
    Future<void> hold() => db
        .into(db.syncState)
        .insert(SyncStateCompanion.insert(key: InboxProcessor.lockKey, value: 'other|0'));
    Future<void> release() =>
        (db.delete(db.syncState)..where((SyncState s) => s.key.equals(InboxProcessor.lockKey))).go();
    SmsHistoryImporter make(MemInbox inbox, Duration patience) => SmsHistoryImporter(
          bridge: FakeBridge(inbox, <int, String>{1: 'one', 2: 'two'}),
          settings: SettingsRepository(db),
          processor: InboxProcessor(db, ParserRegistry(const <TxnParser>[]),
              now: () => 1, lockPatience: patience, lockPoll: const Duration(milliseconds: 5)),
          inbox: inbox,
        );

    test('the import waits for it, then shows the messages', () async {
      final MemInbox inbox = MemInbox();
      await hold();
      Future<void>.delayed(const Duration(milliseconds: 30), release).ignore();
      expect(await make(inbox, const Duration(seconds: 5)).run(), (queued: 2, processed: true));
      expect(await db.select(db.rawEvents).get(), hasLength(2));
    });

    test('the import says when it could not process yet', () async {
      final MemInbox inbox = MemInbox();
      await hold();
      expect(await make(inbox, const Duration(milliseconds: 30)).run(), (queued: 2, processed: false));
      expect(inbox.rows, hasLength(2), reason: 'still queued for the next run');
    });
  });

  group('catchUp on opening the app', () {
    late MemInbox inbox;
    late SettingsRepository settings;
    SmsHistoryImporter make(FakeBridge b) => SmsHistoryImporter(
        bridge: b, settings: settings, processor: InboxProcessor(db, ParserRegistry(const <TxnParser>[]), now: () => 1), inbox: inbox);
    setUp(() {
      inbox = MemInbox();
      settings = SettingsRepository(db);
    });

    test('fetches what arrived while the app was force-stopped, once', () async {
      await settings.set(SmsHistoryImporter.cursorKey, '2');
      final SmsHistoryImporter i = make(FakeBridge(inbox, <int, String>{1: 'a', 2: 'b', 3: 'missed', 4: 'missed too'}));
      expect(await i.catchUp(), 2);
      expect(inbox.rows.map((InboxRow r) => r.body), <String>['missed', 'missed too']);
      expect(await i.catchUp(), 0);
    });
    test('leaves the first import to the user', () async {
      expect(await make(FakeBridge(inbox, <int, String>{1: 'a'})).catchUp(), 0);
      expect(inbox.rows, isEmpty);
    });
  });
}
