import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/backup/backup_file.dart';
import 'package:phoebe/data/backup/backup_service.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/db/db_key.dart';
import 'package:phoebe/data/db/open.dart';
import 'package:phoebe/data/repositories/accounts_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/time.dart';

import '../helpers/fake_backup.dart';

class _Keys implements KeyStore {
  @override
  Future<String?> read() async => 'ab' * 32;
  @override
  Future<void> write(String hexKey) async => throw StateError('never');
}

void main() {
  late Directory tmp;
  late PhoebeDatabase db;
  late FakeBridge bridge;
  late MemBackupPassword password;
  late BackupService service;
  int now = fromIst(2026, 12, 26, 13);

  PhoebeDatabase open() => PhoebeDatabase(encryptedExecutor(File('${tmp.path}/phoebe.db'), 'ab' * 32));
  BackupService make() => BackupService(filesDir: tmp.path, db: db, bridge: bridge, keys: _Keys(), password: password, now: () => now);

  setUp(() async {
    now = DateTime.now().millisecondsSinceEpoch;
    tmp = Directory.systemTemp.createTempSync('phoebe_bs');
    db = open();
    bridge = FakeBridge(tmp.path);
    password = MemBackupPassword();
    service = make();
    await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank));
  });
  tearDown(() async {
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  Future<void> pay(int n) async {
    for (int i = 0; i < n; i++) {
      await db.into(db.transactions).insert(TransactionsCompanion.insert(
          accountId: 1, direction: TxnDirection.debit, amountPaise: 100, occurredAt: i, kind: TxnKind.expense, createdAt: 1, updatedAt: 1));
    }
  }

  Future<void> setUpBackup() async {
    await service.setPassword('long enough ');
    await service.choosePlace();
    await service.setWeekly(true);
  }

  test('nothing happens until it is set up', () async {
    await service.weekly();
    await expectLater(service.now(), throwsA(isA<BackupProblem>()));
    expect(bridge.saved, isNull);
    expect((await service.state()).isSetUp, isFalse);
  });

  test('weekly: at once, then not for a week, then again', () async {
    await setUpBackup();
    await pay(3);
    await service.weekly();
    expect((await BackupFile.read(bridge.saved!.path, 'long enough')).payments, 3);
    expect(((await service.state()).lastPayments, bridge.saves), (3, 1));
    now += 6 * dayMs;
    await service.weekly();
    expect(bridge.saves, 1);
    now += dayMs;
    await service.weekly();
    expect(bridge.saves, 2);
  });

  test('a place that fails is tried again without making another copy', () async {
    await setUpBackup();
    bridge.works = false;
    await expectLater(service.now(), throwsA(isA<BackupProblem>()));
    expect((await service.state()).lastAt, isNull);
    bridge.works = true;
    await service.weekly();
    expect((await service.state()).lastAt, isNotNull);
  });

  test('after data is lost, the weekly backup leaves the good one alone', () async {
    await setUpBackup();
    await pay(10);
    await service.now();
    await (db.delete(db.transactions)..where((t) => t.id.isBiggerThanValue(4))).go();
    now += 8 * dayMs;
    await service.weekly();
    expect((bridge.saves, (await service.state()).problem), (1, BackupService.heldMessage));
    await service.now();
    expect((bridge.saves, (await service.state()).problem, (await service.state()).lastPayments), (2, null, 4));
  });

  test('by hand and weekly at the same moment take turns', () async {
    await setUpBackup();
    await pay(2);
    await Future.wait(<Future<void>>[service.now(), service.weekly(), service.now()]);
    expect((await BackupFile.read(bridge.saved!.path, 'long enough')).payments, 2);
    expect(tmp.listSync().where((FileSystemEntity f) => f.path.endsWith('.part')), isEmpty);
  });

  test('restoring replaces everything at the next start, and can be undone', () async {
    await setUpBackup();
    await pay(2);
    await service.now();
    await pay(5);
    expect(await service.pick(), isTrue);
    expect((await service.look('long enough')).payments, 2);
    await password.clear();
    await service.restore('long enough');
    expect((bridge.restarts, await password.read()), (1, 'long enough'));
    // As `openEncryptedDatabase` does at the next start.
    finishRestore(tmp.path);
    db = open();
    service = make();
    expect(await db.select(db.transactions).get(), hasLength(2));
    expect((await service.state()).canGoBack, isTrue);
    await service.goBack();
    finishRestore(tmp.path);
    db = open();
    expect(await db.select(db.transactions).get(), hasLength(7));
  });

  test('restoring and going back work with the app\'s screens open', () async {
    await setUpBackup();
    await pay(2);
    await service.now();
    await pay(5);
    // What screens do: listen, some of them paused behind another page, some
    // in the middle of working out what to show.
    final List<StreamSubscription<Object?>> screens = <StreamSubscription<Object?>>[
      db.select(db.transactions).watch().listen((_) {}),
      db.select(db.accounts).watch().asyncMap((List<Account> a) => db.select(db.categories).get()).listen((_) {}),
      AccountsRepository(db).watchSummaries(monthStart: 0, monthEnd: 1).listen((_) {}),
      db.select(db.categories).watch().listen((_) {}),
    ];
    await Future<void>.delayed(const Duration(milliseconds: 100));
    screens.last.pause();
    await service.pick();
    await service.restore('long enough').timeout(const Duration(seconds: 10));
    expect(bridge.restarts, 1);
    // The app is gone at this point; here its connection has to be let go.
    for (final StreamSubscription<Object?> s in screens) {
      s.cancel().ignore();
    }
    finishRestore(tmp.path);
    db = open();
    service = make();
    expect(await db.select(db.transactions).get(), hasLength(2));
    final StreamSubscription<Object?> again = db.select(db.transactions).watch().listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    again.pause();
    await service.goBack().timeout(const Duration(seconds: 10));
    expect(bridge.restarts, 2);
    again.cancel().ignore();
    finishRestore(tmp.path);
    db = open();
    expect(await db.select(db.transactions).get(), hasLength(7));
  });

  test('a wrong password changes nothing', () async {
    await setUpBackup();
    await service.now();
    await service.pick();
    await expectLater(service.restore('nope nope'), throwsA(isA<BackupProblem>()));
    expect((bridge.restarts, await password.read()), (0, 'long enough'));
    expect(await db.select(db.accounts).get(), hasLength(1), reason: 'still open and working');
  });

  test('erasing forgets all of it but never touches the saved file', () async {
    await setUpBackup();
    await service.now();
    await service.forget();
    expect((await password.read(), await bridge.place(), bridge.saved!.existsSync()), (null, null, true));
    expect((await service.state()).lastAt, isNull);
  });
}
