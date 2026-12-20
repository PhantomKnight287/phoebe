import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/ui/theme/theme.dart';
import 'package:phoebe/ui/theme/tokens.dart';
import 'package:phoebe/ui/widgets/privacy.dart';

/// Pumps [child] in the Phoebe theme at a fixed width for a golden.
Future<PrivacyController> pumpGolden(
  WidgetTester tester,
  Widget child, {
  bool revealed = false,
  double textScale = 1.0,
  double width = 350,
  Color? background,
}) async {
  tester.view.physicalSize = Size(width + 40, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final PrivacyController privacy = PrivacyController();
  if (revealed) {
    privacy.reveal();
  }
  await tester.pumpWidget(
    PrivacyScope(
      controller: privacy,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildPhoebeTheme(),
        builder: (BuildContext context, Widget? c) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: c!,
        ),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: RepaintBoundary(
                key: const ValueKey<String>('golden'),
                child: ColoredBox(
                  color: PhoebeTokens.dark.bg,
                  child: SizedBox(
                    width: width,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[child],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return privacy;
}

/// Records every platform haptic call made during [body].
Future<List<String>> recordHaptics(
  WidgetTester tester,
  Future<void> Function() body,
) async {
  final List<String> calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (MethodCall c) async {
      if (c.method == 'HapticFeedback.vibrate') {
        calls.add(c.arguments as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  await body();
  return calls;
}
