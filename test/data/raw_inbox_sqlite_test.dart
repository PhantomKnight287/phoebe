import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/inbox/raw_inbox_source.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/platform/raw_inbox_sqlite.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('phoebe_inbox'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('a missing file reads as empty and is not created', () async {
    final File f = File('${tmp.path}/raw_inbox.db');
    final SqliteRawInbox inbox = SqliteRawInbox(f.path);
    expect(await inbox.read(), isEmpty);
    expect(f.existsSync(), isFalse);
  });

  test('reads rows Kotlin wrote, oldest first, then deletes them', () async {
    final String path = '${tmp.path}/raw_inbox.db';
    final Database k = sqlite3.open(path);
    k.execute(SqliteRawInbox.schema);
    k.execute("INSERT INTO raw_inbox (source, origin, received_at, title, body) VALUES ('sms','AB-ONE',2,'','second')");
    k.execute("INSERT INTO raw_inbox (source, origin, received_at, title, body) VALUES ('sms','AB-ONE',1,'','first')");
    k.execute("INSERT INTO raw_inbox (source, origin, received_at, title, body) VALUES ('fax','X',3,'','bad source')");
    k.close();

    final SqliteRawInbox inbox = SqliteRawInbox(path);
    final List<InboxRow> rows = await inbox.read();
    expect(rows.map((InboxRow r) => r.body), <String>['first', 'second']);
    expect(rows.first.source, RawSource.sms);
    expect(rows.first.origin, 'AB-ONE');
    expect(rows.first.receivedAt, 1);

    await inbox.delete(<int>[for (final InboxRow r in rows) r.id]);
    expect(await inbox.read(), isEmpty);
  });

  test('clearAll empties the queue', () async {
    final String path = '${tmp.path}/raw_inbox.db';
    final Database k = sqlite3.open(path);
    k.execute(SqliteRawInbox.schema);
    k.execute("INSERT INTO raw_inbox (source, origin, received_at, title, body) VALUES ('sms','AB-ONE',1,'','x')");
    k.close();
    final SqliteRawInbox inbox = SqliteRawInbox(path);
    await inbox.clearAll();
    expect(await inbox.read(), isEmpty);
  });
}
