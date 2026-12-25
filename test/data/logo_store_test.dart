import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/logos/logo_store.dart';
import 'package:phoebe/domain/brands.dart';

const List<int> pngHead = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

void main() {
  late Directory tmp;
  late Directory dir;
  final Brand hdfc = bankBrand('HDFC Bank')!;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('phoebe_logos');
    dir = Directory('${tmp.path}/logos');
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  final List<int> png = <int>[...pngHead, 1, 2, 3];

  test('downloads once, then uses the copy on the phone, also after a restart', () async {
    final List<Uri> asked = <Uri>[];
    Future<List<int>?> fetch(Uri u) async {
      asked.add(u);
      return png;
    }

    final LogoStore s = LogoStore(dir, fetch: fetch);
    final List<File?> both = await Future.wait(<Future<File?>>[s.get(hdfc), s.get(hdfc)]);
    expect(both.first!.readAsBytesSync(), png);
    expect(both.last!.path, both.first!.path);
    await s.get(hdfc);
    await LogoStore(dir, fetch: fetch).get(hdfc);
    expect(asked, <Uri>[hdfc.logo]);
    expect(dir.listSync(), hasLength(1), reason: 'no temporary file left');
  });

  test('offline: null, not asked again in this run, asked again in the next', () async {
    int calls = 0;
    Future<List<int>?> down(Uri u) async {
      calls++;
      return null;
    }

    final LogoStore s = LogoStore(dir, fetch: down);
    expect(await s.get(hdfc), isNull);
    expect(await s.get(hdfc), isNull);
    expect(calls, 1);
    expect(await LogoStore(dir, fetch: (Uri u) async => png).get(hdfc), isNotNull);
  });

  test('a JPEG is a logo too: some shops only have one', () async {
    final List<int> jpeg = <int>[0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4, 5, 6];
    expect((await LogoStore(dir, fetch: (Uri u) async => jpeg).get(hdfc))!.readAsBytesSync(), jpeg);
  });

  test('an error page, nothing at all, or something huge is never kept', () async {
    for (final List<int> bad in <List<int>>[
      '<html>'.codeUnits,
      <int>[],
      <int>[...pngHead, ...List<int>.filled(LogoStore.maxBytes, 0)],
    ]) {
      expect(await LogoStore(dir, fetch: (Uri u) async => bad).get(hdfc), isNull);
      expect(dir.existsSync() ? dir.listSync() : <FileSystemEntity>[], isEmpty);
    }
    expect(await LogoStore(dir, fetch: (Uri u) => throw const SocketException('x')).get(hdfc), isNull);
  });

  test('clear forgets everything, a download under way included', () async {
    final Completer<List<int>?> slow = Completer<List<int>?>();
    final LogoStore s = LogoStore(dir, fetch: (Uri u) => slow.future);
    final Future<File?> got = s.get(hdfc);
    await s.clear();
    slow.complete(png);
    expect(await got, isNull);
    expect(dir.existsSync() ? dir.listSync() : <FileSystemEntity>[], isEmpty);
  });
}
