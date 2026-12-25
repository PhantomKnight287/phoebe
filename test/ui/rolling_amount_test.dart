import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/domain/money.dart';
import 'package:phoebe/ui/widgets/rolling_amount.dart';

void main() {
  Future<void> show(WidgetTester t, String raw, {int shakes = 0, bool still = false}) => t.pumpWidget(MaterialApp(
        theme: buildPhoebeTheme(),
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: Center(child: RollingAmount(raw: raw, shakes: shakes, style: const TextStyle(fontSize: 40))),
        ),
      ));

  /// What a person reads, left to right.
  String read(WidgetTester t) {
    final List<Element> e = find.descendant(of: find.byType(RollingAmount), matching: find.byType(Text)).evaluate().toList()
      ..sort((Element a, Element b) => t.getCenter(find.byWidget(a.widget)).dx.compareTo(t.getCenter(find.byWidget(b.widget)).dx));
    return e.map((Element x) => (x.widget as Text).data).join();
  }

  group('grouped', () {
    const Map<String, String> cases = <String, String>{
      '': '0', '5': '5', '999': '999', '1000': '1,000', '123456': '1,23,456', '12345678.5': '1,23,45,678.5', '0.': '0.', '1234.': '1,234.',
    };
    cases.forEach((String raw, String want) => test('"$raw" -> "$want"', () => expect(groupTyped(raw), want)));
  });

  testWidgets('typing builds the number with commas in the right places', (WidgetTester tester) async {
    for (final String s in <String>['', '1', '12', '123', '1234', '12345', '123456']) {
      await show(tester, s);
      await tester.pump(const Duration(milliseconds: 60)); // quicker than the animation
    }
    await tester.pumpAndSettle();
    expect(read(tester), '₹1,23,456');
  });

  testWidgets('deleted digits leave, also when typing over them quickly', (WidgetTester tester) async {
    await show(tester, '1234');
    await tester.pumpAndSettle();
    await show(tester, '123');
    await tester.pump(const Duration(milliseconds: 30));
    await show(tester, '1239');
    await tester.pumpAndSettle();
    expect(read(tester), '₹1,239');
    await show(tester, '');
    await tester.pumpAndSettle();
    expect(read(tester), '₹0');
  });

  testWidgets('a refused key shakes it and leaves it where it was', (WidgetTester tester) async {
    await show(tester, '12');
    await tester.pumpAndSettle();
    final double x = tester.getCenter(find.text('1')).dx;
    await show(tester, '12', shakes: 1);
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.getCenter(find.text('1')).dx, isNot(closeTo(x, 0.5)));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('1')).dx, closeTo(x, 0.01));
  });

  testWidgets('with animations off in Android, it just changes', (WidgetTester tester) async {
    await show(tester, '12', still: true);
    await show(tester, '1234', still: true);
    await tester.pump();
    await tester.pump();
    expect(read(tester), '₹1,234');
    expect(tester.hasRunningAnimations, isFalse);
  });
}
