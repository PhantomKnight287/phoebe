import 'dart:convert';

import '../enums.dart';
import '../parsing/extract.dart';
import '../parsing/raw_message.dart';
import 'csv.dart';

/// `raw_events.origin` for rows imported from an Axio expense report.
const String axioOrigin = 'axio';

const List<String> axioHeader = <String>[
  'DATE', 'TIME', 'PLACE', 'AMOUNT', 'DR/CR', 'ACCOUNT', 'EXPENSE', 'INCOME', 'CATEGORY', 'TAGS', 'NOTE',
];

/// An Axio "expense report" CSV export, turned into one captured message
/// per row so the normal pipeline (parse, resolve, dedup) handles it. The
/// body is the row's 11 fields as a JSON list; identical rows give identical
/// messages and so collapse into one event (Axio repeats some rows).
class AxioReport {
  AxioReport._(this.messages, this.rowCount, this.skippedZero);

  final List<RawMessage> messages;
  final int rowCount;

  /// Rows with a zero amount, which are never transactions.
  final int skippedZero;

  static final RegExp _date = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
  static final RegExp _time = RegExp(r'^(\d{1,2}):(\d{2}) (AM|PM)$');

  factory AxioReport.parse(String text) {
    final List<List<String>> rows = parseCsv(text);
    final int h = rows.indexWhere((List<String> r) =>
        r.length >= axioHeader.length &&
        List<String>.generate(axioHeader.length, (int i) => r[i].trim().toUpperCase()).join(',') == axioHeader.join(','));
    if (h < 0) throw const FormatException('Not an Axio expense report: no DATE,TIME,PLACE,... header');
    final List<RawMessage> out = <RawMessage>[];
    int count = 0;
    int zero = 0;
    for (final List<String> r in rows.skip(h + 1)) {
      if (r.length < axioHeader.length) continue;
      final RegExpMatch? d = _date.firstMatch(r[0].trim());
      final RegExpMatch? t = _time.firstMatch(r[1].trim());
      if (d == null || t == null) continue; // footer and blank lines
      count++;
      final int? at = istFrom(
        year: d.group(1)!,
        month: d.group(2)!,
        day: d.group(3)!,
        hour: t.group(1),
        minute: t.group(2),
        pm: t.group(3) == 'PM',
      );
      if (at == null) continue;
      final String amount = r[3].trim();
      if (RegExp(r'^[0.,]+$').hasMatch(amount)) {
        zero++;
        continue;
      }
      out.add(RawMessage(
        source: RawSource.statement,
        origin: axioOrigin,
        receivedAt: at,
        body: jsonEncode(r.take(axioHeader.length).toList()),
      ));
    }
    return AxioReport._(out, count, zero);
  }
}
