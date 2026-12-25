import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/email/email_sync.dart';
import 'package:phoebe/data/email/mail_source.dart';
import 'package:phoebe/data/inbox/inbox_processor.dart';
import 'package:phoebe/data/repositories/settings_repository.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/parsing/parsers/all.dart';
import 'package:phoebe/domain/parsing/raw_message.dart';
import 'package:phoebe/domain/parsing/registry.dart';
import 'package:phoebe/domain/time.dart';

class MemPassword implements MailPassword {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String p) async => value = p;
  @override
  Future<void> clear() async => value = null;
}

class FakeMail implements MailSource {
  int generation = 7;
  MailProblem? problem;
  final Map<int, AlertMail> box = <int, AlertMail>{};
  final List<(int, int)> asked = <(int, int)>[];
  MailLogin? login;
  int closed = 0;
  @override
  Future<int> open(MailLogin l) async {
    login = l;
    if (problem != null) throw problem!;
    return generation;
  }
  @override
  Future<List<int>> find({required int afterUid, required int since}) async {
    asked.add((afterUid, since));
    return box.keys.where((int u) => u > afterUid).toList()..sort();
  }
  @override
  Future<List<AlertMail>> read(List<int> uids) async => <AlertMail>[for (final int u in uids) ?box[u]];
  @override
  Future<void> close() async => closed++;
}

String fixture(String id) => File('test/fixtures/$id/01.txt').readAsStringSync();

void main() {
  late PhoebeDatabase db;
  late FakeMail mail;
  late MemPassword password;
  late InboxProcessor processor;
  late EmailSync sync;
  final int now = fromIst(2026, 12, 25, 12);

  setUp(() async {
    db = PhoebeDatabase(NativeDatabase.memory());
    mail = FakeMail();
    password = MemPassword();
    processor = InboxProcessor(db, ParserRegistry(allParsers), now: () => now);
    sync = EmailSync(settings: SettingsRepository(db), password: password, processor: processor, source: () => mail, now: () => now);
  });
  tearDown(() => db.close());

  AlertMail bus(int uid) => AlertMail(uid: uid, from: 'alerts@hdfcbank.bank.in', subject: 's', sentAt: fromIst(2026, 12, 22, 20, 21), text: fixture('email.hdfc.upi_account.v1'));
  Future<List<Txn>> txns() => db.select(db.transactions).get();

  test('connecting tries the login first and keeps nothing if it fails', () async {
    mail.problem = const MailProblem('refused', wrongPassword: true);
    await expectLater(sync.connect(address: 'me@gmail.com', password: 'x'), throwsA(isA<MailProblem>()));
    expect((password.value, (await sync.status()).connected), (null, false));
    mail.problem = null;
    await sync.connect(address: ' me@gmail.com ', password: 'abcd efgh ijkl mnop');
    expect((password.value, mail.login!.host, mail.login!.address), ('abcdefghijklmnop', 'imap.gmail.com', 'me@gmail.com'));
    expect((await sync.status()).connected, isTrue);
  });

  test('the password is never in the database', () async {
    await sync.connect(address: 'me@gmail.com', password: 'topsecretpass');
    expect('${await db.select(db.syncState).get()}', isNot(contains('topsecret')));
  });

  test('the first run reads 90 days, later ones only what is new', () async {
    await sync.connect(address: 'me@gmail.com', password: 'x');
    mail.box[5] = bus(5);
    expect(await sync.run(), 1);
    expect((await txns()).single.amountPaise, 2000);
    expect(mail.asked.single, (0, now - 90 * dayMs));
    expect(await sync.run(), 0);
    expect(mail.asked.last.$1, 5);
    expect((await sync.status()).read, 1);
    expect(mail.closed, 3);
  });

  test('a small payment the SMS already told us about is the same payment, with two sources', () async {
    await db.into(db.accounts).insert(AccountsCompanion.insert(name: 'HDFC', type: AccountType.bank, last4: const Value<String?>('1270')));
    await processor.importMessages(<RawMessage>[
      RawMessage(source: RawSource.sms, origin: 'VM-HDFCBK-S', receivedAt: fromIst(2026, 12, 22, 20, 20),
          body: 'Sent Rs.20.00\nFrom HDFC Bank A/C *1270\nTo PUNE MAHANAGAR PARIVAHAN \nOn 22/12/26\nRef 730881913500\nNot You?\nCall 1'),
    ]);
    expect(await txns(), hasLength(1));
    await sync.connect(address: 'me@gmail.com', password: 'x');
    mail.box[5] = bus(5);
    await sync.run();
    expect(await txns(), hasLength(1));
    expect(await db.select(db.transactionSources).get(), hasLength(2));
  });

  test('a mailbox rebuilt by the server is read again without doubling', () async {
    await sync.connect(address: 'me@gmail.com', password: 'x');
    mail.box[5] = bus(5);
    await sync.run();
    mail
      ..generation = 8
      ..box.clear()
      ..box[1] = bus(1);
    await sync.run();
    expect(mail.asked.last.$1, 0);
    expect(await txns(), hasLength(1));
  });

  test('offline is noted and tried again; a refused password stops until changed', () async {
    await sync.connect(address: 'me@gmail.com', password: 'x');
    mail.problem = const MailProblem('No connection to the mail server');
    await sync.run();
    expect((await sync.status()).problem, contains('No connection'));
    mail.problem = null;
    await sync.run();
    expect((await sync.status()).problem, isNull);
    mail.problem = const MailProblem('refused', wrongPassword: true);
    await sync.run();
    final int before = mail.closed;
    await sync.run();
    expect(mail.closed, before, reason: 'Google locks accounts that keep trying a bad password');
    mail.problem = null;
    await sync.connect(address: 'me@gmail.com', password: 'y');
    expect((await sync.status()).needsUser, isFalse);
  });

  test('disconnecting forgets the password and keeps the payments', () async {
    await sync.connect(address: 'me@gmail.com', password: 'x');
    mail.box[5] = bus(5);
    await sync.run();
    await sync.disconnect();
    expect((password.value, (await sync.status()).connected, (await txns()).length), (null, false, 1));
    expect(await sync.run(), 0);
  });

  test('the real client against a real socket: looks, never touches, and drops unsigned mail', () async {
    final List<String> said = <String>[];
    final ServerSocket server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    String mime(String auth, String from) => 'Authentication-Results: mx.google.com; $auth\r\nFrom: Bank <$from>\r\nTo: me@x.y\r\n'
        'Subject: Alert\r\nDate: Tue, 22 Dec 2026 20:21:06 +0530\r\nMIME-Version: 1.0\r\nContent-Type: text/html; charset=utf-8\r\n\r\n'
        '<p>Dear Customer,</p><p>Rs.20.00 is debited</p>\r\n';
    final Map<int, String> box = <int, String>{
      11: mime('dkim=pass header.i=@hdfcbank.bank.in', 'alerts@hdfcbank.bank.in'),
      12: mime('dkim=fail header.i=@hdfcbank.bank.in', 'alerts@hdfcbank.bank.in'),
    };
    server.listen((Socket s) {
      s.write('* OK ready\r\n');
      s.cast<List<int>>().transform(utf8.decoder).transform(const LineSplitter()).listen((String line) {
        said.add(line);
        final String tag = line.split(' ').first, cmd = line.substring(tag.length + 1);
        if (cmd.startsWith('LOGIN') && !cmd.contains('good')) return s.write('$tag NO [AUTHENTICATIONFAILED] Invalid credentials\r\n');
        if (cmd.startsWith('LIST')) s.write('* LIST (\\HasNoChildren) "/" "INBOX"\r\n* LIST (\\All \\HasNoChildren) "/" "[Gmail]/All Mail"\r\n');
        if (cmd.startsWith('EXAMINE')) s.write('* 12 EXISTS\r\n* OK [UIDVALIDITY 99] ok\r\n');
        if (cmd.startsWith('UID SEARCH')) s.write('* SEARCH 11 12\r\n');
        if (cmd.startsWith('UID FETCH')) {
          int n = 1;
          box.forEach((int uid, String m) => s.write('* ${n++} FETCH (UID $uid BODY[] {${utf8.encode(m).length}}\r\n$m)\r\n'));
        }
        s.write('$tag OK done\r\n');
      });
    });
    addTearDown(server.close);
    MailLogin login(String p) => MailLogin(address: 'me@x.y', password: p, host: '127.0.0.1', port: server.port, secure: false);

    final ImapMailSource bad = ImapMailSource();
    await expectLater(bad.open(login('wrong')), throwsA(isA<MailProblem>().having((MailProblem p) => p.wrongPassword, 'wrongPassword', isTrue)));
    await bad.close();

    final ImapMailSource m = ImapMailSource();
    expect(await m.open(login('good')), 99);
    expect(await m.find(afterUid: 11, since: now), <int>[12]);
    final List<AlertMail> got = await m.read(<int>[11, 12]);
    await m.close();
    expect(got.map((AlertMail a) => (a.uid, a.from, a.text, a.sentAt)), <(int, String, String, int)>[
      (11, 'alerts@hdfcbank.bank.in', 'Dear Customer,\nRs.20.00 is debited', fromIst(2026, 12, 22, 20, 21) + 6000),
    ]);
    final String all = said.join('\n');
    expect(all, contains('EXAMINE "[Gmail]/All Mail"'));
    expect(all, contains('BODY.PEEK[]'));
    for (final String touch in <String>['SELECT', 'STORE', 'EXPUNGE', 'MOVE', 'COPY', 'APPEND']) {
      expect(all, isNot(contains(' $touch ')), reason: touch);
    }
  });
}
