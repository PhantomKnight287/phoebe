import 'dart:convert';

import '../../domain/enums.dart';
import '../../domain/parsing/raw_message.dart';
import '../../domain/time.dart';
import '../inbox/inbox_processor.dart';
import '../repositories/settings_repository.dart';
import '../../domain/email/alert_email.dart';
import 'mail_source.dart';

/// Mailbox passwords, kept in the Android Keystore, never in the database.
abstract interface class MailPassword {
  Future<String?> read(String address);
  Future<void> write(String address, String password);
  Future<void> clear(String address);
  Future<void> clearAll();

  /// Gives [address] the single password older versions kept. Safe to repeat.
  Future<void> adopt(String address);
}

/// Keeps nothing: the default until `main` provides the real one.
class NoMailPassword implements MailPassword {
  const NoMailPassword();
  @override
  Future<String?> read(String address) async => null;
  @override
  Future<void> write(String address, String password) async {}
  @override
  Future<void> clear(String address) async {}
  @override
  Future<void> clearAll() async {}
  @override
  Future<void> adopt(String address) async {}
}

/// One connected mailbox and how reading it is going.
class EmailStatus {
  const EmailStatus({
    required this.address,
    required this.host,
    this.lastOk,
    this.problem,
    this.needsUser = false,
    this.read = 0,
    this.covered,
    this.olderSince,
    this.olderBelow,
  });
  final String address;
  final String host;

  /// When the mailbox was last read without trouble.
  final int? lastOk;
  final String? problem;

  /// The password was refused: nothing more happens until it is changed.
  final bool needsUser;

  /// Alerts read so far.
  final int read;

  /// Everything from this time on has been read; 0 is the whole mailbox.
  final int? covered;

  /// Older emails the user asked for and that are not all read yet: from
  /// this time on, and only ids below [olderBelow] are left.
  final int? olderSince;
  final int? olderBelow;

  EmailStatus went({int? lastOk, String? problem, bool needsUser = false}) =>
      _with(lastOk: lastOk ?? this.lastOk, problem: problem, needsUser: needsUser);
  EmailStatus plus(int more) => _with(read: read + more);
  EmailStatus covering(int since) => _with(covered: since);
  EmailStatus older(int? since, {int? below}) => _with(olderSince: since, olderBelow: below, setOlder: true);

  EmailStatus _with({
    int? lastOk,
    Object? problem = _same,
    bool? needsUser,
    int? read,
    int? covered,
    int? olderSince,
    int? olderBelow,
    bool setOlder = false,
  }) =>
      EmailStatus(
        address: address,
        host: host,
        lastOk: lastOk ?? this.lastOk,
        problem: identical(problem, _same) ? this.problem : problem as String?,
        needsUser: needsUser ?? this.needsUser,
        read: read ?? this.read,
        covered: covered ?? this.covered,
        olderSince: setOlder ? olderSince : this.olderSince,
        olderBelow: setOlder ? olderBelow : this.olderBelow,
      );
  static const Object _same = Object();

  String toJson() => jsonEncode(<String, Object?>{
        'address': address, 'host': host, 'lastOk': lastOk, 'problem': problem, 'needsUser': needsUser, 'read': read,
        'covered': covered, 'olderSince': olderSince, 'olderBelow': olderBelow,
      });
  static EmailStatus fromJson(String s) {
    final Map<String, dynamic> m = jsonDecode(s) as Map<String, dynamic>;
    return EmailStatus(
      address: (m['address'] as String).toLowerCase(),
      host: m['host'] as String,
      lastOk: m['lastOk'] as int?,
      problem: m['problem'] as String?,
      needsUser: m['needsUser'] as bool? ?? false,
      read: m['read'] as int? ?? 0,
      covered: m['covered'] as int?,
      olderSince: m['olderSince'] as int?,
      olderBelow: m['olderBelow'] as int?,
    );
  }
}

/// The IMAP server of an address, for the common providers.
String mailHostFor(String address) => switch (address.trim().toLowerCase().split('@').last) {
      'gmail.com' || 'googlemail.com' => 'imap.gmail.com',
      'outlook.com' || 'hotmail.com' || 'live.com' => 'outlook.office365.com',
      'yahoo.com' || 'yahoo.in' || 'yahoo.co.in' => 'imap.mail.yahoo.com',
      'icloud.com' || 'me.com' => 'imap.mail.me.com',
      final String d => 'imap.$d',
    };

/// Reads new bank alerts from the user's mailboxes (plan §5.4) and hands them
/// to the same pipeline as SMS, which merges the two. Each mailbox has its
/// own row and place, so none can disturb another.
class EmailSync {
  EmailSync({
    required this._settings,
    required this._password,
    required this._processor,
    required this._source,
    int Function()? now,
  }) : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SettingsRepository _settings;
  final MailPassword _password;
  final InboxProcessor _processor;
  final MailSource Function() _source;
  final int Function() _now;

  static const String _boxPrefix = 'email_box:';

  /// `generation:last id`, per mailbox.
  static const String _cursorPrefix = 'email_cursor:';

  /// Whose emails were asked for so far, per mailbox. An app update can add a
  /// sender, whose older emails were then passed over.
  static const String _sendersPrefix = 'email_senders:';
  static const List<String> _firstSenders = <String>['alerts@hdfcbank.bank.in', 'alerts@axis.bank.in'];

  /// From when there was only one mailbox.
  static const String _oldStatusKey = 'email_status';
  static const String _oldCursorKey = 'email_cursor';
  static const int firstReadMs = 90 * dayMs;
  static const int batch = 25;

  /// The connected mailboxes.
  Future<List<EmailStatus>> boxes() async {
    await _adoptOld();
    return <EmailStatus>[
      for (final String s in (await _settings.withPrefix(_boxPrefix)).values) EmailStatus.fromJson(s),
    ]..sort((EmailStatus a, EmailStatus b) => a.address.compareTo(b.address));
  }

  Future<void> _adoptOld() async {
    final String? s = await _settings.get(_oldStatusKey);
    if (s == null) return;
    if (s.isNotEmpty) {
      final EmailStatus old = EmailStatus.fromJson(s);
      await _password.adopt(old.address);
      if (await _settings.get('$_boxPrefix${old.address}') == null) {
        await _settings.set('$_cursorPrefix${old.address}', await _settings.get(_oldCursorKey) ?? '');
        // Its first read, some time before now, went back this far or further.
        await _settings.set(
          '$_boxPrefix${old.address}',
          (old.lastOk == null ? old : old.covering(old.lastOk! - firstReadMs)).toJson(),
        );
      }
    }
    await _settings.remove(_oldStatusKey);
    await _settings.remove(_oldCursorKey);
  }

  /// False when the mailbox was disconnected meanwhile.
  Future<bool> _edit(String address, EmailStatus Function(EmailStatus) change) =>
      _settings.edit('$_boxPrefix$address', (String s) => change(EmailStatus.fromJson(s)).toJson());

  /// Tries the login, and only then keeps it. Again for a known address, it
  /// replaces the password and carries on. Throws [MailProblem].
  Future<void> connect({required String address, required String password, String? host}) async {
    final String a = address.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(a)) throw const MailProblem('Check the email address');
    // Google shows app passwords in groups of four.
    final String p = password.replaceAll(RegExp(r'\s'), '');
    if (p.isEmpty) throw const MailProblem('Enter the app password');
    final String h = host == null || host.trim().isEmpty ? mailHostFor(a) : host.trim().toLowerCase();
    final MailSource s = _source();
    try {
      await s.open(MailLogin(address: a, password: p, host: h));
    } finally {
      await s.close();
    }
    final EmailStatus? known = (await boxes()).where((EmailStatus b) => b.address == a && b.host == h).firstOrNull;
    await _password.write(a, p);
    if (known != null && await _edit(a, (EmailStatus b) => b.went())) return;
    await _settings.set('$_cursorPrefix$a', '');
    await _settings.remove('$_sendersPrefix$a');
    await _settings.set('$_boxPrefix$a', EmailStatus(address: a, host: h).toJson());
  }

  /// Forgets the mailbox. What was already read stays.
  Future<void> disconnect(String address) async {
    await _settings.remove('$_boxPrefix$address');
    await _settings.remove('$_cursorPrefix$address');
    await _settings.remove('$_sendersPrefix$address');
    await _password.clear(address);
  }

  /// Notes that emails back to [since] (0 for all) are wanted. The next
  /// [run], here or in the background, reads them.
  Future<void> askOlder(String address, int since) => _edit(address, (EmailStatus b) => b.older(since));

  /// Reads what is new in every mailbox, and older emails that were asked
  /// for. Returns how many alerts were read. Never throws: trouble goes into
  /// the mailbox's status.
  Future<int> run({void Function(int done, int of)? onProgress}) async {
    int read = 0;
    for (final EmailStatus b in await boxes()) {
      if (b.needsUser) continue;
      final (int n, bool goOn) = await _runOne(b, onProgress);
      read += n;
      if (!goOn) break;
    }
    return read;
  }

  Future<(int, bool)> _runOne(EmailStatus b, void Function(int done, int of)? onProgress) async {
    final String a = b.address;
    final String? password = await _password.read(a);
    if (password == null) {
      await _edit(a, (EmailStatus s) => s.went(problem: 'Enter the app password again', needsUser: true));
      return (0, true);
    }
    final MailSource s = _source();
    int read = 0;

    /// Reads [uids] in order, noting its place with [mark] after each batch:
    /// stored first, moved on after, so a run killed in between repeats a
    /// batch, which the content hash makes harmless.
    Future<bool> readAll(List<int> uids, Future<bool> Function(int last) mark) async {
      for (int i = 0; i < uids.length; i += batch) {
        onProgress?.call(i, uids.length);
        final List<int> part = uids.skip(i).take(batch).toList();
        final List<AlertMail> mails = await s.read(part);
        await _processor.importMessages(<RawMessage>[
          for (final AlertMail m in mails)
            RawMessage(source: RawSource.email, origin: m.from, receivedAt: m.sentAt, title: m.subject, body: m.text),
        ]);
        read += mails.length;
        if (!await mark(part.last) || !await _edit(a, (EmailStatus x) => x.plus(mails.length))) return false;
      }
      return true;
    }

    try {
      final int generation = await s.open(MailLogin(address: a, password: password, host: b.host));
      final String cursorKey = '$_cursorPrefix$a';
      final List<String> cursor = (await _settings.get(cursorKey) ?? '').split(':');
      final bool known = cursor.length == 2;
      final bool same = known && cursor[0] == '$generation';
      final int since = b.covered ?? _now() - firstReadMs;
      if (same) {
        final List<String> asked = (await _settings.get('$_sendersPrefix$a'))?.split(',') ?? _firstSenders;
        final List<String> added = alertSenders.where((String x) => !asked.contains(x)).toList();
        if (added.isNotEmpty) {
          final List<int> missed =
              await s.find(MailQuery(belowUid: int.parse(cursor[1]) + 1, since: since, senders: added));
          if (!await readAll(missed, (_) async => true)) return (read, true);
        }
      }
      final List<int> fresh =
          await s.find(same ? MailQuery(afterUid: int.parse(cursor[1])) : MailQuery(since: since));
      if (!await readAll(fresh, (int last) => _settings.edit(cursorKey, (_) => '$generation:$last'))) return (read, true);
      if (!await _edit(a, (EmailStatus x) => x.covering(since))) return (read, true);
      await _settings.set('$_sendersPrefix$a', alertSenders.join(','));

      final int? wanted = b.olderSince;
      if (wanted != null) {
        if (wanted < since) {
          // Two days of overlap: the server counts days in its own time zone.
          final List<int> older = await s.find(MailQuery(
            since: wanted,
            before: since + 2 * dayMs,
            belowUid: known && !same ? null : b.olderBelow,
          ));
          if (!await readAll(
            older.reversed.toList(),
            (int last) => _edit(a, (EmailStatus x) => x.olderSince == wanted ? x.older(wanted, below: last) : x),
          )) {
            return (read, true);
          }
          await _edit(a, (EmailStatus x) => x.covering(wanted));
        }
        await _edit(a, (EmailStatus x) => x.olderSince == wanted ? x.older(null) : x);
      }
      await _edit(a, (EmailStatus x) => x.went(lastOk: _now()));
    } on MailProblem catch (e) {
      await _edit(a, (EmailStatus x) => x.went(problem: e.message, needsUser: e.wrongPassword));
    } on StateError {
      // Another run has the pipeline; the place has not moved, so the next
      // one picks this up.
      return (read, false);
    } catch (e) {
      await _edit(a, (EmailStatus x) => x.went(problem: 'Could not read the mail: $e'));
    } finally {
      await s.close();
    }
    return (read, true);
  }
}
