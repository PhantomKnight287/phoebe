import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/backup/backup_file.dart';
import 'package:phoebe/data/backup/restore_swap.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/db/open.dart';
import 'package:phoebe/data/repositories/transit_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/transit/one_pune.dart';

import '../helpers/one_pune.dart';

void main() {
  final String key = 'ab' * 32, otherPhone = 'cd' * 32;
  const String password = "it's a long pass";
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('phoebe_backup'));
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<Map<String, List<String>>> everything(PhoebeDatabase db) async => <String, List<String>>{
        for (final TableInfo<Table, dynamic> t in db.allTables)
          t.actualTableName: <String>[
            for (final QueryRow r in await db.customSelect('SELECT * FROM "${t.actualTableName}" ORDER BY 1, 2').get()) '${r.data}',
          ],
      };

  Future<Map<String, List<String>>> fill() async {
    final PhoebeDatabase db = PhoebeDatabase(encryptedExecutor(File('${tmp.path}/phoebe.db'), key));
    await TransitRepository(db).tap('9583', readOnePune(realLog())!);
    final int bank = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'HDFC ₹ ਪੈਸਾ', type: AccountType.bank));
    await db.into(db.transactions).insert(TransactionsCompanion.insert(
        accountId: bank, direction: TxnDirection.debit, amountPaise: 123456789012, occurredAt: 1, kind: TxnKind.expense, note: const Value<String>("O'Brien"), createdAt: 1, updatedAt: 1));
    await db.into(db.syncState).insert(SyncStateCompanion.insert(key: 'last_sms_id', value: '8229'));
    await db.into(db.syncState).insert(SyncStateCompanion.insert(key: 'inbox_lock', value: 'x|1'));
    final Map<String, List<String>> all = await everything(db);
    await db.close();
    Directory('${tmp.path}/pics').createSync();
    File('${tmp.path}/pics/17.png').writeAsBytesSync(<int>[1, 2, 3]);
    return all;
  }

  Future<BackupInfo> make() => BackupFile.create(
      dbPath: '${tmp.path}/phoebe.db', hexKey: key, password: password, picturesDir: '${tmp.path}/pics', out: '${tmp.path}/b.db', now: 77);

  Future<void> convert(String pass, {int schema = 99}) => BackupFile.convert(
      path: '${tmp.path}/b.db', password: pass, hexKey: otherPhone, out: '${tmp.path}/new/part.db', picturesDir: '${tmp.path}/new/pics', schema: schema);

  test('acceptance: on another phone, everything is there exactly', () async {
    final Map<String, List<String>> before = await fill();
    final BackupInfo info = await make();
    expect((info.at, info.payments, info.accounts), (77, 10, 2));

    Directory('${tmp.path}/new').createSync();
    await convert(' $password ');
    final RestoreSwap swap = RestoreSwap('${tmp.path}/new', 'phoebe.db')
      ..prepare(File('${tmp.path}/new/part.db'), old: File('${tmp.path}/new/old')..writeAsStringSync('old'));
    swap.finish();
    final PhoebeDatabase db = PhoebeDatabase(encryptedExecutor(swap.current, otherPhone));
    final Map<String, List<String>> after = await everything(db);
    for (final String t in before.keys.where((String t) => t != 'sync_state')) {
      expect(after[t], before[t], reason: t);
    }
    expect(after['sync_state'], hasLength(before['sync_state']!.length - 1), reason: 'only the lock is gone');
    expect(after['sync_state']!.join(), allOf(contains('last_sms_id, value: 0'), contains('transit:')));
    expect((await db.customSelect('PRAGMA foreign_key_check').get()), isEmpty);
    expect((await db.customSelect('PRAGMA user_version').getSingle()).data.values.single, db.schemaVersion);
    await db.close();
    expect(File('${tmp.path}/new/pics/17.png').readAsBytesSync(), <int>[1, 2, 3]);
  });

  test('without the password the file says nothing', () async {
    await fill();
    await make();
    final List<int> raw = File('${tmp.path}/b.db').readAsBytesSync();
    final String text = String.fromCharCodes(raw);
    for (final String s in <String>['SQLite format', 'HDFC', 'Pune', 'transactions']) {
      expect(text, isNot(contains(s)));
    }
    await expectLater(BackupFile.read('${tmp.path}/b.db', 'wrong'),
        throwsA(isA<BackupProblem>().having((BackupProblem p) => p.message, 'message', contains('Wrong password'))));
  });

  test('damaged, foreign and newer files are refused, and leave nothing behind', () async {
    await fill();
    await make();
    Directory('${tmp.path}/new').createSync();
    await expectLater(convert(password, schema: 1),
        throwsA(isA<BackupProblem>().having((BackupProblem p) => p.message, 'message', contains('newer'))));
    final File b = File('${tmp.path}/b.db');
    final List<int> bytes = b.readAsBytesSync().toList();
    for (int i = bytes.length ~/ 2; i < bytes.length ~/ 2 + 50; i++) {
      bytes[i] ^= 0xff;
    }
    b.writeAsBytesSync(bytes);
    await expectLater(BackupFile.read(b.path, password), throwsA(isA<BackupProblem>()));
    b.writeAsStringSync('hello');
    await expectLater(BackupFile.read(b.path, password), throwsA(isA<BackupProblem>()));
    expect(File('${tmp.path}/new/part.db').existsSync(), isFalse);
  });

  test('it can be made while the app is using the database', () async {
    await fill();
    final PhoebeDatabase db = PhoebeDatabase(encryptedExecutor(File('${tmp.path}/phoebe.db'), key));
    final Future<BackupInfo> b = make();
    for (int i = 0; i < 40; i++) {
      await db.into(db.syncState).insert(SyncStateCompanion.insert(key: 'k$i', value: 'v'));
    }
    expect((await b).payments, 10);
    await db.close();
  });

  group('swap', () {
    late RestoreSwap s;
    setUp(() {
      s = RestoreSwap(tmp.path, 'phoebe.db');
      s.current.writeAsStringSync('old');
      File('${tmp.path}/part').writeAsStringSync('new');
    });
    test('nothing changes until the next start; then it can be undone', () {
      s.prepare(File('${tmp.path}/part'), old: s.current.copySync('${tmp.path}/old.part'));
      expect(s.current.readAsStringSync(), 'old');
      File('${s.current.path}-journal').writeAsStringSync('x');
      s.finish();
      expect((s.current.readAsStringSync(), File('${s.current.path}-journal').existsSync(), s.canGoBack), ('new', false, true));
      s
        ..finish()
        ..prepareGoingBack()
        ..finish();
      expect((s.current.readAsStringSync(), s.canGoBack), ('old', false));
    });
  });
}
