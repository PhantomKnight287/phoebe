import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/db/erase.dart';
import 'package:phoebe/data/inbox/raw_inbox_source.dart';
import 'package:phoebe/data/repositories/categories_repository.dart';
import 'package:phoebe/domain/enums.dart';

class CountingInbox implements RawInboxSource {
  int cleared = 0;
  @override
  Future<List<InboxRow>> read({int limit = 200}) async => const <InboxRow>[];
  @override
  Future<void> delete(List<int> ids) async {}
  @override
  Future<void> clearAll() async => cleared++;
}

void main() {
  test('eraseAll empties every table, restores seed categories and clears the inbox', () async {
    final PhoebeDatabase db = PhoebeDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final int acc = await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank));
    await db.into(db.accountCards).insert(AccountCardsCompanion.insert(accountId: acc, last4: '9473'));
    final int raw = await db.into(db.rawEvents).insert(RawEventsCompanion.insert(
        source: RawSource.sms, receivedAt: 1, body: 'x', contentHash: 'h'));
    final int t = await db.into(db.transactions).insert(TransactionsCompanion.insert(
        accountId: acc, direction: TxnDirection.debit, amountPaise: 1, occurredAt: 1, kind: TxnKind.expense, createdAt: 1, updatedAt: 1));
    await db.into(db.transactionSources).insert(TransactionSourcesCompanion.insert(transactionId: t, rawEventId: raw));
    await db.into(db.transferLinks).insert(TransferLinksCompanion.insert(
        outTxnId: t, type: TransferType.ccBill, matchedBy: MatchedBy.auto, createdAt: 1));
    await db.into(db.syncState).insert(SyncStateCompanion.insert(key: 'last_sms_id', value: '99'));
    await CategoriesRepository(db).add(name: 'Pets', icon: 'dog', colorToken: 'amber');
    final int g = await db.into(db.groups).insert(GroupsCompanion.insert(name: 'House', icon: 'house', colorToken: 'sand', kind: GroupKind.ongoing));
    final int f = await db.into(db.funds).insert(FundsCompanion.insert(name: 'Trip', icon: 'plane', colorToken: 'teal', linkedGroupId: Value<int?>(g)));
    await db.into(db.fundEntries).insert(FundEntriesCompanion.insert(
        fundId: f, type: FundEntryType.deposit, amountPaise: 1, occurredAt: 1, createdAt: 1, transactionId: Value<int?>(t)));

    final CountingInbox inbox = CountingInbox();
    await eraseAllData(db, inbox);

    for (final TableInfo<Table, dynamic> table in db.allTables) {
      // These come back as they were on day one.
      if (<String>['categories', 'groups', 'group_categories'].contains(table.actualTableName)) continue;
      final int n = (await db.customSelect('SELECT COUNT(*) AS n FROM ${table.actualTableName}').getSingle()).read<int>('n');
      expect(n, 0, reason: table.actualTableName);
    }
    final List<Category> cats = await CategoriesRepository(db).all();
    expect(cats, hasLength(21));
    expect(cats.any((Category c) => c.name == 'Pets'), isFalse);
    expect((await db.select(db.groups).get()).map((Group g) => g.name), <String>['House', 'Travel']);
    expect(inbox.cleared, 1);
  });
}
