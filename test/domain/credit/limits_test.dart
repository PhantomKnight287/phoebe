import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/credit/limits.dart';

void main() {
  group('limitStatus', () {
    test('a stated available limit wins, moved on by what came after it', () {
      final LimitStatus s = limitStatus(outstanding: 100, limit: 1000, stated: 700, debitsSince: 50, creditsSince: 20);
      expect((s.available, s.limit, s.estimated, s.used), (670, 1000, false, 0.1));
    });
    test('without one it is the limit less what is owed', () {
      expect(limitStatus(outstanding: 300, limit: 1000).available, 700);
    });
    test('without a set limit, owed plus available estimates it', () {
      final LimitStatus s = limitStatus(outstanding: 300, stated: 700);
      expect((s.limit, s.estimated), (1000, true));
    });
    test('knowing neither, it says nothing', () {
      final LimitStatus s = limitStatus(outstanding: 300);
      expect((s.available, s.limit, s.used), (null, null, null));
    });
    test('used stays between 0 and 1', () {
      expect(limitStatus(outstanding: 3000, limit: 1000).used, 1);
      expect(limitStatus(outstanding: -5, limit: 1000).used, 0);
    });
  });

  group('sharesLimit', () {
    LimitPoint p(int card, int at, int spent, int left) => LimitPoint(cardId: card, at: at, spentPaise: spent, availablePaise: left);
    test('one falling series across two cards', () {
      expect(sharesLimit(<LimitPoint>[p(1, 1, 1000, 90000), p(2, 2, 5000, 85000), p(1, 3, 100, 84900)]), isTrue);
    });
    test('within a rupee of rounding', () {
      expect(sharesLimit(<LimitPoint>[p(1, 1, 0, 90000), p(2, 2, 5000, 85100)]), isTrue);
      expect(sharesLimit(<LimitPoint>[p(1, 1, 0, 90000), p(2, 2, 5000, 85101)]), isFalse);
    });
    test('two separate limits do not', () {
      expect(sharesLimit(<LimitPoint>[p(1, 1, 1000, 90000), p(2, 2, 5000, 20000), p(1, 3, 1000, 89000), p(2, 4, 100, 19900)]), isFalse);
    });
    test('one card alone never does', () {
      expect(sharesLimit(<LimitPoint>[p(1, 1, 1000, 90000), p(1, 2, 1000, 89000)]), isFalse);
    });
  });
}
