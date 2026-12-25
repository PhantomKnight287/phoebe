
import 'package:drift/drift.dart' show Value;

import '../db/database.dart';
import '../db/tables.dart';

/// Tiny key/value store on the `sync_state` table (encrypted with the rest).
class SettingsRepository {
  SettingsRepository(this._db);
  final PhoebeDatabase _db;

  static const String allowScreenshotsKey = 'allow_screenshots';

  /// Amounts hidden everywhere, to show the app to someone.
  static const String showcaseKey = 'showcase';

  Future<String?> get(String key) async {
    final SyncStateData? row = await (_db.select(_db.syncState)
          ..where((SyncState s) => s.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> set(String key, String value) => _db.into(_db.syncState).insertOnConflictUpdate(
        SyncStateCompanion.insert(key: key, value: value),
      );

  Future<void> remove(String key) => (_db.delete(_db.syncState)..where((SyncState s) => s.key.equals(key))).go();

  /// Every value whose key starts with [prefix], by key.
  Future<Map<String, String>> withPrefix(String prefix) async => <String, String>{
        for (final SyncStateData r in await _db.select(_db.syncState).get())
          if (r.key.startsWith(prefix)) r.key: r.value,
      };

  /// Changes a value in place. False, and nothing written, if [key] is gone:
  /// a slow writer must not bring back what the user removed.
  Future<bool> edit(String key, String Function(String value) change) => _db.transaction(() async {
        final String? now = await get(key);
        if (now == null) return false;
        await (_db.update(_db.syncState)..where((SyncState s) => s.key.equals(key)))
            .write(SyncStateCompanion(value: Value<String>(change(now))));
        return true;
      });

  Future<bool> getBool(String key, {bool fallback = false}) async {
    final String? v = await get(key);
    return v == null ? fallback : v == 'true';
  }

  Future<void> setBool(String key, bool value) => set(key, value.toString());
}
