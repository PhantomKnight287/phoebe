import 'dart:convert';

import 'package:drift/drift.dart';

import '../db/database.dart';
import '../db/tables.dart';

/// Images the user chose for banks and wallets that have no built-in logo,
/// as `VendorImage` stores them, by the institution's name in lower case. By
/// name, so every account and card of one bank looks the same.
class BankLogosRepository {
  BankLogosRepository(this._db);
  final PhoebeDatabase _db;

  static const String _key = 'bank_logos';
  static String keyOf(String institution) => institution.trim().toLowerCase();

  static Map<String, String> _read(SyncStateData? s) =>
      s == null ? const <String, String>{} : (jsonDecode(s.value) as Map<String, dynamic>).cast<String, String>();

  SimpleSelectStatement<$SyncStateTable, SyncStateData> get _row =>
      _db.select(_db.syncState)..where((SyncState s) => s.key.equals(_key));

  Stream<Map<String, String>> watch() => _row.watchSingleOrNull().map(_read);

  /// Empty [logo] removes it. Returns the one it replaces.
  Future<String?> set(String institution, String logo) => _db.transaction(() async {
        final Map<String, String> all = <String, String>{..._read(await _row.getSingleOrNull())};
        final String? before = all.remove(keyOf(institution));
        if (logo.isNotEmpty) all[keyOf(institution)] = logo;
        await _db.into(_db.syncState).insertOnConflictUpdate(SyncStateCompanion.insert(key: _key, value: jsonEncode(all)));
        return before;
      });
}
