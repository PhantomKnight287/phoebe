import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/parsing/extract.dart';
import 'package:phoebe/domain/parsing/parsed_txn.dart';
import 'package:phoebe/domain/parsing/parser.dart';
import 'package:phoebe/domain/parsing/parsers/all.dart';
import 'package:phoebe/domain/parsing/raw_message.dart';
import 'package:phoebe/domain/parsing/registry.dart';

import '../../helpers/fixtures.dart';

/// Plan §5.3: every parser is driven by real, anonymised samples in
/// `test/fixtures/<parser_id>/`. A parser without fixtures fails here, and so
/// does a fixture folder with no parser. `_negative/` holds messages that
/// must never become transactions.
void main() {
  final Directory root = Directory('test/fixtures');
  final ParserRegistry registry = ParserRegistry(allParsers);

  for (final String id in <String>[...registry.parserIds, ...registry.billParserIds]) {
    test('$id has fixtures and they pass', () {
      final Directory dir = Directory('${root.path}/$id');
      expect(dir.existsSync(), isTrue, reason: 'missing ${dir.path}');
      final List<Fixture> fx = loadFixtures(dir);
      expect(fx, isNotEmpty, reason: '${dir.path} has no NN.txt samples');
      final List<String> problems = <String>[
        for (final Fixture f in fx) ...checkFixture(registry, f, f.meta['expect'] == null ? null : id),
      ];
      expect(problems, isEmpty);
    });
  }

  test('negative fixtures never parse', () {
    final List<String> problems = <String>[
      for (final Fixture f in loadFixtures(Directory('${root.path}/_negative'))) ...checkFixture(registry, f, null),
    ];
    expect(problems, isEmpty);
  });

  test('every fixture folder belongs to a registered parser', () {
    final List<String> orphans = <String>[
      for (final Directory d in root.listSync().whereType<Directory>())
        if (!d.uri.pathSegments.where((String s) => s.isNotEmpty).last.startsWith('_') &&
            !<String>[...registry.parserIds, ...registry.billParserIds].contains(d.uri.pathSegments.where((String s) => s.isNotEmpty).last))
          d.path,
    ];
    expect(orphans, isEmpty);
  });

  group('harness self-check (synthetic parser, temp fixtures)', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('phoebe_fx'));
    tearDown(() => tmp.deleteSync(recursive: true));

    final ParserRegistry synthetic = ParserRegistry(<TxnParser>[_Synthetic()]);

    void write(String n, String body, String json) {
      File('${tmp.path}/$n.txt').writeAsStringSync('$body\n');
      File('${tmp.path}/$n.json').writeAsStringSync(json);
    }

    test('a matching fixture passes and a wrong field is reported', () {
      write('01', 'SYN Rs.12.50',
          '{"origin":"AB-SYN","receivedAt":"2026-12-05T10:00:00+05:30","expect":{"amountPaise":1250,"direction":"debit","occurredAt":"2026-12-05T10:00:00+05:30"}}');
      write('02', 'SYN Rs.1', '{"origin":"AB-SYN","receivedAt":"2026-12-05T10:00:00+05:30","expect":{"amountPaise":999}}');
      final List<Fixture> fx = loadFixtures(tmp);
      expect(checkFixture(synthetic, fx[0], 'sms.syn.basic.v1'), isEmpty);
      expect(checkFixture(synthetic, fx[1], 'sms.syn.basic.v1').single, contains('amountPaise expected 999'));
    });

    test('negative fixtures check the ignore rule', () {
      write('01', 'Your OTP is 1234', '{"origin":"AB-SYN","receivedAt":"2026-12-05T10:00:00+05:30","ignored":"ignore.otp.v1"}');
      write('02', 'SYN Rs.5', '{"origin":"AB-SYN","receivedAt":"2026-12-05T10:00:00+05:30","expect":null}');
      final List<Fixture> fx = loadFixtures(tmp);
      expect(checkFixture(synthetic, fx[0], null), isEmpty);
      expect(checkFixture(synthetic, fx[1], null).single, contains('should not parse'));
    });

    test('a .txt without .json is an error', () {
      File('${tmp.path}/01.txt').writeAsStringSync('x');
      expect(() => loadFixtures(tmp), throwsStateError);
    });
  });
}

class _Synthetic extends TxnParser {
  @override
  String get id => 'sms.syn.basic.v1';
  @override
  bool canHandle(RawMessage m) => m.body.startsWith('SYN ');
  @override
  ParsedTxn? parse(RawMessage m) => ParsedTxn(
        direction: TxnDirection.debit,
        amountPaise: amountsInPaise(m.body).first,
        occurredAt: m.receivedAt,
      );
}
