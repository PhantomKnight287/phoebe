
import '../db/database.dart';
import '../db/tables.dart';

/// Tiny key/value store on the `sync_state` table (encrypted with the rest).
class SettingsRepository {
  SettingsRepository(this._db);
  final PhoebeDatabase _db;

  static const String allowScreenshotsKey = 'allow_screenshots';

  Future<String?> get(String key) async {
    final SyncStateData? row = await (_db.select(_db.syncState)
          ..where((SyncState s) => s.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> set(String key, String value) => _db.into(_db.syncState).insertOnConflictUpdate(
        SyncStateCompanion.insert(key: key, value: value),
      );

  Future<bool> getBool(String key, {bool fallback = false}) async {
    final String? v = await get(key);
    return v == null ? fallback : v == 'true';
  }

  Future<void> setBool(String key, bool value) => set(key, value.toString());
}
