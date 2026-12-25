import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/logos/logo_search.dart';

String answer(List<(String, String)> apps) => jsonEncode(<String, Object>{
      'results': <Object>[
        for (final (String n, String u) in apps) <String, Object>{'trackName': n, 'artworkUrl512': u, 'sellerName': 'x'},
      ],
    });

const String art = 'https://is1-ssl.mzstatic.com/image/thumb/a/512x512bb.jpg';

void main() {
  int now = 0;
  final List<Uri> asked = <Uri>[];
  int status = 200;
  String body = answer(<(String, String)>[('Taco Bell: Order Food', art)]);
  LogoSearch make() => LogoSearch(
        now: () => now,
        ask: (Uri u) async {
          asked.add(u);
          return (status, body);
        },
      );
  setUp(() {
    now = 0;
    asked.clear();
    status = 200;
    body = answer(<(String, String)>[('Taco Bell: Order Food', art)]);
  });

  test('sends the words and nothing else, and reads names and icons', () async {
    final List<FoundLogo> r = await make().find('  Taco   Bell ');
    expect(asked.single.host, 'itunes.apple.com');
    expect(asked.single.queryParameters, <String, String>{'term': 'taco bell', 'country': 'in', 'entity': 'software', 'limit': '12'});
    expect((r.single.name, r.single.url.toString()), ('Taco Bell', art.replaceFirst('512x512bb.jpg', '256x256bb.png')));
  });

  test('the same words again are not asked again, and empty ones never', () async {
    final LogoSearch s = make();
    await s.find('taco');
    await s.find('TACO ');
    expect(await s.find('  '), isEmpty);
    expect(asked, hasLength(1));
  });

  test('ten a minute, then says how long to wait', () async {
    final LogoSearch s = make();
    for (int i = 0; i < LogoSearch.perMinute; i++) {
      now = i * 1000;
      await s.find('shop $i');
    }
    now = 20000;
    await expectLater(s.find('one more'), throwsA(isA<TooManySearches>().having((TooManySearches e) => e.wait.inSeconds, 'wait', 40)));
    expect(asked, hasLength(LogoSearch.perMinute));
    expect(await s.find('shop 3'), isNotEmpty, reason: 'known answers are free');
    now = 60000;
    await s.find('one more');
    expect(asked, hasLength(LogoSearch.perMinute + 1));
  });

  test('when Apple refuses, it is left alone for five minutes', () async {
    final LogoSearch s = make();
    for (final int code in <int>[403, 429]) {
      status = code;
      final int before = asked.length;
      await expectLater(s.find('a$code'), throwsA(isA<TooManySearches>()));
      status = 200;
      now += 299000;
      await expectLater(s.find('b$code'), throwsA(isA<TooManySearches>()));
      expect(asked.length, before + 1);
      now += 1000;
      expect(await s.find('b$code'), isNotEmpty);
    }
  });

  test('offline or nonsense is a failure, not an empty result, and can be tried again', () async {
    final LogoSearch off = LogoSearch(now: () => now, ask: (Uri u) => throw const SocketException('x'));
    await expectLater(off.find('taco'), throwsA(isA<LogoSearchFailed>()));
    final LogoSearch s = make();
    body = '<html>';
    await expectLater(s.find('taco'), throwsA(isA<LogoSearchFailed>()));
    body = answer(<(String, String)>[('Taco Bell', art)]);
    expect(await s.find('taco'), hasLength(1));
  });

  test('only pictures from Apple are offered', () async {
    body = answer(<(String, String)>[
      ('A', 'http://is1-ssl.mzstatic.com/512x512bb.jpg'),
      ('B', 'https://evil.example/512x512bb.jpg'),
      ('C', 'https://mzstatic.com.evil.example/512x512bb.jpg'),
      ('D', art),
    ]);
    expect((await make().find('x')).map((FoundLogo f) => f.name), <String>['D']);
  });
}
