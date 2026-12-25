import 'dart:async';
import 'dart:io';

import 'package:enough_mail/enough_mail.dart';

import '../../domain/email/alert_email.dart';

/// One alert, ready to parse. Only signed ones get this far.
class AlertMail {
  const AlertMail({required this.uid, required this.from, required this.subject, required this.sentAt, required this.text});
  final int uid;
  final String from;
  final String subject;
  final int sentAt;
  final String text;
}

/// Why the mailbox could not be read, in words for the user.
class MailProblem implements Exception {
  const MailProblem(this.message, {this.wrongPassword = false});
  final String message;

  /// Trying again will not help until the user changes something.
  final bool wrongPassword;
  @override
  String toString() => message;
}

class MailLogin {
  const MailLogin({required this.address, required this.password, required this.host, this.port = 993, this.secure = true});
  final String address;
  final String password;
  final String host;
  final int port;

  /// Off only against the test server.
  final bool secure;
}

/// A mailbox opened to look, never to touch.
abstract interface class MailSource {
  /// Which generation of ids the mailbox is on; a new one restarts the sync.
  Future<int> open(MailLogin login);

  /// Ids of alerts above [afterUid], oldest first; from [since] on when
  /// there is no earlier id.
  Future<List<int>> find({required int afterUid, required int since});

  /// The signed alerts among [uids].
  Future<List<AlertMail>> read(List<int> uids);
  Future<void> close();
}

/// IMAP through `enough_mail`. Uses EXAMINE and BODY.PEEK, so the server
/// itself guarantees nothing is marked read, moved or deleted.
class ImapMailSource implements MailSource {
  final ImapClient _client = ImapClient(isLogEnabled: false);

  static const Duration _patience = Duration(seconds: 40);

  Future<T> _guard<T>(Future<T> Function() ask) async {
    try {
      return await ask().timeout(_patience);
    } on MailProblem {
      rethrow;
    } on TimeoutException {
      throw const MailProblem('The mail server did not answer');
    } on SocketException {
      throw const MailProblem('No connection to the mail server');
    } on HandshakeException {
      throw const MailProblem('The mail server could not prove who it is');
    } catch (e) {
      throw MailProblem('The mail server answered: ${_short('$e')}');
    }
  }

  static String _short(String s) {
    final String one = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return one.length > 160 ? '${one.substring(0, 160)}…' : one;
  }

  @override
  Future<int> open(MailLogin login) async {
    await _guard(() => _client.connectToServer(login.host, login.port, isSecure: login.secure));
    try {
      await _client.login(login.address, login.password).timeout(_patience);
    } on ImapException {
      throw const MailProblem(
        'The address or app password was refused. For Gmail use an app password, not your normal one.',
        wrongPassword: true,
      );
    } on TimeoutException {
      throw const MailProblem('The mail server did not answer');
    }
    return _guard(() async {
      final List<Mailbox> boxes = await _client.listMailboxes(recursive: true);
      // "All Mail" also has what a filter archived; others have an inbox.
      final Mailbox box = boxes.where((Mailbox b) => b.hasFlag(MailboxFlag.all)).firstOrNull ??
          boxes.firstWhere((Mailbox b) => b.isInbox || b.path.toUpperCase() == 'INBOX');
      return (await _client.examineMailbox(box)).uidValidity ?? 0;
    });
  }

  static const List<String> _months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Future<List<int>> find({required int afterUid, required int since}) => _guard(() async {
        final DateTime d = DateTime.fromMillisecondsSinceEpoch(since, isUtc: true);
        final String range = afterUid > 0 ? 'UID ${afterUid + 1}:*' : 'SINCE ${d.day}-${_months[d.month - 1]}-${d.year}';
        final SearchImapResult r = await _client.uidSearchMessages(
          searchCriteria: '$range OR FROM "${alertSenders[0]}" FROM "${alertSenders[1]}"',
        );
        // "n:*" always includes the newest message, even an old one.
        return (r.matchingSequence?.toList() ?? <int>[]).where((int u) => u > afterUid).toList()..sort();
      });

  @override
  Future<List<AlertMail>> read(List<int> uids) => _guard(() async {
        final FetchImapResult r =
            await _client.uidFetchMessages(MessageSequence.fromIds(uids, isUid: true), '(UID BODY.PEEK[])');
        return <AlertMail>[
          for (final MimeMessage m in r.messages) ?_alert(m),
        ];
      });

  static AlertMail? _alert(MimeMessage m) {
    final String from = m.from?.firstOrNull?.email ?? '';
    // The first such header is the one the receiving server added; any below
    // it came with the message and could be made up.
    if (m.uid == null || !signedByBank(from, m.getHeaderValue('Authentication-Results'))) return null;
    final DateTime? at = m.decodeDate();
    if (at == null) return null;
    return AlertMail(
      uid: m.uid!,
      from: from.toLowerCase(),
      subject: (m.decodeSubject() ?? '').replaceAll(RegExp(r'\s+'), ' ').trim(),
      sentAt: at.millisecondsSinceEpoch,
      text: alertText(plain: m.decodeTextPlainPart(), html: m.decodeTextHtmlPart()),
    );
  }

  @override
  Future<void> close() async {
    try {
      if (_client.isLoggedIn) await _client.logout().timeout(const Duration(seconds: 5));
      await _client.disconnect();
    } catch (_) {
      // Leaving anyway.
    }
  }
}
