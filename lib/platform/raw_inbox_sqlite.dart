import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import '../data/db/busy.dart';
import '../data/inbox/raw_inbox_source.dart';
import '../domain/enums.dart';

/// Reads the plain `raw_inbox.db` that Kotlin's capture code writes
/// (`RawInbox.kt`). The schema here and in Kotlin must stay identical.
/// Rows live only seconds: they are deleted once copied into the encrypted
/// database.
class SqliteRawInbox implements RawInboxSource {
  SqliteRawInbox(this.path);
  final String path;

  static const String fileName = 'raw_inbox.db';

  static const String schema = '''
CREATE TABLE IF NOT EXISTS raw_inbox (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source TEXT NOT NULL,
  origin TEXT NOT NULL,
  received_at INTEGER NOT NULL,
  title TEXT NOT NULL DEFAULT '',
  body TEXT NOT NULL
)''';

  T? _withDb<T>(T Function(Database db) f) {
    if (!File(path).existsSync()) return null;
    final Database db = sqlite3.open(path, mode: OpenMode.readWrite);
    try {
      waitWhenBusy(db);
      db.execute(schema);
      return f(db);
    } finally {
      db.close();
    }
  }

  @override
  Future<List<InboxRow>> read({int limit = 200}) async {
    return _withDb((Database db) {
          final List<InboxRow> out = <InboxRow>[];
          final List<int> junk = <int>[];
          final ResultSet rs = db.select(
            'SELECT id, source, origin, received_at, title, body FROM raw_inbox ORDER BY received_at, id LIMIT ?',
            <Object>[limit],
          );
          for (final Row r in rs) {
            final RawSource? source = RawSource.values.asNameMap()[r['source'] as String];
            if (source == null) {
              // Never loop on a row Dart cannot read; drop it.
              junk.add(r['id'] as int);
              continue;
            }
            out.add(InboxRow(
              id: r['id'] as int,
              source: source,
              origin: r['origin'] as String,
              receivedAt: r['received_at'] as int,
              title: r['title'] as String,
              body: r['body'] as String,
            ));
          }
          if (junk.isNotEmpty) _deleteIn(db, junk);
          return out;
        }) ??
        <InboxRow>[];
  }

  @override
  Future<void> delete(List<int> ids) async {
    if (ids.isEmpty) return;
    _withDb((Database db) => _deleteIn(db, ids));
  }

  @override
  Future<void> clearAll() async {
    _withDb((Database db) => db.execute('DELETE FROM raw_inbox'));
  }

  void _deleteIn(Database db, List<int> ids) {
    db.execute(
      'DELETE FROM raw_inbox WHERE id IN (${List<String>.filled(ids.length, '?').join(',')})',
      ids,
    );
  }
}
