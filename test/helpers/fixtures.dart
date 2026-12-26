import 'dart:convert';
import 'dart:io';

import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/parsing/parsed_txn.dart';
import 'package:phoebe/domain/parsing/raw_message.dart';
import 'package:phoebe/domain/parsing/registry.dart';

/// One fixture: `NN.txt` (the message body, verbatim) and `NN.json`.
/// See test/fixtures/README.md for the JSON shape.
class Fixture {
  Fixture(this.name, this.message, this.meta);
  final String name;
  final RawMessage message;
  final Map<String, Object?> meta;
}

List<Fixture> loadFixtures(Directory dir) {
  final List<File> txts = dir
      .listSync()
      .whereType<File>()
      .where((File f) => f.path.endsWith('.txt'))
      .toList()
    ..sort((File a, File b) => a.path.compareTo(b.path));
  return <Fixture>[
    for (final File t in txts) _load(t),
  ];
}

Fixture _load(File txt) {
  final File json = File(txt.path.replaceFirst(RegExp(r'\.txt$'), '.json'));
  if (!json.existsSync()) throw StateError('${txt.path} has no matching .json');
  final Map<String, Object?> meta = (jsonDecode(json.readAsStringSync()) as Map<String, Object?>);
  final String body = txt.readAsStringSync().replaceFirst(RegExp(r'\n$'), '');
  return Fixture(
    txt.uri.pathSegments.last,
    RawMessage(
      source: RawSource.values.byName((meta['source'] as String?) ?? 'sms'),
      origin: meta['origin']! as String,
      receivedAt: DateTime.parse(meta['receivedAt']! as String).millisecondsSinceEpoch,
      title: (meta['title'] as String?) ?? '',
      body: body,
    ),
    meta,
  );
}

/// Problems with [f] under [registry]; empty means it passes. [parserId] is
/// the folder's parser, or null for a negative fixture (must not parse).
List<String> checkFixture(ParserRegistry registry, Fixture f, String? parserId) {
  final ParseOutcome o = registry.run(f.message);
  final Object? expect = f.meta['expect'];
  if (parserId == null || expect == null) {
    final String? ignored = f.meta['ignored'] as String?;
    if (o is Billed) return <String>['${f.name}: should not be read, but ${o.parserId} did'];
    if (o is Parsed) return <String>['${f.name}: should not parse, but ${o.parserId} read it'];
    if (ignored != null && (o is! Ignored || o.reason != ignored)) {
      return <String>['${f.name}: expected ignore rule $ignored, got $o'];
    }
    return <String>[];
  }
  if (o is Billed) {
    if (o.parserId != parserId) return <String>['${f.name}: read by ${o.parserId}, expected $parserId'];
    return _differences(f, expect as Map<String, Object?>, o.bill.toJson());
  }
  if (o is! Parsed) return <String>['${f.name}: expected $parserId to parse it, got ${_describe(o)}'];
  if (o.parserId != parserId) return <String>['${f.name}: parsed by ${o.parserId}, expected $parserId'];
  return _differences(f, expect as Map<String, Object?>, o.txn.toJson());
}

List<String> _differences(Fixture f, Map<String, Object?> expect, Map<String, Object?> got) {
  final List<String> problems = <String>[];
  expect.forEach((String k, Object? want) {
    if (!got.containsKey(k)) {
      problems.add('${f.name}: unknown field $k');
      return;
    }
    final Object? w = (k == 'occurredAt' || k == 'dueAt') && want is String ? DateTime.parse(want).millisecondsSinceEpoch : want;
    if (got[k] != w) problems.add('${f.name}: $k expected $w, got ${got[k]}');
  });
  return problems;
}

String _describe(ParseOutcome o) => switch (o) {
      Parsed(:final String parserId) => 'Parsed($parserId)',
      Billed(:final String parserId) => 'Billed($parserId)',
      Ignored(:final String reason) => 'Ignored($reason)',
      Unhandled(:final String error) => 'Unhandled($error)',
    };

/// Expected JSON for a parsed transaction, for writing new fixtures.
Map<String, Object?> expectJson(ParsedTxn t) => t.toJson();
