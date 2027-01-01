import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/settings_repository.dart';
import 'package:phoebe/data/update/app_update.dart';
import 'package:phoebe/features/update/update_card.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';

class _Updates extends AppUpdates {
  _Updates(SettingsRepository s) : super(settings: s, installer: _None(), variant: 'arm64-v8a');
  AppRelease? release = AppRelease(version: '0.1.5', file: 'f', apk: Uri(), sums: Uri(), bytes: 31834067, notes: '**Cards read again.** Use `this`.\n\n- One [link](https://x.example)');
  late void Function(double) progress;
  late void Function() ready;
  Completer<bool> answer = Completer<bool>();

  @override
  Future<AppRelease?> check() async => release;

  @override
  Future<bool> install(AppRelease r, {required void Function(double done) onProgress, required void Function() onReady}) {
    progress = onProgress;
    ready = onReady;
    return (answer = Completer<bool>()).future;
  }
}

class _None implements AppInstaller {
  @override
  Future<String> version() async => '0.1.4';
  @override
  Future<String> download(Uri url, String file, void Function(int bytes) onBytes) async => '';
  @override
  Future<void> discard() async {}
  @override
  Future<bool> install(String path, String sha256) async => true;
}

void main() {
  late _Updates updates;
  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [appUpdatesProvider.overrideWithValue(updates)],
      child: MaterialApp(theme: buildPhoebeTheme(), home: const Scaffold(body: UpdateCard())),
    ));
    await tester.pump();
  }

  setUp(() => updates = _Updates(SettingsRepository(PhoebeDatabase(NativeDatabase.memory()))));

  testWidgets('nothing shows without a newer release', (WidgetTester tester) async {
    updates.release = null;
    await open(tester);
    expect(find.textContaining('Update'), findsNothing);
  });

  testWidgets('one press downloads, then Android asks; a failure can be tried again', (WidgetTester tester) async {
    await open(tester);
    expect(find.text('Update available'), findsOneWidget);
    expect(find.text('Version 0.1.5 · 32 MB'), findsOneWidget);
    await tester.tap(find.text('Update'));
    await tester.pump();
    updates.progress(0.434);
    await tester.pump();
    expect(find.text('Downloading… 43%'), findsOneWidget);
    expect(find.text('Update'), findsNothing, reason: 'not twice at once');
    updates.ready();
    await tester.pump();
    expect(find.text('Tap Update when your phone asks.'), findsOneWidget);
    updates.answer.completeError(const UpdateException('Your phone is out of space.'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Your phone is out of space.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.text('Downloading… 0%'), findsOneWidget);
    updates.answer.complete(false);
    await tester.pump();
    await tester.pump();
    expect(find.text('Update'), findsOneWidget);
  });

  testWidgets('release notes show only when asked for', (WidgetTester tester) async {
    await open(tester);
    expect(find.textContaining('Cards read again'), findsNothing);
    await tester.tap(find.text("What's new"));
    await tester.pumpAndSettle();
    expect(find.text("What's new in 0.1.5"), findsOneWidget);
    expect(find.text('Cards read again. Use this.', findRichText: true), findsOneWidget);
    expect(find.text('One link', findRichText: true), findsOneWidget);
  });
}
