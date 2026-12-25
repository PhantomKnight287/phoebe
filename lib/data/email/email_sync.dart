import 'dart:convert';

import '../../domain/enums.dart';
import '../../domain/parsing/raw_message.dart';
import '../../domain/time.dart';
import '../inbox/inbox_processor.dart';
import '../repositories/settings_repository.dart';
import 'mail_source.dart';

/// The mailbox password, kept in the Android Keystore, never in the database.
abstract interface class MailPassword {
  Future<String?> read();
  Future<void> write(String password);
  Future<void> clear();
}

/// Keeps nothing: the default until `main` provides the real one.
class NoMailPassword implements MailPassword {
  const NoMailPassword();
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String password) async {}
  @override
  Future<void> clear() async {}
}

class EmailStatus {
  const EmailStatus({this.address, this.host, this.lastOk, this.problem, this.needsUser = false, this.read = 0});
  final String? address;
  final String? host;

  /// When the mailbox was last read without trouble.
  final int? lastOk;
  final String? problem;

  /// The password was refused: nothing more happens until it is changed.
  final bool needsUser;

  /// Alerts read so far.
  final int read;
  bool get connected => address != null;

  EmailStatus copy({int? lastOk, String? problem, bool needsUser = false, int? read}) => EmailStatus(
        address: address,
        host: host,
        lastOk: lastOk ?? this.lastOk,
        problem: problem,
        needsUser: needsUser,
        read: read ?? this.read,
      );

  String toJson() => jsonEncode(<String, Object?>{
        'address': address, 'host': host, 'lastOk': lastOk, 'problem': problem, 'needsUser': needsUser, 'read': read,
      });
  static EmailStatus fromJson(String? s) {
    if (s == null || s.isEmpty) return const EmailStatus();
    final Map<String, dynamic> m = jsonDecode(s) as Map<String, dynamic>;
    return EmailStatus(
      address: m['address'] as String?,
      host: m['host'] as String?,
      lastOk: m['lastOk'] as int?,
      problem: m['problem'] as String?,
      needsUser: m['needsUser'] as bool? ?? false,
      read: m['read'] as int? ?? 0,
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

/// Reads new bank alerts from the user's mailbox (plan §5.4) and hands them
/// to the same pipeline as SMS, which merges the two.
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

  static const String statusKey = 'email_status';

  /// `generation:last id`.
  static const String cursorKey = 'email_cursor';
  static const int backfillMs = 90 * dayMs;
  static const int batch = 25;

  Future<EmailStatus> status() async => EmailStatus.fromJson(await _settings.get(statusKey));
  Future<void> _save(EmailStatus s) => _settings.set(statusKey, s.toJson());

  /// Tries the login, and only then keeps it. Throws [MailProblem].
  Future<void> connect({required String address, required String password, String? host}) async {
    final String a = address.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(a)) throw const MailProblem('Check the email address');
    // Google shows app passwords in groups of four.
    final String p = password.replaceAll(RegExp(r'\s'), '');
    if (p.isEmpty) throw const MailProblem('Enter the app password');
    final String h = host == null || host.trim().isEmpty ? mailHostFor(a) : host.trim();
    final MailSource s = _source();
    try {
      await s.open(MailLogin(address: a, password: p, host: h));
    } finally {
      await s.close();
    }
    await _password.write(p);
    await _settings.set(cursorKey, '');
    await _save(EmailStatus(address: a, host: h));
  }

  /// Forgets the mailbox. What was already read stays.
  Future<void> disconnect() async {
    await _password.clear();
    await _settings.set(cursorKey, '');
    await _settings.set(statusKey, '');
  }

  /// Reads what is new; the first time, the last 90 days. Returns how many
  /// alerts were read. Never throws: trouble goes into [status].
  Future<int> run() async {
    final EmailStatus before = await status();
    final String? password = await _password.read();
    if (!before.connected || password == null || before.needsUser) return 0;
    final MailSource s = _source();
    int read = 0;
    try {
      final int generation =
          await s.open(MailLogin(address: before.address!, password: password, host: before.host!));
      final List<String> cursor = (await _settings.get(cursorKey) ?? '').split(':');
      final int after = cursor.length == 2 && cursor[0] == '$generation' ? int.parse(cursor[1]) : 0;
      final List<int> uids = await s.find(afterUid: after, since: _now() - backfillMs);
      for (int i = 0; i < uids.length; i += batch) {
        final List<int> part = uids.skip(i).take(batch).toList();
        final List<AlertMail> mails = await s.read(part);
        await _processor.importMessages(<RawMessage>[
          for (final AlertMail m in mails)
            RawMessage(source: RawSource.email, origin: m.from, receivedAt: m.sentAt, title: m.subject, body: m.text),
        ]);
        read += mails.length;
        // Stored first, moved on after: a run killed here repeats a batch,
        // which the content hash makes harmless.
        await _settings.set(cursorKey, '$generation:${part.last}');
      }
      await _save(before.copy(lastOk: _now(), read: before.read + read));
    } on MailProblem catch (e) {
      await _save(before.copy(problem: e.message, needsUser: e.wrongPassword, read: before.read + read));
    } on StateError {
      // Another run has the pipeline; the cursor has not moved, so the next
      // one picks this up.
    } catch (e) {
      await _save(before.copy(problem: 'Could not read the mail: $e', read: before.read + read));
    } finally {
      await s.close();
    }
    return read;
  }
}
