import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/db/db_key.dart';
import 'package:phoebe/data/db/open.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('a v1 database upgrades to the current schema and keeps its data', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');

    // v1 is v2 without account_cards.
    final Database raw = sqlite3.open(f.path);
    raw.execute(File('test/data/schemas/v2.sql').readAsStringSync());
    raw.execute("INSERT INTO accounts (name, type, last4) VALUES ('HDFC', 'bank', '1270')");
    raw.execute("INSERT INTO categories (name, icon, color_token) VALUES ('Groceries', 'x', 'green')");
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
    expect(await db.select(db.categories).get(), hasLength(1), reason: 'categories untouched');
  });

  test('a real v2 database upgrades with its accounts, transactions and categories intact', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');
    final Database raw = sqlite3.open(f.path);
    // The schema exactly as v2 created it (test/data/schemas/v2.sql).
    raw.execute(File('test/data/schemas/v2.sql').readAsStringSync());
    raw.execute("INSERT INTO categories (id, name, icon, color_token) VALUES (1, 'Groceries', 'x', 'green'), (2, 'Pets', 'dog', 'sky')");
    raw.execute("INSERT INTO accounts (id, name, type, last4, credit_limit_paise, due_day) VALUES (1, 'Axis', 'creditCard', '6478', 500, 5)");
    raw.execute("INSERT INTO transactions (id, account_id, direction, amount_paise, occurred_at, kind, category_id, created_at, updated_at) "
        "VALUES (7, 1, 'debit', 12345, 99, 'expense', 1, 1, 1)");
    raw.close();

    final PhoebeDatabase db = PhoebeDatabase(NativeDatabase(f));
    addTearDown(db.close);
    final Account a = (await db.select(db.accounts).get()).single;
    expect((a.last4, a.creditLimitPaise, a.dueDay, a.creditLineId), ('6478', 500, 5, null));
    final Txn t = (await db.select(db.transactions).get()).single;
    expect((t.id, t.amountPaise, t.categoryId, t.availableLimitPaise), (7, 12345, 1, null));
    final List<Category> c = await db.select(db.categories).get();
    expect(c.map((Category x) => x.seedKey), <String?>['Groceries', null], reason: 'built-in ones are recognised by name');
    expect(await db.select(db.creditLines).get(), isEmpty);
    expect((await db.customSelect('PRAGMA foreign_key_check').get()), isEmpty);
    expect((await db.customSelect('PRAGMA user_version').getSingle()).read<int>('user_version'), db.schemaVersion);
  });

  test('an upgrade that was killed halfway finishes on the next start', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');
    final Database raw = sqlite3.open(f.path);
    raw.execute(File('test/data/schemas/v2.sql').readAsStringSync());
    raw.execute('ALTER TABLE transactions ADD COLUMN available_limit_paise INTEGER');
    raw.close();
    final PhoebeDatabase db = PhoebeDatabase(NativeDatabase(f));
    addTearDown(db.close);
    expect(await db.select(db.transactions).get(), isEmpty);
    expect(await db.select(db.creditLines).get(), isEmpty);
  });

  test('v3 onwards: expenses filed under Transfers or Investments count', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');
    final Database raw = sqlite3.open(f.path);
    raw.execute(File('test/data/schemas/v3.sql').readAsStringSync());
    raw.execute("INSERT INTO categories (id, name, icon, color_token, counts_as_spend, seed_key) VALUES "
        "(1, 'Moved money', 'x', 'slate', 0, 'Transfers'), (2, 'Investments', 'x', 'teal', 0, 'Investments')");
    raw.close();
    final PhoebeDatabase db = PhoebeDatabase(NativeDatabase(f));
    addTearDown(db.close);
    expect((await db.select(db.categories).get()).map((Category c) => c.countsAsSpend), <bool>[true, true]);
    expect((await db.customSelect('PRAGMA user_version').getSingle()).read<int>('user_version'), db.schemaVersion);
  });

  test('rules made for masked payees keep working once the star is dropped', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');
    final Database raw = sqlite3.open(f.path);
    raw.execute(File('test/data/schemas/v3.sql').readAsStringSync());
    raw.execute("INSERT INTO categories (id, name, icon, color_token) VALUES (1, 'Food', 'x', 'sky')");
    raw.execute("INSERT INTO merchant_rules (match_type, pattern, category_id, origin, created_at) VALUES ('vpa', '*8051@ybl', 1, 'user', 1)");
    raw.execute("INSERT INTO merchants (normalized_key, display_name) VALUES ('*8051@ybl', '*8051@ybl'), ('8051@ybl', 'x')");
    raw.close();
    final PhoebeDatabase db = PhoebeDatabase(NativeDatabase(f));
    addTearDown(db.close);
    expect((await db.select(db.merchantRules).get()).single.pattern, '8051@ybl');
    expect(await db.select(db.merchants).get(), isNotEmpty);
  });

  test('v6 to v7 adds the example groups with their categories', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');
    final Database raw = sqlite3.open(f.path);
    raw.execute(File('test/data/schemas/v6.sql').readAsStringSync());
    raw.execute("INSERT INTO categories (id, name, icon, color_token, seed_key) VALUES (1, 'My rent', 'x', 'sand', 'Rent')");
    raw.close();
    final PhoebeDatabase db = PhoebeDatabase(NativeDatabase(f));
    addTearDown(db.close);
    expect((await db.select(db.groups).get()).map((Group g) => g.name), <String>['House', 'Travel']);
    expect((await db.select(db.groupCategories).get()).single.categoryId, 1);
  });

  test('v8 to v9 leaves every card as it was, its network unknown', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');
    final Database raw = sqlite3.open(f.path);
    raw.execute(File('test/data/schemas/v8.sql').readAsStringSync());
    raw.execute("INSERT INTO accounts (id, name, type, institution, last4, credit_limit_paise, due_day) "
        "VALUES (1, 'Regalia', 'creditCard', 'HDFC Bank', '3453', 500, 5), (2, 'Cash', 'cash', '', NULL, NULL, NULL)");
    raw.execute("INSERT INTO credit_lines (id, name, institution, limit_paise, created_at) VALUES (1, 'Regalia', 'HDFC Bank', 700, 1)");
    raw.close();
    for (int run = 0; run < 2; run++) {
      final PhoebeDatabase db = PhoebeDatabase(NativeDatabase(f));
      final List<Account> a = await db.select(db.accounts).get();
      expect(a.map((Account x) => (x.name, x.last4, x.creditLimitPaise, x.dueDay, x.network)),
          <Object>[('Regalia', '3453', 500, 5, null), ('Cash', null, null, null, null)]);
      final CreditLine l = await db.select(db.creditLines).getSingle();
      expect((l.name, l.limitPaise), ('', 700), reason: "a card's name was never the user's name for the limit");
      // As if killed before the version was written: the step runs again.
      if (run == 0) await db.customStatement('PRAGMA user_version = 8');
      await db.close();
    }
  });

  test('v9 to v10: every payment still counts in its own month, every vendor image is automatic', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');
    final Database raw = sqlite3.open(f.path);
    raw.execute(File('test/data/schemas/v9.sql').readAsStringSync());
    raw.execute("INSERT INTO accounts (id, name, type) VALUES (1, 'HDFC', 'bank')");
    raw.execute("INSERT INTO transactions (id, account_id, direction, amount_paise, occurred_at, kind, created_at, updated_at) "
        "VALUES (7, 1, 'debit', 12345, 99, 'expense', 1, 1)");
    raw.execute("INSERT INTO merchants (normalized_key, display_name) VALUES ('blinkit', 'Groceries app')");
    raw.close();
    for (int run = 0; run < 2; run++) {
      final PhoebeDatabase db = PhoebeDatabase(NativeDatabase(f));
      final Txn t = await db.select(db.transactions).getSingle();
      expect((t.amountPaise, t.countsFrom, t.countsMonths), (12345, null, 1));
      final Merchant m = await db.select(db.merchants).getSingle();
      expect((m.displayName, m.logo), ('Groceries app', ''));
      if (run == 0) await db.customStatement('PRAGMA user_version = 9');
      await db.close();
    }
  });

  test('v10 to v11: cards and shared limits stay as they were, and bills can be kept', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');
    final Database raw = sqlite3.open(f.path);
    raw.execute(File('test/data/schemas/v10.sql').readAsStringSync());
    raw.execute("INSERT INTO credit_lines (id, name, institution, limit_paise, created_at) VALUES (1, 'Mine', 'HDFC Bank', 1000000, 1)");
    raw.execute("INSERT INTO accounts (id, name, type, last4, opening_balance_paise, credit_line_id) VALUES (1, 'Pixel', 'creditCard', '2809', 77, 1)");
    raw.close();
    for (int run = 0; run < 2; run++) {
      final PhoebeDatabase db = PhoebeDatabase(NativeDatabase(f));
      final Account a = await db.select(db.accounts).getSingle();
      expect((a.name, a.openingBalancePaise, a.creditLineId, a.limitAt), ('Pixel', 77, 1, null));
      final CreditLine l = await db.select(db.creditLines).getSingle();
      expect((l.name, l.limitPaise, l.limitAt), ('Mine', 1000000, null));
      await db.into(db.owedMarks).insert(OwedMarksCompanion.insert(accountId: 1, at: 1, owedPaise: 5));
      if (run == 0) await db.customStatement('PRAGMA user_version = 10');
      await db.close();
    }
  });

  test('v11 to v12: categories keep everything and have no description yet', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');
    final Database raw = sqlite3.open(f.path);
    raw.execute(File('test/data/schemas/v11.sql').readAsStringSync());
    raw.execute("INSERT INTO categories (id, name, icon, color_token, seed_key) VALUES (1, 'My food', 'utensils', 'orange', 'Food & Dining')");
    raw.close();
    for (int run = 0; run < 2; run++) {
      final PhoebeDatabase db = PhoebeDatabase(NativeDatabase(f));
      final Category c = await db.select(db.categories).getSingle();
      expect((c.name, c.icon, c.seedKey, c.description), ('My food', 'utensils', 'Food & Dining', ''));
      if (run == 0) await db.customStatement('PRAGMA user_version = 11');
      await db.close();
    }
  });

  test('v12 to v13: categories keep their description and have no picture', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');
    final Database raw = sqlite3.open(f.path);
    raw.execute(File('test/data/schemas/v12.sql').readAsStringSync());
    raw.execute("INSERT INTO categories (id, name, icon, color_token, seed_key, description) VALUES (1, 'My food', 'utensils', 'orange', 'Food & Dining', 'Eating out')");
    raw.close();
    for (int run = 0; run < 2; run++) {
      final PhoebeDatabase db = PhoebeDatabase(NativeDatabase(f));
      final Category c = await db.select(db.categories).getSingle();
      expect((c.name, c.icon, c.seedKey, c.description, c.image), ('My food', 'utensils', 'Food & Dining', 'Eating out', ''));
      if (run == 0) await db.customStatement('PRAGMA user_version = 12');
      await db.close();
    }
  });

  test('v13 to v14: every account stays as it was, with nothing reserved', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');
    final Database raw = sqlite3.open(f.path);
    raw.execute(File('test/data/schemas/v13.sql').readAsStringSync());
    raw.execute("INSERT INTO accounts (id, name, type, last4, opening_balance_paise) VALUES (1, 'Salary', 'bank', '1270', 77)");
    raw.close();
    for (int run = 0; run < 2; run++) {
      final PhoebeDatabase db = PhoebeDatabase(NativeDatabase(f));
      final Account a = await db.select(db.accounts).getSingle();
      expect((a.name, a.last4, a.openingBalancePaise, a.reservePaise), ('Salary', '1270', 77, 0));
      if (run == 0) await db.customStatement('PRAGMA user_version = 13');
      await db.close();
    }
  });

  test('a phone that ran the reserve as v12 gets the columns it missed', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');
    final Database raw = sqlite3.open(f.path);
    raw.execute(File('test/data/schemas/v11.sql').readAsStringSync());
    raw.execute('ALTER TABLE accounts ADD COLUMN reserve_paise INTEGER NOT NULL DEFAULT 0');
    raw.execute("INSERT INTO accounts (id, name, type, reserve_paise) VALUES (1, 'Salary', 'bank', 500)");
    raw.execute("INSERT INTO categories (id, name, icon, color_token) VALUES (1, 'Food', 'x', 'sky')");
    raw.execute('PRAGMA user_version = 12');
    raw.close();
    final PhoebeDatabase db = PhoebeDatabase(NativeDatabase(f));
    addTearDown(db.close);
    expect((await db.select(db.accounts).getSingle()).reservePaise, 500);
    final Category c = await db.select(db.categories).getSingle();
    expect((c.name, c.description, c.image), ('Food', '', ''));
  });

  test('an encrypted v13 database, as on the phone, upgrades with its data', () async {
    final Directory tmp = Directory.systemTemp.createTempSync('phoebe_mig');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final File f = File('${tmp.path}/db.sqlite');
    final String key = 'ab' * 32;
    final Database raw = sqlite3.open(f.path)..execute(keyPragma(key));
    raw.execute(File('test/data/schemas/v13.sql').readAsStringSync());
    raw.execute("INSERT INTO accounts (id, name, type, opening_balance_paise) VALUES (1, 'Salary', 'bank', 77)");
    raw.execute("INSERT INTO transactions (id, account_id, direction, amount_paise, occurred_at, kind, created_at, updated_at) "
        "VALUES (7, 1, 'debit', 12345, 99, 'expense', 1, 1)");
    raw.close();
    final PhoebeDatabase db = PhoebeDatabase(encryptedExecutor(f, key));
    addTearDown(db.close);
    final Account a = await db.select(db.accounts).getSingle();
    expect((a.name, a.openingBalancePaise, a.reservePaise), ('Salary', 77, 0));
    expect((await db.select(db.transactions).getSingle()).amountPaise, 12345);
    expect((await db.customSelect('PRAGMA user_version').getSingle()).read<int>('user_version'), db.schemaVersion);
  });
}
