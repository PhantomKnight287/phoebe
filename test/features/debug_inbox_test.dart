import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/db/tables.dart';
import 'package:phoebe/data/inbox/inbox_processor.dart';
import 'package:phoebe/data/notify/category_notifier.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/parsing/parser.dart';
import 'package:phoebe/domain/parsing/registry.dart';
import 'package:phoebe/features/debug_inbox/debug_inbox_screen.dart';
import 'package:phoebe/features/notes/note_apps_screen.dart';
import 'package:phoebe/features/settings/settings_screen.dart';
import 'package:phoebe/platform/file_picker.dart';
import 'package:phoebe/platform/note_capture.dart';
import 'package:phoebe/platform/sms_bridge.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/icons.dart';
import 'package:phoebe/ui/theme/theme.dart';

void main() {
  late PhoebeDatabase db;
  setUp(() => db = PhoebeDatabase(NativeDatabase.memory()));

  Future<void> event(String body, RawStatus status, {String origin = 'AB-ONE', String? error, String? parser, int at = 1}) =>
      db.into(db.rawEvents).insert(RawEventsCompanion.insert(
            source: RawSource.sms,
            origin: Value<String>(origin),
            receivedAt: at,
            body: body,
            contentHash: body,
            status: Value<RawStatus>(status),
            error: Value<String?>(error),
            parserId: Value<String?>(parser),
          ));

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 2; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pump(WidgetTester tester, {InboxProcessor? processor}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => 10),
        if (processor != null) inboxProcessorProvider.overrideWithValue(processor),
      ],
      child: MaterialApp(theme: buildPhoebeTheme(), home: const DebugInboxScreen()),
    ));
    await settle(tester);
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets("a notification's title is shown and copied", (WidgetTester tester) async {
    await db.into(db.rawEvents).insert(RawEventsCompanion.insert(
        source: RawSource.notification, origin: const Value<String>('app.one'), receivedAt: 1, title: const Value<String>('The title'), body: 'the body', contentHash: 't'));
    await pump(tester);
    expect(find.text('The title\nthe body'), findsOneWidget);
    expect(sampleText((await tester.runAsync(() => db.select(db.rawEvents).getSingle()))!), endsWith('Title: The title\n\nthe body'));
    await teardown(tester);
  });

  testWidgets('an app opens on the notifications kept from it', (WidgetTester tester) async {
    await event('from one', RawStatus.failed, origin: 'app.one');
    await event('from two', RawStatus.failed, origin: 'app.two');
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => 10),
        noteAccessProvider.overrideWith((Ref ref) async => true),
        noteAppsProvider.overrideWith((Ref ref) async => const <NoteApp>[
              NoteApp(id: 'app.one', name: 'One', on: true),
              NoteApp(id: 'app.none', name: 'None', on: true),
            ]),
      ],
      child: MaterialApp(theme: buildPhoebeTheme(), home: const NoteAppsScreen()),
    ));
    await settle(tester);
    expect(find.text('1 notification'), findsOneWidget);
    await tester.tap(find.text('One'));
    await settle(tester);
    await settle(tester);
    expect(find.text('from one'), findsOneWidget);
    expect(find.text('from two'), findsNothing);
    await tester.tap(find.byIcon(LucideIcons.arrowLeft).last);
    await settle(tester);
    await settle(tester);
    await tester.tap(find.text('None'));
    await settle(tester);
    await settle(tester);
    expect(find.textContaining('No notifications from None yet'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('lists unhandled messages by default, not parsed or ignored ones', (WidgetTester tester) async {
    await event('failed body', RawStatus.failed, error: 'No parser matched', at: 3);
    await event('pending body', RawStatus.pending, at: 2);
    await event('ignored body', RawStatus.ignored, parser: 'ignore.otp.v1');
    await event('parsed body', RawStatus.parsed);
    await pump(tester);
    expect(find.text('failed body'), findsOneWidget);
    expect(find.text('pending body'), findsOneWidget);
    expect(find.text('No parser matched'), findsOneWidget);
    expect(find.text('ignored body'), findsNothing);
    expect(find.text('parsed body'), findsNothing);

    await tester.tap(find.text('Ignored'));
    await settle(tester);
    expect(find.text('ignored body'), findsOneWidget);
    expect(find.text('ignore.otp.v1'), findsOneWidget);
    expect(find.text('failed body'), findsNothing);

    await tester.tap(find.text('All'));
    await settle(tester);
    expect(find.text('parsed body'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('filters by sender', (WidgetTester tester) async {
    await event('from one', RawStatus.failed, origin: 'AB-ONE');
    await event('from two', RawStatus.failed, origin: 'XY-TWO');
    await pump(tester);
    await tester.tap(find.text('XY-TWO').first);
    await settle(tester);
    expect(find.text('from two'), findsOneWidget);
    expect(find.text('from one'), findsNothing);
    await tester.tap(find.text('All senders'));
    await settle(tester);
    expect(find.text('from one'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('empty state', (WidgetTester tester) async {
    await pump(tester);
    expect(find.text('Nothing waiting. Every captured message was read or ignored.'), findsOneWidget);
    await teardown(tester);
  });

  testWidgets('a message opens in a sheet and can be copied for a sample', (WidgetTester tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (MethodCall c) async {
      if (c.method == 'Clipboard.setData') copied = (c.arguments as Map<Object?, Object?>)['text'] as String?;
      return null;
    });
    await event('Rs.10 something unknown', RawStatus.failed, error: 'No parser matched');
    await pump(tester);
    await tester.tap(find.text('Rs.10 something unknown'));
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Copy message'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.text('Copy message'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(copied, contains('Rs.10 something unknown'));
    expect(copied, contains('AB-ONE'));
    await teardown(tester);
  });

  group('Try again while another run holds the pipeline', () {
    const String busy = 'Another run is still busy; try again in a minute.';
    InboxProcessor patient(Duration patience) => InboxProcessor(db, ParserRegistry(const <TxnParser>[]),
        now: () => 10, lockPatience: patience, lockPoll: const Duration(milliseconds: 5));
    Future<void> hold() =>
        db.into(db.syncState).insert(SyncStateCompanion.insert(key: InboxProcessor.lockKey, value: 'other|0'));

    Future<void> tryAgain(WidgetTester tester) async {
      await tester.tap(find.text('Rs.10 something unknown'));
      for (int i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.tap(find.text('Try again'));
      for (int i = 0; i < 4; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    testWidgets('says so when the run stays busy', (WidgetTester tester) async {
      await event('Rs.10 something unknown', RawStatus.failed, error: 'No parser matched');
      await hold();
      await pump(tester, processor: patient(const Duration(milliseconds: 30)));
      await tryAgain(tester);
      expect(find.text(busy), findsOneWidget);
      expect(find.text('Copy message'), findsNothing, reason: 'the sheet closed');
      await teardown(tester);
    });

    testWidgets('waits for it to finish, then tries without a word', (WidgetTester tester) async {
      await event('Rs.10 something unknown', RawStatus.failed, error: 'No parser matched');
      await hold();
      await pump(tester, processor: patient(const Duration(seconds: 5)));
      Future<void>.delayed(const Duration(milliseconds: 40), () async {
        await (db.delete(db.syncState)..where((SyncState s) => s.key.equals(InboxProcessor.lockKey))).go();
      }).ignore();
      await tryAgain(tester);
      expect(find.text(busy), findsNothing);
      expect(find.text('Copy message'), findsNothing, reason: 'the sheet closed');
      await teardown(tester);
    });
  });

  group('settings', () {
    Future<FakeSms> pumpSettings(WidgetTester tester, {TextFilePicker? picker, _Notes? notes}) async {
      final FakeSms sms = FakeSms();
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          smsBridgeProvider.overrideWithValue(sms),
          if (notes != null) ...[
            notePosterProvider.overrideWithValue(notes),
            requestNotesPermissionProvider.overrideWithValue(() async => notes.on = true),
          ],
          if (picker != null) textFilePickerProvider.overrideWithValue(picker),
        ],
        child: MaterialApp(theme: buildPhoebeTheme(), home: const SettingsScreen()),
      ));
      await settle(tester);
      return sms;
    }

    testWidgets('SMS access can be granted, then past SMS imported', (WidgetTester tester) async {
      final FakeSms sms = await pumpSettings(tester);
      expect(find.text('Allow SMS access'), findsOneWidget);
      await tester.tap(find.text('Allow SMS access'));
      await settle(tester);
      expect(sms.granted, isTrue);
      expect(find.text('Import past bank SMS'), findsOneWidget);
      await tester.tap(find.text('Import past bank SMS'));
      await settle(tester);
      expect(sms.imports, 1);
      expect(find.text('Imported 3 messages.'), findsOneWidget);
      await teardown(tester);
    });

    testWidgets('notifications can be allowed, and the row goes once they are', (WidgetTester tester) async {
      final _Notes notes = _Notes();
      await pumpSettings(tester, notes: notes);
      await tester.tap(find.text('Allow notifications'));
      await settle(tester);
      expect(notes.on, isTrue);
      expect(find.text('Allow notifications'), findsNothing);
      await teardown(tester);
    });

    testWidgets('own UPI ids can be saved', (WidgetTester tester) async {
      await pumpSettings(tester);
      await tester.scrollUntilVisible(find.text('Your UPI IDs'), 200);
      await tester.ensureVisible(find.text('Your UPI IDs'));
      await tester.pump();
      await tester.tap(find.text('Your UPI IDs'));
      await settle(tester);
      await settle(tester); // the sheet is still sliding up
      await tester.enterText(find.byType(TextField), 'Me@ybl, nonsense');
      await tester.tap(find.text('Save'));
      await settle(tester);
      await settle(tester);
      expect(find.text('me@ybl'), findsOneWidget);
      await teardown(tester);
    });

    testWidgets('an Axio export can be imported from Settings', (WidgetTester tester) async {
      const String csv = '"DATE","TIME","PLACE","AMOUNT","DR/CR","ACCOUNT","EXPENSE","INCOME","CATEGORY","TAGS","NOTE"\r\n'
          '"2026-12-21","08:18 PM","CITY BUS","20","DR","HDFC  1270","Yes","\'-","TRAVEL","",""\r\n';
      await pumpSettings(tester, picker: FakePicker(csv));
      await tester.scrollUntilVisible(find.text('Import Axio export'), 200);
      await tester.ensureVisible(find.text('Import Axio export'));
      await tester.pump();
      await tester.tap(find.text('Import Axio export'));
      await settle(tester);
      await settle(tester);
      expect(find.text('Read 1 rows: 1 new, 0 matched what Phoebe already had.'), findsOneWidget);
      await teardown(tester);
    });

    testWidgets('a file that is not an Axio export says so', (WidgetTester tester) async {
      await pumpSettings(tester, picker: FakePicker('a,b\r\n1,2'));
      await tester.scrollUntilVisible(find.text('Import Axio export'), 200);
      await tester.ensureVisible(find.text('Import Axio export'));
      await tester.pump();
      await tester.tap(find.text('Import Axio export'));
      await settle(tester);
      expect(find.textContaining('not an Axio expense report'), findsOneWidget);
      await teardown(tester);
    });

    testWidgets('debug inbox opens from Settings', (WidgetTester tester) async {
      await pumpSettings(tester);
      await tester.scrollUntilVisible(find.text('Debug inbox'), 200);
      await tester.ensureVisible(find.text('Debug inbox'));
      await tester.pump();
      await tester.tap(find.text('Debug inbox'));
      for (int i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await settle(tester);
      expect(find.byType(DebugInboxScreen), findsOneWidget);
      await teardown(tester);
    });
  });
}

class _Notes extends NoNotes {
  bool on = false;
  @override
  Future<bool> enabled() async => on;
}

class FakeSms implements SmsBridge {
  bool granted = false;
  int imports = 0;
  @override
  Future<bool> hasPermission() async => granted;
  @override
  Future<bool> requestPermission() async => granted = true;
  @override
  Future<SmsImportResult> importHistory({required int afterId}) async {
    imports++;
    return const SmsImportResult(imported: 3, maxId: 9);
  }
}

class FakePicker implements TextFilePicker {
  FakePicker(this.text);
  final String? text;
  @override
  Future<String?> pickText() async => text;
}
