import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/export/csv.dart';

void main() {
  test('amounts are plain numbers, exact to the paisa', () {
    expect(<int>[2250, 5, 0, -129145, 123456789012].map(csvAmount), <String>['22.50', '0.05', '0.00', '-1291.45', '1234567890.12']);
  });
  test('text that would break the file or run as a formula cannot', () {
    expect(csvText('Tea, "special"'), '"Tea, ""special"""');
    expect(csvText('two\nlines'), 'two lines');
    expect(csvText('=HYPERLINK("http://x")'), '"\'=HYPERLINK(""http://x"")"');
    for (final String s in <String>['+1', '-1', '@x', '=1']) {
      expect(csvText(s), "'$s");
    }
  });
  test('the file as a whole', () {
    final String f = paymentsCsv(const <CsvPayment>[
      CsvPayment(
          date: '2026-12-24', time: '09:44', payee: 'Pune Metro', category: 'Transport', account: 'One Pune card ••9583', type: 'expense',
          outPaise: 2250, inPaise: 0, spentPaise: 2250, note: '', reference: '586602143586'),
    ]);
    expect(f, '\ufeffDate,Time,Payee,Category,Account,Type,Money out,Money in,Counted as spending,Note,Reference\r\n'
        '2026-12-24,09:44,Pune Metro,Transport,One Pune card ••9583,expense,22.50,,22.50,,Ref 586602143586\r\n');
  });
}
