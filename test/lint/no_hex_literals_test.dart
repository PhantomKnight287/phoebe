import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Plan §8.2: no colour literals outside the tokens file. Features and
/// widgets must take colours from `PhoebeTokens`.
void main() {
  test('no Color(0x...) or Colors.<name> literals in features and widgets', () {
    final List<String> offenders = <String>[];
    for (final String dir in <String>['lib/features', 'lib/ui/widgets']) {
      for (final FileSystemEntity f in Directory(
        dir,
      ).listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final String src = f.readAsStringSync();
        final RegExp literal = RegExp(r'Color\(0x');
        final RegExp named = RegExp(r'Colors\.(?!transparent)\w+');
        if (literal.hasMatch(src) || named.hasMatch(src)) {
          offenders.add(f.path);
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason: 'Move colours into lib/ui/theme/tokens.dart',
    );
  });

  test('no hex colour literals anywhere in lib outside tokens.dart', () {
    final List<String> offenders = <String>[];
    for (final FileSystemEntity f in Directory(
      'lib',
    ).listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('ui/theme/tokens.dart')) continue;
      if (RegExp(r'Color\(0x[0-9A-Fa-f]{8}\)').hasMatch(f.readAsStringSync())) {
        offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty);
  });
}
