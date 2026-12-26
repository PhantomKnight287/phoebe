import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/backup/backup_file.dart';
import 'package:phoebe/data/backup/backup_service.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/features/backup/backup_screen.dart';
import 'package:phoebe/platform/auth.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/fields.dart';

final int now = fromIst(2026, 12, 26, 13, 20);

class _Auth implements Authenticator {
  bool ok = true;
  @override
  Future<bool> authenticate(String reason) async => ok;
}

/// The service without files or encryption, which have their own tests.
class _Service extends BackupService {
  _Service(PhoebeDatabase db) : super(filesDir: '/nowhere', db: db);
  String? password, place, problem;
  int? last;
  bool weeklyOn = false, back = false;
  final List<String> did = <String>[];

  @override
  Future<BackupState> state() async => BackupState(
      hasPassword: password != null, weekly: weeklyOn, canGoBack: back, place: place, placeLasts: true,
      lastAt: last, lastPayments: last == null ? null : 2481, problem: problem);
  @override
  Future<void> setPassword(String p) async => password = p;
  @override
  Future<bool> choosePlace() async {
    place = 'Phoebe backup.phoebe';
    return true;
  }

  @override
  Future<void> setWeekly(bool on) async => weeklyOn = on;
  @override
  Future<void> now() async => last = fromIst(2026, 12, 26, 13, 20);
  @override
  Future<bool> pick() async => true;
  @override
  Future<BackupInfo> look(String p) async => p == password
      ? BackupInfo(at: last!, schema: 11, payments: 2481, accounts: 9)
      : throw const BackupProblem('Wrong password, or not a Phoebe backup.');
  @override
  Future<void> restore(String p) async => did.add('restored');
  @override
  void dropPicked() {}
}

void main() {
  late _Service service;
  late _Auth auth;
  setUp(() {
    service = _Service(PhoebeDatabase(NativeDatabase.memory()));
    auth = _Auth();
  });

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        backupServiceProvider.overrideWithValue(service),
        authenticatorProvider.overrideWithValue(auth),
        clockProvider.overrideWithValue(() => now),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildPhoebeTheme(),
        builder: (BuildContext c, Widget? w) =>
            MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(0.9)), child: w!),
        home: const BackupScreen(),
      ),
    ));
    await settle(tester);
  }

  Finder field(String l) => find.descendant(
      of: find.byWidgetPredicate((Widget w) => w is PhoebeTextField && w.label == l), matching: find.byType(TextField));
  Future<void> tap(WidgetTester tester, String s) async {
    await tester.ensureVisible(find.text(s));
    await tester.tap(find.text(s));
    await settle(tester);
  }

  testWidgets('setting it up is a password and a place, and then it looks after itself', (WidgetTester tester) async {
    await open(tester);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../ui/goldens/backup_new.png'));
    await tester.enterText(field('Backup password'), 'short');
    await tap(tester, 'Choose where to save it');
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    await tester.enterText(field('Backup password'), 'long enough');
    await tester.enterText(field('The same again'), 'long enoug');
    await tap(tester, 'Choose where to save it');
    expect(find.text('The two passwords are not the same.'), findsOneWidget);
    await tester.enterText(field('The same again'), 'long enough');
    auth.ok = false;
    await tap(tester, 'Choose where to save it');
    expect(service.password, null, reason: 'not the owner');
    auth.ok = true;
    await tap(tester, 'Choose where to save it');
    expect((service.password, service.weeklyOn), ('long enough', true));
    expect(find.text('Backed up and checked.'), findsOneWidget);
    expect(find.text('Last backup: Today, 1:20 pm'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../ui/goldens/backup_done.png'));
  });

  testWidgets('a problem is said', (WidgetTester tester) async {
    service
      ..password = 'x'
      ..place = 'p'
      ..problem = BackupService.heldMessage;
    await open(tester);
    expect(find.text(BackupService.heldMessage), findsOneWidget);
  });

  testWidgets('restoring shows what is in the file before anything is replaced', (WidgetTester tester) async {
    service
      ..password = 'long enough'
      ..place = 'p'
      ..last = now;
    await open(tester);
    await tap(tester, 'Open a backup');
    await tester.enterText(field('Password of that backup'), 'wrong');
    await tap(tester, 'Open');
    expect(find.text('Wrong password, or not a Phoebe backup.'), findsOneWidget);
    await tester.enterText(field('Password of that backup'), 'long enough');
    await tap(tester, 'Open');
    expect(find.text('From Today, 1:20 pm: 2481 payments in 9 accounts.'), findsOneWidget);
    expect(service.did, isEmpty);
    await tap(tester, 'Restore and restart');
    expect(service.did, <String>['restored']);
  });
}
