import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/credit/limits.dart';

void main() {
  const int day = 24 * 60 * 60 * 1000;
  CardMove spend(int d, int paise, {int? left}) => CardMove(at: d * day, paise: paise, isDebit: true, availablePaise: left);
  CardMove pay(int d, int paise, {int? left}) => CardMove(at: d * day, paise: paise, isDebit: false, availablePaise: left);
  OwedMark bill(int d, int paise) => OwedMark(at: d * day, paise: paise, byUser: false);
  OwedMark told(int d, int paise) => OwedMark(at: d * day, paise: paise, byUser: true);
  (int?, int?, int?) of(CardStanding s) => (s.owed, s.left, s.limit);

  group('cardStanding', () {
    test('the real Pixel card: years of missed messages do not matter after a bill', () {
      final CardStanding s = cardStanding(
        limit: 1000000,
        moves: <CardMove>[pay(1, 9999999), spend(2, 298507), spend(9, 129145), pay(15, 450145)],
        marks: <OwedMark>[bill(3, 111), bill(8, 450145)],
        handKept: -8888,
      );
      expect(of(s), (129145, 870855, 1000000));
    });
    test('the available limit is exact, so it beats a bill from the same days', () {
      final List<CardMove> moves = <CardMove>[spend(10, 5000, left: 90000), spend(12, 1000)];
      expect(of(cardStanding(limit: 100000, moves: moves, marks: <OwedMark>[bill(11, 7000)])), (11000, 89000, 100000));
      expect(cardStanding(limit: 100000, moves: moves, marks: <OwedMark>[bill(20, 7000)]).owed, 7000);
    });
    test('what the user says counts from that moment', () {
      final List<CardMove> moves = <CardMove>[spend(10, 5000, left: 90000), spend(12, 1000)];
      expect(cardStanding(limit: 100000, moves: moves, marks: <OwedMark>[told(11, 7000)]).owed, 8000);
    });
    test('owed and left always add up to the limit, and neither is below zero', () {
      expect(of(cardStanding(limit: 1000, moves: <CardMove>[pay(2, 500)], marks: <OwedMark>[bill(1, 100)])), (0, 1000, 1000));
      expect(of(cardStanding(limit: 1000, moves: <CardMove>[spend(2, 5000)], marks: <OwedMark>[bill(1, 100)])), (5100, 0, 1000));
    });
    test('a limit the bank contradicts is not used', () {
      expect(of(cardStanding(limit: 1000, moves: <CardMove>[pay(1, 5, left: 1500), spend(2, 100)])), (null, 1400, null));
    });
    test('nothing reliable: no number', () {
      expect(of(cardStanding(limit: 1000, moves: <CardMove>[spend(1, 5)])), (null, null, 1000));
      expect(of(cardStanding(limit: 1000, moves: <CardMove>[spend(1, 5)], handKept: 5)), (5, 995, 1000));
    });
  });

  group('provenLimit', () {
    (int, int)? of(List<CardMove> m, [List<OwedMark> b = const <OwedMark>[]]) {
      final ProvenLimit? p = provenLimit(m, b);
      return p == null ? null : (p.paise, p.at ~/ day);
    }

    test('a payment that clears the card shows all of it', () {
      expect(of(<CardMove>[pay(1, 1101079, left: 2000000)]), (2000000, 1));
    });
    test('the real 3453: raised by exactly 10,000 between two payments', () {
      expect(
          of(<CardMove>[
            pay(1, 1101079, left: 2000000),
            spend(2, 1000000),
            pay(3, 987495, left: 1987495),
            spend(4, 1543945),
            pay(5, 861600, left: 2305150),
          ]),
          (3000000, 5));
    });
    test('the real Axis limit: bill and available limit add up', () {
      expect(of(<CardMove>[spend(13, 159800, left: 5369035)], <OwedMark>[bill(16, 3230965)]), (8600000, 16));
    });
    test('figures that do not come out at whole thousands prove nothing', () {
      expect(of(<CardMove>[spend(1, 159800, left: 5369035)], <OwedMark>[bill(2, 3230966)]), null);
      expect(of(<CardMove>[pay(1, 100, left: 1999967)]), null);
      expect(of(<CardMove>[spend(1, 100, left: 2000000)]), null, reason: 'a spend leaves round amounts by chance');
    });
    test('contradicted without an explanation, it is forgotten', () {
      expect(of(<CardMove>[pay(1, 5, left: 2000000), pay(2, 5, left: 2305150)]), null);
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
