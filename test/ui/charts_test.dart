import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/widgets/charts.dart';

void main() {
  Future<void> pump(WidgetTester t, Widget w) =>
      t.pumpWidget(MaterialApp(theme: buildPhoebeTheme(), home: Center(child: SizedBox(width: 303, child: w))));

  testWidgets('the category bar is in proportion for real amounts, and skips refunded categories', (WidgetTester tester) async {
    await pump(tester, const StackedColourBar(segments: <ColourSegment>[
      ColourSegment(Color.from(alpha: 1, red: 1, green: 0, blue: 0), 9000000),
      ColourSegment(Color.from(alpha: 1, red: 0, green: 1, blue: 0), 3000000),
      ColourSegment(Color.from(alpha: 1, red: 0, green: 0, blue: 1), -500),
    ]));
    final List<double> w = <double>[
      for (final Element e in find.descendant(of: find.byType(StackedColourBar), matching: find.byType(ColoredBox)).evaluate())
        (e.renderObject! as RenderBox).size.width,
    ];
    expect(w, hasLength(2));
    expect(w[0] / w[1], closeTo(3, 0.05));
    for (final Element e in find.descendant(of: find.byType(StackedColourBar), matching: find.byType(ColoredBox)).evaluate()) {
      expect((e.renderObject! as RenderBox).size.height, 12, reason: 'zero height is invisible');
    }
  });

  testWidgets('a day with more refunds than spending draws as an empty bar', (WidgetTester tester) async {
    await pump(tester, const DailyBars(values: <int>[-500, 1000]));
    expect(tester.takeException(), isNull);
  });

  testWidgets('every column of the daily bars can be tapped and is named', (WidgetTester tester) async {
    final List<int> hit = <int>[];
    await tester.pumpWidget(MaterialApp(
      theme: buildPhoebeTheme(),
      home: Center(
        child: SizedBox(
          width: 300,
          child: DailyBars(values: List<int>.filled(30, 0), height: 40, onDay: hit.add, dayLabel: (int i) => 'day $i'),
        ),
      ),
    ));
    final Rect r = tester.getRect(find.byType(DailyBars));
    expect(r.height, 48);
    await tester.tapAt(r.topLeft + const Offset(1, 1));
    await tester.tapAt(r.topRight + const Offset(-1, 1));
    await tester.tapAt(r.topLeft + const Offset(159, 47));
    expect(hit, <int>[0, 29, 15]);
    expect(find.bySemanticsLabel('day 7'), findsOneWidget);
  });
}
