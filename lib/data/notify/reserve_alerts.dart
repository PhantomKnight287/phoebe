import 'package:drift/drift.dart' show Table, TableInfo;

import '../account_label.dart';
import '../db/database.dart';
import '../repositories/accounts_repository.dart';
import '../repositories/settings_repository.dart';
import 'category_notifier.dart';

/// Says when an account has less than its reserve (plan §7A.2): once each
/// time that happens, in Review and in a notification. An account that is
/// back at its reserve can be told about again.
class ReserveAlerts {
  ReserveAlerts(this._db) : _accounts = AccountsRepository(_db), _settings = SettingsRepository(_db);

  final PhoebeDatabase _db;
  final AccountsRepository _accounts;
  final SettingsRepository _settings;

  /// `sync_state` keys: accounts already in a notification, and those the
  /// user has answered in Review, for as long as they stay below.
  static const String announcedKey = 'reserve_announced';
  static const String dismissedKey = 'reserve_dismissed';

  /// Notification ids; those of [CategoryNotifier] are positive.
  static int noteId(int accountId) => -accountId;

  Future<Set<int>> _ids(String key) async =>
      (await _settings.get(key) ?? '').split(',').map(int.tryParse).nonNulls.toSet();

  /// Accounts below their reserve that the user has not answered yet.
  Stream<List<AccountSummary>> watchQuestions() => _accounts.watchBelowReserve().asyncMap((List<AccountSummary> low) async {
        final Set<int> dismissed = await _ids(dismissedKey);
        return low.where((AccountSummary s) => !dismissed.contains(s.account.id)).toList();
      });

  Future<void> dismiss(int accountId) async {
    await _settings.set(dismissedKey, <int>{...await _ids(dismissedKey), accountId}.join(','));
    // The questions watch accounts, not this list.
    _db.markTablesUpdated(<TableInfo<Table, dynamic>>{_db.accounts});
  }

  /// Brings the notifications up to date. Can run at any time, any number of
  /// times, from any isolate.
  Future<void> sync(NotePoster poster) async {
    final Map<int, Account> low = <int, Account>{
      for (final AccountSummary s in await _accounts.watchBelowReserve().first) s.account.id: s.account,
    };
    final Set<int> dismissed = await _keep(dismissedKey, low.keys);
    final Set<int> announced = await _keep(announcedKey, low.keys);
    if (!await poster.enabled()) return;
    for (final int id in await poster.active()) {
      if (id < 0 && (!low.containsKey(-id) || dismissed.contains(-id))) await poster.cancel(id);
    }
    final List<Account> news = <Account>[
      for (final Account a in low.values)
        if (!announced.contains(a.id) && !dismissed.contains(a.id)) a,
    ];
    if (news.isEmpty) return;
    await _settings.set(announcedKey, <int>{...announced, for (final Account a in news) a.id}.join(','));
    for (final Account a in news) {
      // Never an amount: a balance is private (plan §8.11).
      await poster.show(
        CategoryNote(
          id: noteId(a.id),
          channel: NoteChannel.reserve,
          title: '${accountLabel(a)} is below its reserve',
          body: 'It has less than you want to keep in it.',
        ),
        silent: a != news.first,
      );
    }
  }

  /// Forgets the accounts in [key] that are no longer [low].
  Future<Set<int>> _keep(String key, Iterable<int> low) async {
    final Set<int> had = await _ids(key), still = had.intersection(low.toSet());
    if (still.length != had.length) await _settings.set(key, still.join(','));
    return still;
  }
}
