import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:home_widget/home_widget.dart';

import '../data/db/database.dart';
import '../data/home_widgets/widget_data.dart';
import '../ui/theme/tokens.dart';

/// Redraws the home screen widgets from the database. Works from the
/// background isolate too. Never throws: a widget is not worth a crash.
Future<void> updateHomeWidgets(PhoebeDatabase db) async {
  try {
    const PhoebeTokens t = PhoebeTokens.dark;
    final Map<String, Object?> d = await widgetData(
      db,
      now: DateTime.now().millisecondsSinceEpoch,
      colour: (Category? c) => (c == null ? t.textTertiary : t.category(c.colorToken)).toARGB32(),
    );
    await HomeWidget.saveWidgetData<String>('data', jsonEncode(d));
    for (final String p in homeWidgetNames.keys) {
      await HomeWidget.updateWidget(qualifiedAndroidName: 'fyi.procrastinator.phoebe.widgets.$p');
    }
  } catch (e) {
    debugPrint('Phoebe: widgets failed: $e');
  }
}

/// What a widget was tapped for: `phoebe://add`, `phoebe://review`, ...
Future<String?> launchedFromWidget() async => (await HomeWidget.initiallyLaunchedFromHomeWidget())?.host;
Stream<String?> get widgetTaps => HomeWidget.widgetClicked.map((Uri? u) => u?.host);

/// Kotlin providers in `android/.../widgets/`, and what they are called.
const Map<String, String> homeWidgetNames = <String, String>{
  'SpentWidget': 'Spent this month',
  'WeekWidget': 'This week',
  'BudgetWidget': 'Budget left',
  'QuickAddWidget': 'Quick add',
};

/// Android asks the user to confirm placing it.
Future<void> placeHomeWidget(String provider) =>
    HomeWidget.requestPinWidget(qualifiedAndroidName: 'fyi.procrastinator.phoebe.widgets.$provider');
