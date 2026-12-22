import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/import/axio.dart';
import 'package:phoebe/domain/import/csv.dart';
import 'package:phoebe/domain/parsing/ignore.dart';
import 'package:phoebe/domain/parsing/raw_message.dart';
import 'package:phoebe/domain/time.dart';

// Shape of an Axio expense report export; values are made up.
const String report = '"","axio","EXPENSE","REPORT","","","","","","",""\r\n'
    '"Name","Test User","","","","","","","","",""\r\n'
    '"FROM","2023-02-01","TO","2026-12-31"\r\n'
    '\r\n'
    '"DATE","TIME","PLACE","AMOUNT","DR/CR","ACCOUNT","EXPENSE","INCOME","CATEGORY","TAGS","NOTE"\r\n'
    '"2026-12-21","08:18 PM","CITY BUS","20","DR","HDFC  1270","Yes","\'-","TRAVEL","",""\r\n'
    '"2026-12-21","08:18 PM","CITY BUS","20","DR","HDFC  1270","Yes","\'-","TRAVEL","",""\r\n'
    '"2026-12-20","12:05 AM","SHOP, WITH COMMA","1,291.45","DR","HDFC credit 2809","Yes","\'-","SHOPPING","#Online","a ""quoted"" note"\r\n'
    '"2026-12-19","09:00 AM","GROWW","0.0","DR","HDFC  1270","No","\'-","INVESTMENT","",""\r\n'
    '\r\n'
    '"","","","","","","POWERED","BY","axio","","https://axio.co.in"\r\n';

void main() {
  group('parseCsv', () {
    test('quotes, escaped quotes, commas and CRLF', () {
      expect(parseCsv('a,"b,c","d ""e"""\r\n1,2,3\n'), <List<String>>[
        <String>['a', 'b,c', 'd "e"'],
        <String>['1', '2', '3'],
      ]);
    });
    test('newlines inside quotes and an empty last field', () {
      expect(parseCsv('"x\ny",\r\n'), <List<String>>[
        <String>['x\ny', ''],
      ]);
    });
  });

  group('AxioReport', () {
    test('reads data rows after the header, skipping zero amounts and the footer', () {
      final AxioReport r = AxioReport.parse(report);
      expect(r.rowCount, 4);
      expect(r.skippedZero, 1);
      expect(r.messages, hasLength(3));
      final RawMessage first = r.messages.first;
      expect(first.source, RawSource.statement);
      expect(first.origin, axioOrigin);
      expect(first.receivedAt, fromIst(2026, 12, 21, 20, 18));
      expect(jsonDecode(first.body), <String>['2026-12-21', '08:18 PM', 'CITY BUS', '20', 'DR', 'HDFC  1270', 'Yes', "'-", 'TRAVEL', '', '']);
      expect(r.messages[2].receivedAt, fromIst(2026, 12, 20, 0, 5));
    });

    test('identical rows stay identical messages (they collapse on import)', () {
      final AxioReport r = AxioReport.parse(report);
      expect(r.messages[0].body, r.messages[1].body);
    });

    test('a file without the Axio header is rejected', () {
      expect(() => AxioReport.parse('a,b,c\r\n1,2,3'), throwsFormatException);
    });
  });

  test('SMS ignore rules never apply to imported statement rows', () {
    final RawMessage m = AxioReport.parse(report).messages.first;
    expect(ignoreReason(m), isNull);
  });
}
