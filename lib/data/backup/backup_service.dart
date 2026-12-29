import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/time.dart';
import '../db/database.dart';
import '../db/db_key.dart';
import '../repositories/settings_repository.dart';
import '../../platform/backup_bridge.dart';
import 'backup_file.dart';
import 'restore_swap.dart';

/// The backup password, kept in the Android Keystore so that weekly backups
/// need nobody. It is never in the database or in a backup.
abstract class BackupPassword {
  Future<String?> read();
  Future<void> write(String password);
  Future<void> clear();
}

class SecureBackupPassword implements BackupPassword {
  const SecureBackupPassword();
  static const String _key = 'phoebe_backup_password_v1';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String password) => _storage.write(key: _key, value: password);
  @override
  Future<void> clear() => _storage.delete(key: _key);
}

class BackupState {
  const BackupState({
    required this.hasPassword,
    required this.weekly,
    required this.canGoBack,
    this.place,
    this.placeLasts = false,
    this.lastAt,
    this.lastPayments,
    this.problem,
  });
  final bool hasPassword;
  final bool weekly;
  final String? place;
  final bool placeLasts;
  final int? lastAt;
  final int? lastPayments;
  final String? problem;

  /// The data from before the last restore is still here.
  final bool canGoBack;

  bool get isSetUp => hasPassword && place != null;
}

/// Makes backups and restores them. The place they go to belongs to Android,
/// so saving is Kotlin's part (`BackupCopy`).
class BackupService {
  BackupService({
    required this.filesDir,
    required this._db,
    this._bridge = const BackupBridge(),
    this._keys,
    this._password = const SecureBackupPassword(),
    int Function()? now,
  }) : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final String filesDir;
  final PhoebeDatabase _db;
  final BackupBridge _bridge;
  final KeyStore? _keys;
  final BackupPassword _password;
  final int Function() _now;

  static const String weeklyKey = 'backup_weekly';
  static const int weekMs = 7 * dayMs;
  static const int shortest = 8;

  static const String heldMessage =
      'Phoebe now has far fewer payments than your last backup, so the weekly backup left that one alone. '
      'If this is right, tap "Back up now".';

  File _file(String name) => File('$filesDir/$name');
  File get _ready => _file('backup.ready');
  File get _last => _file('backup_last.json');
  File get _problem => _file('backup_problem.txt');
  File get _picked => _file('restore.picked');
  String get _pictures => '$filesDir/vendor_images';
  RestoreSwap get _swap => RestoreSwap(filesDir, 'phoebe.db');
  SettingsRepository get _settings => SettingsRepository(_db);
  Future<String> _hexKey() => loadOrCreateDbKey(_keys ?? SecureKeyStore());

  ({int at, int payments})? _lastSaved() {
    try {
      final Map<String, dynamic> j = jsonDecode(_last.readAsStringSync()) as Map<String, dynamic>;
      return (at: j['at'] as int, payments: j['payments'] as int);
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  Future<BackupState> state() async {
    final ({int at, int payments})? last = _lastSaved();
    return BackupState(
      hasPassword: await _password.read() != null,
      weekly: await _settings.getBool(weeklyKey),
      canGoBack: _swap.canGoBack,
      place: await _bridge.place(),
      placeLasts: await _bridge.placeLasts(),
      lastAt: last?.at,
      lastPayments: last?.payments,
      problem: _problem.existsSync() ? _problem.readAsStringSync() : null,
    );
  }

  Future<void> setPassword(String password) => _password.write(password.trim());

  /// Asks where backups go. False if the user backed out.
  Future<bool> choosePlace() => _bridge.choosePlace();

  Future<void> setWeekly(bool on) => _settings.setBool(weeklyKey, on);

  Future<void> _turn = Future<void>.value();

  /// One at a time: coming back from the file picker also starts the weekly
  /// check.
  Future<T> _inTurn<T>(Future<T> Function() work) {
    final Future<T> mine = _turn.then((_) => work());
    _turn = mine.then<void>((_) {}, onError: (_) {});
    return mine;
  }

  /// Makes and checks a backup, ready to be saved. An [automatic] one never
  /// takes the place of a backup with twice its payments: after data is
  /// lost, that is the copy that matters.
  Future<bool> make({bool automatic = false}) async {
    final String? password = await _password.read();
    if (password == null) return false;
    // The background task may be at it as well, so never the same file.
    final File part = _file('backup.${DateTime.now().microsecondsSinceEpoch}.part');
    final BackupInfo info;
    try {
      info = await BackupFile.create(
        dbPath: '$filesDir/phoebe.db',
        hexKey: await _hexKey(),
        password: password,
        picturesDir: _pictures,
        out: part.path,
        now: _now(),
      );
    } catch (_) {
      if (part.existsSync()) part.deleteSync();
      rethrow;
    }
    final int before = _lastSaved()?.payments ?? 0;
    if (automatic && info.payments * 2 < before) {
      part.deleteSync();
      _problem.writeAsStringSync(heldMessage);
      return false;
    }
    _file('backup.ready.json').writeAsStringSync(jsonEncode(<String, int>{'at': info.at, 'payments': info.payments}));
    part.renameSync(_ready.path);
    return true;
  }

  Future<bool> _isDue() async {
    if (!await _settings.getBool(weeklyKey) || await _password.read() == null) return false;
    final int now = _now();
    if (_problem.existsSync() &&
        now - _problem.lastModifiedSync().millisecondsSinceEpoch < dayMs &&
        _problem.readAsStringSync() == heldMessage) {
      return false; // Looked today; the answer is the user's.
    }
    if (_ready.existsSync()) {
      // Made, still waiting to be saved. Renew it only when it gets old.
      return now - _ready.lastModifiedSync().millisecondsSinceEpoch > weekMs;
    }
    final int? last = _lastSaved()?.at;
    return last == null || now - last >= weekMs;
  }

  /// The background half of the weekly backup; Kotlin saves what it makes.
  Future<void> makeIfDue() async {
    if (await _isDue()) await make(automatic: true);
  }

  /// With the app open, both halves at once.
  Future<void> weekly() => _inTurn(() async {
    if (await _bridge.place() == null) return;
    await makeIfDue();
    if (_ready.existsSync()) await _bridge.save();
  });

  /// Throws [BackupProblem] if it could not be made or saved.
  Future<void> now() => _inTurn(() async {
    if (!await make()) throw const BackupProblem('Choose a password first.');
    if (!await _bridge.save()) throw const BackupProblem('The backup could not be saved there. Try another place.');
  });

  /// Lets the user pick a backup. False if they backed out.
  Future<bool> pick() => _bridge.pick(_picked.path);

  /// What the picked file holds. Throws [BackupProblem].
  Future<BackupInfo> look(String password) => BackupFile.read(_picked.path, password);

  /// Replaces everything with the picked backup and restarts the app.
  Future<void> restore(String password) async {
    final File next = _file('restore.part');
    await BackupFile.convert(
      path: _picked.path,
      password: password,
      hexKey: await _hexKey(),
      out: next.path,
      picturesDir: _pictures,
      schema: _db.schemaVersion,
    );
    // The same password goes on protecting this phone's backups.
    await _password.write(password.trim());
    // Never close the database here: with screens listening to it that can
    // wait for ever. The app is about to end, and the swap comes after.
    final File old = _file('before.part');
    await BackupFile.copy(dbPath: '$filesDir/phoebe.db', hexKey: await _hexKey(), out: old.path);
    _swap.prepare(next, old: old);
    dropPicked();
    await _bridge.restart();
  }

  void dropPicked() {
    if (_picked.existsSync()) _picked.deleteSync();
  }

  /// Back to the data from before the last restore, and restarts the app.
  Future<void> goBack() async {
    _swap.prepareGoingBack();
    await _bridge.restart();
  }

  /// For "Erase all data": everything here except the user's own file.
  Future<void> forget() async {
    await _password.clear();
    await _bridge.forget();
    for (final File f in <File>[_ready, _file('backup.ready.json'), _last, _problem, _picked, _swap.before]) {
      if (f.existsSync()) f.deleteSync();
    }
  }
}
