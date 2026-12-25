import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/ui/widgets/device_clock.dart';

class _Label extends StatelessWidget {
  const _Label();
  @override
  Widget build(BuildContext context) => Text(whenLabel(fromIst(2026, 12, 21, 18, 22), fromIst(2026, 12, 25, 9)));
}

void main() {
  testWidgets('screens already showing change with the phone setting', (WidgetTester tester) async {
    addTearDown(() => ClockStyle.current = const ClockStyle());
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    tester.platformDispatcher
      ..localeTestValue = const Locale('en', 'IN')
      ..alwaysUse24HourFormatTestValue = false;
    await tester.pumpWidget(MaterialApp(
      builder: (BuildContext context, Widget? child) => DeviceClock(child: child!),
      home: const _Label(),
    ));
    await tester.pump();
    expect(find.text('21 Dec, 6:22 pm'), findsOneWidget);
    tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
    for (final AppLifecycleState s in <AppLifecycleState>[
      AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused,
      AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    await tester.pump();
    expect(find.text('21 Dec, 18:22'), findsOneWidget);
  });
}
