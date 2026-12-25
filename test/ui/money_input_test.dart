import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/fields.dart';
import 'package:phoebe/ui/widgets/money_input.dart';

/// "1,23|,456": the bar is the cursor.
TextEditingValue at(String s) {
  final int i = s.indexOf('|');
  return TextEditingValue(text: s.replaceFirst('|', ''), selection: TextSelection.collapsed(offset: i));
}

String shown(TextEditingValue v) => v.text.replaceRange(v.selection.end, v.selection.end, '|');

void main() {
  String edit(String before, String after) => shown(MoneyInputFormatter().formatEditUpdate(at(before), at(after)));

  test('commas appear and the cursor stays by its digit', () {
    expect(edit('30,000|', '30,0000|'), '3,00,000|');
    expect(edit('1,23|,456', '1,2|,456'), '12|,456');
    expect(edit('1|,000', '19|,000'), '19|,000');
    expect(edit('12|,345', '129|,345'), '1,29|,345');
  });

  test('backspace over a comma takes the digit before it', () {
    expect(edit('1,23,|456', '1,23|456'), '12|,456');
  });

  test('refuses what is not an amount', () {
    expect(edit('1.25|', '1.255|'), '1.25|');
    expect(edit('1.2|', '1.2.|'), '1.2|');
    expect(edit('12|', '12a|'), '12|');
    expect(edit('99,99,99,999|', '99,99,99,9999|'), '99,99,99,999|');
  });

  test('pasted text and odd starts', () {
    expect(edit('|', '₹ 300,000|'), '3,00,000|');
    expect(edit('|', '.|'), '0.|');
    expect(edit('0|', '05|'), '5|');
    expect(edit('5|', '|'), '|');
  });

  testWidgets('a money field shows commas and its explanation', (WidgetTester tester) async {
    final TextEditingController c = TextEditingController();
    addTearDown(c.dispose);
    await tester.pumpWidget(MaterialApp(
      theme: buildPhoebeTheme(),
      home: Scaffold(body: PhoebeTextField.money(controller: c, label: 'Credit limit', help: 'The most.')),
    ));
    expect(find.text('₹'), findsOneWidget, reason: 'also while empty');
    await tester.enterText(find.byType(TextField), '300000');
    expect(c.text, '3,00,000');
    expect(find.text('The most.'), findsOneWidget);
  });

  test('correcting the first digit of a round amount keeps its zeros', () {
    expect(edit('1|,00,000', '|,00,000'), '|00,000');
    expect(edit('|00,000', '2|00,000'), '2|,00,000');
  });
}
