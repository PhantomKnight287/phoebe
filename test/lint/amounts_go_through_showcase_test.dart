import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Screens write amounts with `showRupees` and `showCompact`, which hide them
/// in showcase mode. The plain formatters are for data and `lib/ui/showcase.dart`.
void main() {
  test('no screen formats an amount by itself', () {
    final List<String> bad = <String>[];
    for (final String root in <String>['lib/features', 'lib/ui']) {
      for (final File f in Directory(root).listSync(recursive: true).whereType<File>().where((File f) => f.path.endsWith('.dart'))) {
        if (f.path.endsWith('ui/showcase.dart')) continue;
        if (RegExp(r'\b(formatRupees|compactRupees)\(').hasMatch(f.readAsStringSync())) bad.add(f.path);
      }
    }
    expect(bad, isEmpty);
  });
}
