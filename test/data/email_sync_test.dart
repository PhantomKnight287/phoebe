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
  /// The one password older versions kept, not yet tied to an address.
  String? old;
  final Map<String, String> all = <String, String>{};
  String? get value => all.values.firstOrNull;
  @override
  Future<String?> read(String address) async => all[address];
  @override
  Future<void> write(String address, String p) async => all[address] = p;
  @override
  Future<void> clear(String address) async => all.remove(address);
  @override
  Future<void> clearAll() async => all.clear();
  @override
  Future<void> adopt(String address) async {
    if (old != null) all[address] = old!;
    old = null;
  }
}

class FakeMail implements MailSource {
  int generation = 7;
  MailProblem? problem;
  final Map<int, AlertMail> box = <int, AlertMail>{};
  final List<MailQuery> asked = <MailQuery>[];
  MailLogin? login;
  int closed = 0;
  @override
  Future<int> open(MailLogin l) async {
    login = l;
    if (problem != null) throw problem!;
    return generation;
  }
  @override
  Future<List<int>> find(MailQuery q) async {
    asked.add(q);
    return <int>[
      for (final MapEntry<int, AlertMail> e in box.entries)
        if (q.senders.contains(e.value.from) &&
            e.key > q.afterUid &&
            (q.belowUid == null || e.key < q.belowUid!) &&
            (q.since == null || e.value.sentAt >= q.since!) &&
            (q.before == null || e.value.sentAt < q.before!))
          e.key,
    ]..sort();
  }
  @override
  Future<List<AlertMail>> read(List<int> uids) async {
    if (breakAt != null && uids.contains(breakAt)) throw const MailProblem('No connection to the mail server');
    fetched.addAll(uids);
    return <AlertMail>[for (final int u in uids) ?box[u]];
  }
  int? breakAt;
  final List<int> fetched = <int>[];
  @override
  Future<void> close() async => closed++;
}

/// Sends each address to its own fake mailbox.
class _Router implements MailSource {
  _Router(this.byAddress, this.logins);
  final Map<String, FakeMail> byAddress;
  final List<MailLogin> logins;
  late FakeMail _to;
  @override
  Future<int> open(MailLogin l) {
    logins.add(l);
    return (_to = byAddress[l.address]!).open(l);
  }
  @override
  Future<List<int>> find(MailQuery q) => _to.find(q);
  @override
  Future<List<AlertMail>> read(List<int> uids) => _to.read(uids);
  @override
  Future<void> close() => _to.close();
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
  AlertMail old(int uid, int at) => AlertMail(uid: uid, from: 'alerts@hdfcbank.bank.in', subject: 's', sentAt: at,
      text: fixture('email.hdfc.upi_account.v1').replaceAll('730881913500', '${800000000000 + uid}'));
  Future<EmailStatus> only() async => (await sync.boxes()).single;
  Future<List<Txn>> txns() => db.select(db.transactions).get();

  test('connecting tries the login first and keeps nothing if it fails', () async {
    mail.problem = const MailProblem('refused', wrongPassword: true);
    await expectLater(sync.connect(address: 'me@gmail.com', password: 'x'), throwsA(isA<MailProblem>()));
    expect((password.value, (await sync.boxes()).length), (null, 0));
    mail.problem = null;
    await sync.connect(address: ' me@gmail.com ', password: 'abcd efgh ijkl mnop');
    expect((password.value, mail.login!.host, mail.login!.address), ('abcdefghijklmnop', 'imap.gmail.com', 'me@gmail.com'));
    expect(await sync.boxes(), hasLength(1));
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
    expect((mail.asked.single.afterUid, mail.asked.single.since), (0, now - 90 * dayMs));
    expect(await sync.run(), 0);
    expect(mail.asked.last.afterUid, 5);
    expect((await only()).read, 1);
    expect(mail.closed, 3);
  });

  test('a sender added by an app update has its earlier emails read too, once', () async {
    AlertMail pixel(int uid, int at) => AlertMail(
        uid: uid, from: 'alerts@hdfcbank.net', subject: 's', sentAt: at, text: fixture('email.hdfc.pixel_card_used.v1'));
    await sync.connect(address: 'me@gmail.com', password: 'x');
    mail.box[5] = bus(5);
    await sync.run();
    // As the version before left it: past uid 5, never having asked for Pixel.
    await SettingsRepository(db).remove('email_senders:me@gmail.com');
    mail.box[3] = pixel(3, fromIst(2026, 10, 11, 10, 44));
    mail.fetched.clear();
    expect(await sync.run(), 1);
    expect(mail.fetched, <int>[3], reason: 'nothing already read is read again');
    expect(await sync.run(), 0);
    expect((await txns()).map((Txn t) => t.amountPaise).toSet(), <int>{2000, 128550});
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
    expect(mail.asked.last.afterUid, 0);
    expect(await txns(), hasLength(1));
  });

  test('offline is noted and tried again; a refused password stops until changed', () async {
    await sync.connect(address: 'me@gmail.com', password: 'x');
    mail.problem = const MailProblem('No connection to the mail server');
    await sync.run();
    expect((await only()).problem, contains('No connection'));
    mail.problem = null;
    await sync.run();
    expect((await only()).problem, isNull);
    mail.problem = const MailProblem('refused', wrongPassword: true);
    await sync.run();
    final int before = mail.closed;
    await sync.run();
    expect(mail.closed, before, reason: 'Google locks accounts that keep trying a bad password');
    mail.problem = null;
    await sync.connect(address: 'me@gmail.com', password: 'y');
    expect((await only()).needsUser, isFalse);
  });

  test('disconnecting forgets the password and keeps the payments', () async {
    await sync.connect(address: 'me@gmail.com', password: 'x');
    mail.box[5] = bus(5);
    await sync.run();
    await sync.disconnect('me@gmail.com');
    expect((password.value, (await sync.boxes()).length, (await txns()).length), (null, 0, 1));
    expect(await sync.run(), 0);
  });

  test('all the alerts for one card payment, SMS and emails, are one payment', () async {
    RawMessage mailOf(String id, String n, String title, int at) => RawMessage(source: RawSource.email, origin: 'alerts@hdfcbank.bank.in',
        receivedAt: at, title: title, body: File('test/fixtures/$id/$n.txt').readAsStringSync());
    final int at = fromIst(2026, 10, 2, 13, 26) + 49000;
    await processor.importMessages(<RawMessage>[
      mailOf('email.hdfc.debit_card.v1', '01', 'Rs.2273.62 debited via Debit Card **9473', at),
      mailOf('_negative', 'email_forex_notice_01', 'Important: Forex Conversion Markup Fee on cross border transaction using Debit Card Transaction', at),
      RawMessage(source: RawSource.sms, origin: 'VM-HDFCBK-S', receivedAt: at + 4000,
          body: 'ALERT:Rs.2273.62 spent via HDFC BANK Debit Card xx9473 at ANTHROPIC* CLAUDE SUB on Oct 2 2026 1:26PM without PIN/OTP.Not you?'),
    ]);
    expect((await txns()).map((Txn t) => t.amountPaise), <int>[227362]);
  });

  test('a dollar payment told by SMS and email is one payment', () async {
    final String sms = File('test/fixtures/sms.axis.credit_card_spent_foreign.v1/01.txt').readAsStringSync().trimRight();
    final int at = fromIst(2026, 12, 1, 22, 16) + 31000;
    final RawMessage a = RawMessage(source: RawSource.sms, origin: 'JK-AXISBK-S', receivedAt: at, body: sms);
    final RawMessage b = RawMessage(source: RawSource.email, origin: 'alerts@axis.bank.in', receivedAt: at,
        title: 'USD 23.6 spent on credit card no. XX6478', body: fixture('email.axis.card_spent_foreign.v1'));
    await processor.importMessages(<RawMessage>[a]);
    await processor.importMessages(<RawMessage>[b]);
    expect(await txns(), hasLength(1));
    expect(await db.select(db.transactionSources).get(), hasLength(2));
  });

  test('two mailboxes: each has its own place, and one in trouble does not stop the other', () async {
    final FakeMail second = FakeMail()..box[90] = bus(90);
    mail.box[5] = old(5, now - dayMs);
    final List<MailLogin> logins = <MailLogin>[];
    sync = EmailSync(settings: SettingsRepository(db), password: password, processor: processor, now: () => now,
        source: () => _Router(<String, FakeMail>{'a@gmail.com': mail, 'b@gmail.com': second}, logins));
    await sync.connect(address: 'A@gmail.com', password: 'one');
    await sync.connect(address: 'b@gmail.com', password: 'two');
    expect(await sync.run(), 2);
    expect(<String>{for (final MailLogin l in logins) '${l.address} ${l.password}'}, <String>{'a@gmail.com one', 'b@gmail.com two'});
    mail.problem = const MailProblem('refused', wrongPassword: true);
    second.box[91] = old(91, now - 2 * dayMs);
    expect(await sync.run(), 1);
    final List<EmailStatus> s = await sync.boxes();
    expect(s.map((EmailStatus b) => (b.address, b.needsUser, b.read)), <(String, bool, int)>[('a@gmail.com', true, 1), ('b@gmail.com', false, 2)]);
    await sync.disconnect('a@gmail.com');
    expect((await only()).address, 'b@gmail.com');
    expect(password.all.keys, <String>['b@gmail.com']);
  });

  test('the same alert in two mailboxes is one payment', () async {
    final FakeMail second = FakeMail()..box[90] = bus(90);
    mail.box[5] = bus(5);
    sync = EmailSync(settings: SettingsRepository(db), password: password, processor: processor, now: () => now,
        source: () => _Router(<String, FakeMail>{'a@gmail.com': mail, 'b@gmail.com': second}, <MailLogin>[]));
    await sync.connect(address: 'a@gmail.com', password: 'one');
    await sync.connect(address: 'b@gmail.com', password: 'two');
    await sync.run();
    expect(await txns(), hasLength(1));
  });

  test('a mailbox connected before there could be several carries on where it was', () async {
    final SettingsRepository settings = SettingsRepository(db);
    await settings.set('email_status', '{"address":"Me@gmail.com","host":"imap.gmail.com","lastOk":$now,"problem":null,"needsUser":false,"read":308}');
    await settings.set('email_cursor', '7:40');
    password.old = 'kept';
    mail
      ..box[40] = old(40, now - 3 * dayMs)
      ..box[41] = old(41, now - dayMs);
    expect(((await only()).address, (await only()).read), ('me@gmail.com', 308));
    expect(password.all, <String, String>{'me@gmail.com': 'kept'});
    await sync.run();
    expect(mail.fetched, <int>[41]);
    await sync.disconnect('me@gmail.com');
    expect(await sync.boxes(), isEmpty);
  });

  test('older emails: only the part not read yet, newest first, once', () async {
    await sync.connect(address: 'me@gmail.com', password: 'x');
    mail
      ..box[1] = old(1, now - 300 * dayMs)
      ..box[2] = old(2, now - 150 * dayMs)
      ..box[3] = old(3, now - 100 * dayMs)
      ..box[9] = old(9, now - dayMs);
    await sync.run();
    expect(mail.fetched, <int>[9]);
    await sync.askOlder('me@gmail.com', now - 182 * dayMs);
    expect(await sync.run(), 2);
    expect(mail.fetched, <int>[9, 3, 2]);
    expect(((await only()).covered, (await only()).olderSince), (now - 182 * dayMs, null));
    await sync.run();
    expect(mail.fetched, <int>[9, 3, 2]);
    await sync.askOlder('me@gmail.com', 0);
    await sync.run();
    expect(mail.fetched, <int>[9, 3, 2, 1]);
    expect(await txns(), hasLength(4));
  });

  test('reading older emails that is cut off goes on from there, whoever runs next', () async {
    await sync.connect(address: 'me@gmail.com', password: 'x');
    await sync.run();
    for (int u = 1; u <= 60; u++) {
      mail.box[u] = old(u, now - 200 * dayMs + u);
    }
    await sync.askOlder('me@gmail.com', 0);
    mail.breakAt = 20;
    final List<(int, int)> seen = <(int, int)>[];
    await sync.run(onProgress: (int done, int of) => seen.add((done, of)));
    expect(seen, <(int, int)>[(0, 60), (25, 60)]);
    expect((await only()).olderSince, 0);
    mail.breakAt = null;
    await sync.run();
    expect(mail.fetched, <int>[for (int u = 60; u >= 1; u--) u]);
    expect((await only()).olderSince, isNull);
  });

  test('a run still going does not bring back a mailbox that was disconnected', () async {
    await sync.connect(address: 'me@gmail.com', password: 'x');
    mail.box[5] = bus(5);
    await sync.run(onProgress: (int done, int of) {
      if (done == 0) sync.disconnect('me@gmail.com');
    });
    expect(await sync.boxes(), isEmpty);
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
    expect(await m.find(const MailQuery(afterUid: 11)), <int>[12]);
    await m.find(MailQuery(since: fromIst(2026, 3, 1, 12), before: fromIst(2026, 9, 5, 12), belowUid: 11));
    await m.find(const MailQuery(since: 0));
    final List<AlertMail> got = await m.read(<int>[11, 12]);
    await m.close();
    expect(got.map((AlertMail a) => (a.uid, a.from, a.text, a.sentAt)), <(int, String, String, int)>[
      (11, 'alerts@hdfcbank.bank.in', 'Dear Customer,\nRs.20.00 is debited', fromIst(2026, 12, 22, 20, 21) + 6000),
    ]);
    final String all = said.join('\n');
    expect(all, contains('EXAMINE "[Gmail]/All Mail"'));
    expect(all, contains('BODY.PEEK[]'));
    final List<String> asked = said.where((String l) => l.contains('SEARCH')).map((String l) => l.split('SEARCH ').last).toList();
    const String from = 'OR FROM "alerts@hdfcbank.bank.in" OR FROM "alerts@axis.bank.in" FROM "alerts@hdfcbank.net"';
    expect(asked, <String>['UID 12:* $from', 'UID 1:10 SINCE 1-Mar-2026 BEFORE 5-Sep-2026 $from', from]);
    for (final String touch in <String>['SELECT', 'STORE', 'EXPUNGE', 'MOVE', 'COPY', 'APPEND']) {
      expect(all, isNot(contains(' $touch ')), reason: touch);
    }
  });
}
