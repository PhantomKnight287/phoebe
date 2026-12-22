import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/dedup/dedup.dart';

const int min = 60000;
const int day = 86400000;

Sighting s(int at, {String? ref, Set<String> parsers = const <String>{'sms.a.x.v1'}, bool bill = false}) =>
    Sighting(occurredAt: at, refNo: ref, parserIds: parsers, cardBill: bill);

const String row = 'statement.axio.csv_row.v1';

/// An existing transaction seen by [captured] alerts and [imported] rows.
Sighting seen(int at, {required int captured, required int imported}) => Sighting(
      occurredAt: at,
      refNo: null,
      parserIds: <String>{'sms.a.x.v1', if (imported > 0) row},
      capturedSources: captured,
      importedRows: imported,
    );

Sighting importRow(int at) => Sighting(occurredAt: at, refNo: null, parserIds: const <String>{row}, isImportRow: true);

void main() {
  // Amount, direction and account are equal for every pair here: the
  // repository only offers candidates that match on those.
  final List<(String, Sighting, Sighting, bool)> cases = <(String, Sighting, Sighting, bool)>[
    ('same ref, far apart', s(0, ref: 'R1'), s(3 * day, ref: 'R1', parsers: <String>{'sms.a.y.v1'}), true),
    ('same ref, same format', s(0, ref: 'R1'), s(0, ref: 'R1'), true),
    ('different refs, same minute', s(0, ref: 'R1'), s(0, ref: 'R2', parsers: <String>{'sms.a.y.v1'}), false),
    ('other format, 10 min apart', s(0), s(10 * min, parsers: <String>{'sms.a.y.v1'}), true),
    ('other format, 11 min apart', s(0), s(11 * min, parsers: <String>{'sms.a.y.v1'}), false),
    ('other format, one side has ref', s(0, ref: 'R1'), s(2 * min, parsers: <String>{'sms.a.y.v1'}), true),
    ('same format, 1 min apart, no refs (two real payments)', s(0), s(min), false),
    ('existing has several formats incl. this one', s(0, parsers: <String>{'sms.a.x.v1', 'sms.a.y.v1'}), s(min, parsers: <String>{'sms.a.y.v1'}), false),
    ('card bill credits 2 days apart', s(0, bill: true), s(2 * day, bill: true, parsers: <String>{'sms.a.y.v1'}), true),
    ('card bill credits 6 days apart', s(0, bill: true), s(6 * day, bill: true, parsers: <String>{'sms.a.y.v1'}), false),
    ('only one side a card bill: normal window', s(0, bill: true), s(2 * day, parsers: <String>{'sms.a.y.v1'}), false),
  ];

  group('import rows (one row per alert the exporting app saw)', () {
    test('a second row merges while the transaction had more alerts than rows', () {
      expect(sameTransaction(seen(0, captured: 3, imported: 1), importRow(min)), isTrue);
      expect(sameTransaction(seen(0, captured: 2, imported: 1), importRow(min)), isTrue);
    });
    test('once rows match alerts, another row is a new payment', () {
      expect(sameTransaction(seen(0, captured: 1, imported: 1), importRow(min)), isFalse);
    });
    test('the time window still applies', () {
      expect(sameTransaction(seen(0, captured: 3, imported: 1), importRow(11 * min)), isFalse);
    });
  });

  for (final (String name, Sighting a, Sighting b, bool want) in cases) {
    test(name, () {
      expect(sameTransaction(a, b), want);
      expect(sameTransaction(b, a), want, reason: 'must be symmetric');
    });
  }
}
