import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/parsing/content_hash.dart';
import 'package:phoebe/domain/parsing/ignore.dart';
import 'package:phoebe/domain/parsing/parsed_txn.dart';
import 'package:phoebe/domain/parsing/parser.dart';
import 'package:phoebe/domain/parsing/raw_message.dart';
import 'package:phoebe/domain/parsing/registry.dart';

// Synthetic messages only: these test the framework, not any bank's format.
RawMessage msg(String body, {String origin = 'AB-TESTER', int at = 1000}) =>
    RawMessage(source: RawSource.sms, origin: origin, receivedAt: at, body: body);

class FakeParser extends TxnParser {
  FakeParser(this.id, this.result, {this.handles = true, this.throws = false});
  @override
  final String id;
  final ParsedTxn? result;
  final bool handles;
  final bool throws;
  int calls = 0;
  @override
  bool canHandle(RawMessage m) => handles;
  @override
  ParsedTxn? parse(RawMessage m) {
    calls++;
    if (throws) throw const FormatException('boom');
    return result;
  }
}

ParsedTxn txn(int paise) => ParsedTxn(
      direction: TxnDirection.debit,
      amountPaise: paise,
      occurredAt: 1000,
    );

void main() {
  group('parser ids', () {
    test('valid ids are accepted', () {
      for (final String id in <String>['sms.hdfc.upi_debit.v1', 'notification.gpay.paid.v12', 'email.x.y.v2']) {
        expect(isValidParserId(id), isTrue, reason: id);
      }
    });
    test('unversioned or malformed ids are rejected', () {
      for (final String id in <String>['sms.hdfc.upi_debit', 'hdfc.v1', 'SMS.hdfc.x.v1', 'fax.a.b.v1', 'sms.a.b.v0']) {
        expect(isValidParserId(id), isFalse, reason: id);
      }
    });
    test('registry refuses bad and duplicate ids', () {
      expect(() => ParserRegistry(<TxnParser>[FakeParser('bad', null)]), throwsArgumentError);
      expect(
        () => ParserRegistry(<TxnParser>[FakeParser('sms.a.b.v1', null), FakeParser('sms.a.b.v1', null)]),
        throwsArgumentError,
      );
    });
  });

  group('ignore list', () {
    String? reason(String body) => ignoreReason(msg(body));

    test('OTP messages are ignored', () {
      expect(reason('123456 is your OTP. Do not share it.'), 'ignore.otp.v1');
      expect(reason('Your one time password is 4321'), 'ignore.otp.v1');
      expect(reason('Use verification code 9988 to sign in'), 'ignore.otp.v1');
    });

    test('a past transaction that mentions OTP is not ignored', () {
      expect(reason('Rs.100 debited from a/c. Never share your OTP with anyone.'), isNull);
    });

    test('future debits (mandate pre-alerts) are ignored', () {
      expect(reason('Rs.199 will be debited on 05-12-26 for your mandate'), 'ignore.future_debit.v1');
      expect(reason('Rs.199 will be auto-debited tomorrow'), 'ignore.future_debit.v1');
      expect(reason('Rs.199 is scheduled to be debited on 05-12-26'), 'ignore.future_debit.v1');
    });

    test('a future debit is ignored even if other text says credited', () {
      expect(reason('Rs.50 credited. Rs.199 will be debited on 05-12-26'), 'ignore.future_debit.v1');
    });

    test('future deductions are ignored', () {
      expect(reason('Rs.500 will be deducted on 05/12/26 for your mandate'), 'ignore.future_deduct.v1');
      expect(reason('Bill Amt: Rs.300 Will be deducted from your account'), 'ignore.future_deduct.v1');
    });

    test('declined transactions are ignored', () {
      expect(reason('Transaction Declined! Rs.50 on card'), 'ignore.declined.v1');
      expect(reason('TXN DECLINED: Rs.50 on card'), 'ignore.declined.v1');
    });

    test('promotional senders are ignored', () {
      expect(ignoreReason(msg('Get Rs.500 off today', origin: 'VM-BANKXX-P')), 'ignore.promo_sender.v1');
      expect(ignoreReason(msg('Rs.100 debited from a/c', origin: 'VM-BANKXX-S')), isNull);
    });

    test('statements and due reminders are ignored', () {
      expect(reason('Card Statement: Total due: Rs.500 Min.due: Rs.50'), 'ignore.statement.v1');
      expect(reason('Rs.500 credited towards your statement'), isNull);
    });

    test('messages without any rupee amount are ignored', () {
      expect(reason('Login alert for your account'), 'ignore.no_amount.v1');
      expect(reason('Txn Amt:USD23.60 done'), 'ignore.no_amount.v1');
    });

    test('mandate set-up notices are ignored', () {
      expect(reason('UPI mandate set up for SomeApp for INR 299.00'), 'ignore.mandate_setup.v1');
      expect(reason('Your UPI mandate has been successfully created towards X for INR 199.00'), 'ignore.mandate_setup.v1');
      expect(reason('UPI Mandate: Sent Rs.199.00 from a/c'), isNull);
    });

    test('autopay activation notices are ignored', () {
      expect(reason('AutoPay activation successful.\nTxn amt: INR 10.00'), 'ignore.autopay_activation.v1');
    });

    test('ordinary messages are not ignored', () {
      expect(reason('Rs.100 debited from a/c XX1234'), isNull);
      expect(reason('Hello Rs.5 there'), isNull);
    });
  });

  group('registry', () {
    test('ignore runs before parsers', () {
      final FakeParser p = FakeParser('sms.a.b.v1', txn(100));
      final ParseOutcome o = ParserRegistry(<TxnParser>[p]).run(msg('1234 is your OTP'));
      expect(o, isA<Ignored>().having((Ignored i) => i.reason, 'reason', 'ignore.otp.v1'));
      expect(p.calls, 0);
    });

    test('first parser that returns a transaction wins', () {
      final FakeParser skip = FakeParser('sms.a.skip.v1', txn(1), handles: false);
      final FakeParser none = FakeParser('sms.a.none.v1', null);
      final FakeParser win = FakeParser('sms.a.win.v1', txn(500));
      final FakeParser later = FakeParser('sms.a.later.v1', txn(900));
      final ParseOutcome o = ParserRegistry(<TxnParser>[skip, none, win, later]).run(msg('Rs.1 x'));
      expect(o, isA<Parsed>().having((Parsed p) => p.parserId, 'id', 'sms.a.win.v1'));
      expect((o as Parsed).txn.amountPaise, 500);
      expect(skip.calls, 0);
      expect(later.calls, 0);
    });

    test('parsers see the body without trailing whitespace (Android SMS bodies often end in a newline)', () {
      final AnchoredParser p = AnchoredParser();
      final ParseOutcome o = ParserRegistry(<TxnParser>[p]).run(msg('Rs.5 ends here\n  '));
      expect(o, isA<Parsed>());
      expect(p.seen, 'Rs.5 ends here');
    });

    test('no match is unhandled', () {
      expect(ParserRegistry(const <TxnParser>[]).run(msg('Rs.1 x')), isA<Unhandled>());
    });

    test('a throwing parser is unhandled, not a crash, and later parsers still run', () {
      final ParseOutcome bad = ParserRegistry(<TxnParser>[FakeParser('sms.a.b.v1', null, throws: true)]).run(msg('Rs.1 x'));
      expect(bad, isA<Unhandled>().having((Unhandled u) => u.error, 'error', contains('sms.a.b.v1')));
      final ParseOutcome ok = ParserRegistry(<TxnParser>[
        FakeParser('sms.a.b.v1', null, throws: true),
        FakeParser('sms.a.c.v1', txn(5)),
      ]).run(msg('Rs.1 x'));
      expect(ok, isA<Parsed>());
    });

    test('a zero or negative amount is unhandled', () {
      expect(ParserRegistry(<TxnParser>[FakeParser('sms.a.b.v1', txn(0))]).run(msg('Rs.1 x')), isA<Unhandled>());
      expect(ParserRegistry(<TxnParser>[FakeParser('sms.a.b.v1', txn(-5))]).run(msg('Rs.1 x')), isA<Unhandled>());
    });
  });

  group('content hash', () {
    test('sha256 matches known vectors', () {
      expect(sha256Hex(''), 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855');
      expect(sha256Hex('abc'), 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
      expect(
        sha256Hex('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq'),
        '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
      );
      expect(sha256Hex('₹'), sha256Hex('\u20b9'));
      expect(sha256Hex('a' * 1000).length, 64);
    });

    test('same message hashes the same, whitespace-insensitive', () {
      expect(contentHash(msg('Rs.5  paid\n')), contentHash(msg('Rs.5 paid')));
    });

    test('time, sender, source and body all distinguish messages', () {
      final String base = contentHash(msg('Rs.5 paid'));
      expect(contentHash(msg('Rs.5 paid', at: 2000)), isNot(base));
      expect(contentHash(msg('Rs.5 paid', origin: 'XY-OTHER')), isNot(base));
      expect(contentHash(msg('Rs.6 paid')), isNot(base));
      expect(
        contentHash(RawMessage(source: RawSource.notification, origin: 'AB-TESTER', receivedAt: 1000, body: 'Rs.5 paid')),
        isNot(base),
      );
    });
  });
}

class AnchoredParser extends TxnParser {
  String? seen;
  @override
  String get id => 'sms.a.anchored.v1';
  @override
  bool canHandle(RawMessage m) => true;
  @override
  ParsedTxn? parse(RawMessage m) {
    seen = m.body;
    return RegExp(r'ends here$').hasMatch(m.body) ? txn(500) : null;
  }
}
