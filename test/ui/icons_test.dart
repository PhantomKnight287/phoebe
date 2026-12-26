import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/seed.dart';
import 'package:phoebe/ui/icons.dart';

void main() {
  test('every icon that is offered or was ever stored exists, once', () {
    final List<String> all = <String>[for (final m in iconGroups.values) ...m.keys];
    expect(all.toSet().length, all.length);
    expect(all, containsAll(commonIcons));
    expect(all, containsAll(seedCategories.map((SeedCategory c) => c.icon)));
    // What could be chosen before 26 December 2026.
    expect(all, containsAll('coffee pizza beer car train-front bike hotel gift shirt scissors dumbbell pill baby dog book music '
        'gamepad-2 tv smartphone laptop wrench briefcase landmark piggy-bank heart tag users cloud'.split(' ')));
  });
}
