import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('a v1 database upgrades to the current schema and keeps its data', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');

    // Build a database as v1 left it: the current schema minus v2's
    // account_cards table, stamped user_version 1, with some data.
    final PhoebeDatabase fresh = PhoebeDatabase(NativeDatabase(f));
    await fresh.into(fresh.accounts).insert(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank, last4: const Value<String?>('1270')));
    await fresh.close();
    final Database raw = sqlite3.open(f.path);
    raw.execute('DROP TABLE account_cards');
    raw.execute('PRAGMA user_version = 1');
    raw.close();

    final PhoebeDatabase db = PhoebeDatabase(NativeDatabase(f));
    addTearDown(db.close);
    final List<Account> accounts = await db.select(db.accounts).get();
    expect(accounts.single.last4, '1270');
    await db.into(db.accountCards).insert(AccountCardsCompanion.insert(accountId: accounts.single.id, last4: '9473'));
    expect(await db.select(db.accountCards).get(), hasLength(1));
    expect((await db.customSelect('PRAGMA user_version').getSingle()).read<int>('user_version'), db.schemaVersion);
    expect(await db.select(db.categories).get(), hasLength(21), reason: 'seed data untouched');
  });
}
