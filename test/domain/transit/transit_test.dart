import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/domain/transit/one_pune.dart';
import 'package:phoebe/domain/transit/recharge_fee.dart';

import '../../helpers/one_pune.dart';

void main() {
  group('readOnePune', () {
    test('a real record is read field by field', () {
      // As the card gave it, station codes blanked.
      const String real = '11313233343536373800500000000022500000000000002612240040FF01310000060A1B640100000334F7015E0002000000000A'
          '1B6401000003351C020100E1006610000A1B640100000331E800B700E1007420000A'
          '1B64010000032EF9002600E1008230000A1B64010000032C4800AA00E1009040000000000000000000';
      final List<Ride> rides = readOnePune(<String>[real])!;
      expect(rides.map((Ride x) => (x.at, x.farePaise, x.leftPaise)), <Object>[
        (fromIst(2026, 12, 23, 9, 44), 2250, 23080),
        (fromIst(2026, 12, 23, 21, 13), 2250, 20830),
        (fromIst(2026, 12, 24, 9, 44), 2250, 18580),
        (fromIst(2026, 12, 24, 23, 24), 2250, 16330),
      ]);
    });
    test('all nine rides of the real card', () {
      final List<Ride> rides = readOnePune(realLog())!;
      expect(rides, hasLength(9));
      expect((rides.first.at, rides.first.leftPaise), (fromIst(2026, 12, 18, 21, 13), 34330));
      expect(loadedBetween(rides), 0);
    });
    test('the records a recharge leaves are passed over', () {
      final List<Ride> rides = readOnePune(rechargedLog())!;
      expect(rides.map((Ride x) => x.leftPaise), <int>[16330, 14080, 11830, 9580, 105910, 103660, 101410]);
      expect((rides.first.at, rides.last.at), (fromIst(2026, 12, 24, 23, 24), fromIst(2026, 12, 30, 21, 33)));
      expect(loadedBetween(rides), 98580);
    });
    test('a record like those but with anything in it still refuses the card', () {
      List<String> changed(int i, String from, String to) =>
          rechargedLog()..[i] = rechargedLog()[i].replaceFirst(from, to);
      expect(readOnePune(changed(7, '${'0' * 24}261229', '${'0' * 8}2250${'0' * 12}261229')), null, reason: 'an amount');
      expect(readOnePune(changed(7, 'FFFF', 'FF1F')), null, reason: 'something written in it');
      expect(readOnePune(changed(7, '010000', '210000')), null, reason: 'another kind');
    });
    test('anything that does not fit refuses the whole card', () {
      expect(readOnePune(<String>['1234']), null);
      expect(readOnePune(realLog()..[0] = realLog()[0].replaceAll('1B6401', '1B6402')), null, reason: 'another city');
      expect(readOnePune(realLog()..[0] = realLog()[0].replaceFirst('261224', '261225')), null, reason: 'dates disagree');
      expect(readOnePune(logOf(<(int, int, int)>[(210000, 2250, 50000), (210600, 2250, 40000)], realDate)), null, reason: 'money vanished');
    });
    test('a new card has no rides', () => expect(readOnePune(const <String>[]), isEmpty));
  });

  group('newsSince', () {
    Ride r(int at, int left) => Ride(at: at, farePaise: 2250, leftPaise: left);
    (int, int, int) of(CardNews n) => (n.rides.length, n.earlierPaise, n.loadedPaise);
    test('nothing new', () => expect(of(newsSince(<Ride>[r(5, 10000)], lastAt: 5, leftPaise: 10000, waitingPaise: 0)), (0, 0, 0)));
    test('the known ride is still there: exact', () {
      expect(of(newsSince(<Ride>[r(5, 10000), r(6, 7750)], lastAt: 5, leftPaise: 10000, waitingPaise: 0)), (1, 0, 0));
      expect(of(newsSince(<Ride>[r(5, 10000), r(6, 57750)], lastAt: 5, leftPaise: 10000, waitingPaise: 0)), (1, 0, 50000));
    });
    test('weeks later: the balance says what is missing', () {
      expect(of(newsSince(<Ride>[r(90, 1000)], lastAt: 5, leftPaise: 16750, waitingPaise: 0)), (1, 13500, 0));
    });
    test('weeks later with a recharge that was waiting', () {
      expect(of(newsSince(<Ride>[r(90, 40000)], lastAt: 5, leftPaise: 10000, waitingPaise: 50000)), (1, 17750, 50000));
    });
    test('more on the card than anyone paid for', () {
      expect(of(newsSince(<Ride>[r(90, 40000)], lastAt: 5, leftPaise: 10000, waitingPaise: 0)), (1, 0, 32250));
    });
  });

  test('older rides are split over months by working days, to the paisa', () {
    // 28 Nov 2026 is a Saturday: one working day in November, 13 in December.
    final List<(int, int)> s = spreadOverMonths(63420, from: fromIst(2026, 11, 28), to: fromIst(2026, 12, 18, 21));
    expect(s.map(((int, int) x) => MonthRange.containing(x.$1).month), <int>[11, 12]);
    expect(s[0].$2 + s[1].$2, 63420);
    expect(s[0].$2, 63420 ~/ 14);
    expect(spreadOverMonths(100, from: 5, to: 6), hasLength(1));
    expect(spreadOverMonths(0, from: 5, to: 6), isEmpty);
  });

  group('RechargeFee', () {
    const RechargeFee f = RechargeFee.onePune;
    test('a percentage below, a fixed amount above', () {
      expect((f.on(50000), f.on(66000), f.on(67000), f.on(200000)), (1062, 1402, 1416, 1416));
    });
    test('the recharge inside a payment', () {
      expect(f.split(51062, toTheCard: false), (load: 50000, fee: 1062));
      expect(f.split(101416, toTheCard: false), (load: 100000, fee: 1416));
      expect(f.split(100000, toTheCard: true), (load: 100000, fee: 0));
      expect(f.split(100000, toTheCard: false), null);
      expect(f.split(5900, toTheCard: true), null, reason: 'the price of the card itself');
    });
    test('a fee taken out of the recharge, as the card showed on 2026-12-29', () {
      expect(f.inside(100000), 1420);
      expect((f.forLoad(98580), f.forLoad(50000), f.forLoad(12345)), (1420, 1062, f.on(12345)));
    });
    test('every recharge is found again', () {
      for (int l = 5000; l <= 1000000; l += 1000) {
        expect(f.split(l + f.on(l), toTheCard: false)?.load, l);
      }
    });
  });
}
