import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/repositories/settings_repository.dart';
import 'package:phoebe/data/update/app_update.dart';
import 'package:phoebe/domain/time.dart';
import 'package:phoebe/platform/app_installer.dart';

const String _base = 'https://api.ghost.procrastinator.fyi/api/v3/repos/phantomknight287/phoebe/releases';

String release(String version, {List<String> variants = const <String>['arm64-v8a', 'armeabi-v7a', 'x86_64'], bool draft = false, bool pre = false, String base = _base, bool sums = true}) =>
    jsonEncode(<String, Object>{
      'tag_name': 'v$version',
      'draft': draft,
      'prerelease': pre,
      'assets': <Object>[
        for (final (int i, String v) in variants.indexed) <String, Object>{'name': 'phoebe-$version-$v.apk', 'url': '$base/assets/$i', 'size': 4},
        if (sums) <String, Object>{'name': 'SHA256SUMS.txt', 'url': '$base/assets/9', 'size': 1},
      ],
    });

final Uri _nowhere = Uri.parse('https://nowhere.invalid/a');

class FakeInstaller implements AppInstaller {
  String now = '0.1.4';
  Object? fails;
  final List<(String, String)> installed = <(String, String)>[];
  @override
  Future<String> version() async => now;
  int downloads = 0, discarded = 0;
  Object? noDownload;
  @override
  Future<String> download(Uri url, String file, void Function(int bytes) onBytes) async {
    if (noDownload != null) throw noDownload!;
    downloads++;
    onBytes(2);
    onBytes(4);
    return '/here/$file';
  }

  @override
  Future<void> discard() async => discarded++;
  @override
  Future<bool> install(String path, String sha256) async {
    installed.add((path, sha256));
    if (fails != null) throw fails!;
    return true;
  }
}

void main() {
  test('versions compare as numbers', () {
    expect(isNewer('0.1.10', '0.1.9'), isTrue);
    expect(isNewer('v1.0.0', '0.9.9'), isTrue);
    expect(isNewer('0.1.4', '0.1.4'), isFalse);
    expect(isNewer('0.1.3', '0.1.4'), isFalse);
    expect(isNewer('nightly', '0.1.4'), isFalse);
  });

  test('the file is the one for the running variant, or none', () {
    expect(runningVariant(Abi.androidArm64), 'arm64-v8a');
    expect(runningVariant(Abi.androidArm), 'armeabi-v7a');
    expect(runningVariant(Abi.androidX64), 'x86_64');
    expect(runningVariant(Abi.macosArm64), isNull);
    expect(AppRelease.fromApi(release('0.1.5'), 'armeabi-v7a')!.file, 'phoebe-0.1.5-armeabi-v7a.apk');
    expect(AppRelease.fromApi(release('0.1.5', variants: <String>['x86_64']), 'arm64-v8a'), isNull);
  });

  test('the notes are what changed, without how to install by hand', () {
    expect(whatChanged('**Cards work.** More.\n\n**Which file?** `arm64-v8a`.\n\nSigning...'), '**Cards work.** More.');
    expect(whatChanged('Just this.'), 'Just this.');
    final AppRelease r = AppRelease.fromApi(release('0.1.5').replaceFirst('{', '{"body":"New things",'), 'arm64-v8a')!;
    expect(AppRelease.fromJson(r.toJson())!.notes, 'New things');
  });

  test('drafts, previews, other places and missing checksums are not offered', () {
    expect(AppRelease.fromApi(release('0.1.5', draft: true), 'arm64-v8a'), isNull);
    expect(AppRelease.fromApi(release('0.1.5', pre: true), 'arm64-v8a'), isNull);
    expect(AppRelease.fromApi(release('0.1.5', base: 'https://elsewhere.example/releases'), 'arm64-v8a'), isNull);
    expect(AppRelease.fromApi(release('0.1.5', sums: false), 'arm64-v8a'), isNull);
    expect(AppRelease.fromApi('<html>', 'arm64-v8a'), isNull);
  });

  group('updates', () {
    late PhoebeDatabase db;
    late FakeInstaller phone;
    late AppUpdates updates;
    late int now;
    late int asked;
    late String answer;
    final String sum = 'ab' * 32;

    setUp(() {
      db = PhoebeDatabase(NativeDatabase.memory());
      phone = FakeInstaller();
      now = fromIst(2027, 1, 1, 9);
      asked = 0;
      answer = release('0.1.5');
      updates = AppUpdates(
        settings: SettingsRepository(db),
        installer: phone,
        variant: 'arm64-v8a',
        now: () => now,
        text: (Uri url, {bool file = false}) async {
          if (file) return '$sum  phoebe-0.1.5-arm64-v8a.apk\n${'cd' * 32}  phoebe-0.1.5-x86_64.apk\n';
          asked++;
          if (answer.isEmpty) throw const SocketException('offline');
          return answer;
        },
      );
    });
    tearDown(() => db.close());

    test('Ghost is asked once a day, and the offer stays in between', () async {
      expect((await Future.wait(<Future<AppRelease?>>[updates.check(), updates.check()])).map((AppRelease? r) => r?.version), <String>['0.1.5', '0.1.5']);
      now = fromIst(2027, 1, 1, 23);
      expect((await updates.check())?.version, '0.1.5');
      expect(asked, 1);
      now = fromIst(2027, 1, 2);
      await updates.check();
      expect(asked, 2);
    });

    test('offline counts as the day\'s check', () async {
      answer = '';
      expect(await updates.check(), isNull);
      expect(await updates.check(), isNull);
      expect(asked, 1);
    });

    test('hands Android the right file and its checksum, and tidies up once updated', () async {
      final AppRelease r = (await updates.check())!;
      final List<double> progress = <double>[];
      await updates.install(r, onProgress: progress.add, onReady: () {});
      expect(progress, <double>[0.5, 1]);
      expect(phone.installed.single, ('/here/phoebe-0.1.5-arm64-v8a.apk', sum));
      expect(phone.discarded, 0, reason: 'if the user said no, the file is still good');

      phone.now = '0.1.5';
      expect(await updates.check(), isNull);
      expect(phone.discarded, 1);
    });

    test('a failed download installs nothing; a refused file is thrown away', () async {
      final AppRelease r = (await updates.check())!;
      phone.noDownload = const UpdateException('no');
      await expectLater(updates.install(r, onProgress: (_) {}, onReady: () {}), throwsA(isA<UpdateException>()));
      expect(phone.installed, isEmpty);
      phone
        ..noDownload = null
        ..fails = const UpdateException('bad');
      await expectLater(updates.install(r, onProgress: (_) {}, onReady: () {}), throwsA(isA<UpdateException>()));
      expect(phone.discarded, 1);
    });

    test('a release without a checksum for the file is not downloaded', () async {
      final AppRelease r = AppRelease(version: '0.1.6', file: 'phoebe-0.1.6-arm64-v8a.apk', apk: _nowhere, sums: _nowhere, bytes: 4);
      await expectLater(updates.install(r, onProgress: (_) {}, onReady: () {}), throwsA(isA<UpdateException>()));
      expect(phone.downloads, 0);
    });
  });

  test('the download is watched until Android has it, or says why not', () async {
    const MethodChannel channel = MethodChannel('fyi.procrastinator.phoebe/update');
    final List<Map<String, Object?>> says = <Map<String, Object?>>[
      <String, Object?>{'bytes': 1},
      <String, Object?>{'bytes': 4, 'path': '/a.apk'},
      <String, Object?>{'bytes': 1, 'error': 'No room.'},
    ];
    final TestDefaultBinaryMessenger m = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    m.setMockMethodCallHandler(channel, (MethodCall c) async => c.method == 'download' ? 7 : says.removeAt(0));
    addTearDown(() => m.setMockMethodCallHandler(channel, null));
    final List<int> seen = <int>[];
    expect(await const AndroidInstaller().download(_nowhere, 'a.apk', seen.add), '/a.apk');
    expect(seen, <int>[1, 4]);
    await expectLater(const AndroidInstaller().download(_nowhere, 'a.apk', seen.add),
        throwsA(isA<UpdateException>().having((UpdateException e) => e.message, 'message', 'No room.')));
  });

  test('files are asked for as files, and an error page is an error', () async {
    final HttpOverrides? blocked = HttpOverrides.current;
    HttpOverrides.global = null; // Only this computer is asked.
    addTearDown(() => HttpOverrides.global = blocked);
    final HttpServer server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((HttpRequest q) {
      if (q.uri.path == '/limited') q.response.statusCode = 429;
      q.response.write(q.headers.value('accept'));
      q.response.close();
    });
    final Uri at = Uri.parse('http://127.0.0.1:${server.port}/');
    expect(await fetchText(at, file: true), 'application/octet-stream');
    expect(await fetchText(at), 'application/json');
    await expectLater(fetchText(at.resolve('limited')), throwsA(isA<HttpException>()));
  });
}
