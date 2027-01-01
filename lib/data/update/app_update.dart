import 'dart:async';
import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import '../../domain/time.dart';
import '../repositories/settings_repository.dart';

/// Phoebe's own releases on Ghost. Nothing about the user is sent: only these
/// addresses are asked for.
const String _releases = 'https://api.ghost.procrastinator.fyi/api/v3/repos/phantomknight287/phoebe/releases';
const String _sumsFile = 'SHA256SUMS.txt';

/// The APK variant that is running, as release files name it. An update must
/// be the same one: another has other libraries and version codes.
String? runningVariant([Abi? abi]) => switch (abi ?? Abi.current()) {
      Abi.androidArm64 => 'arm64-v8a',
      Abi.androidArm => 'armeabi-v7a',
      Abi.androidX64 => 'x86_64',
      _ => null,
    };

/// `0.1.10` or `v0.1.10` as numbers; null for anything else.
List<int>? parseVersion(String s) {
  final RegExpMatch? m = RegExp(r'^v?(\d{1,6})\.(\d{1,6})\.(\d{1,6})$').firstMatch(s.trim());
  return m == null ? null : <int>[for (int i = 1; i <= 3; i++) int.parse(m.group(i)!)];
}

bool isNewer(String candidate, String than) {
  final List<int>? a = parseVersion(candidate), b = parseVersion(than);
  if (a == null || b == null) return false;
  for (int i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}

/// A release, with the one file this phone needs.
class AppRelease {
  const AppRelease({required this.version, required this.file, required this.apk, required this.sums, required this.bytes, this.notes = ''});
  final String version;
  final String file;
  final Uri apk;
  final Uri sums;
  final int bytes;

  /// What changed, as written on the release, in Markdown.
  final String notes;

  String toJson() => jsonEncode(<String, Object>{
        'version': version, 'file': file, 'apk': '$apk', 'sums': '$sums', 'bytes': bytes, 'notes': notes, //
      });

  static AppRelease? fromJson(String s) {
    try {
      final Map<String, dynamic> j = jsonDecode(s) as Map<String, dynamic>;
      return AppRelease(
        version: j['version'] as String,
        file: j['file'] as String,
        apk: Uri.parse(j['apk'] as String),
        sums: Uri.parse(j['sums'] as String),
        bytes: j['bytes'] as int,
        notes: (j['notes'] as String?) ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  /// Reads Ghost's answer. Null unless it is a finished release with a file
  /// for [variant] and the checksums, all from this repository.
  static AppRelease? fromApi(String body, String variant) {
    try {
      final Map<String, dynamic> j = jsonDecode(body) as Map<String, dynamic>;
      if (j['draft'] == true || j['prerelease'] == true) return null;
      final List<int>? v = parseVersion(j['tag_name'] as String);
      if (v == null) return null;
      final String version = v.join('.');
      final String file = 'phoebe-$version-$variant.apk';
      (Uri, int)? asset(String name) {
        for (final Map<String, dynamic> a in (j['assets'] as List<dynamic>).cast<Map<String, dynamic>>()) {
          final String url = a['url'] as String;
          if (a['name'] == name && url.startsWith('$_releases/assets/')) return (Uri.parse(url), a['size'] as int);
        }
        return null;
      }

      final (Uri, int)? apk = asset(file), sums = asset(_sumsFile);
      if (apk == null || sums == null) return null;
      return AppRelease(version: version, file: file, apk: apk.$1, sums: sums.$1, bytes: apk.$2, notes: whatChanged((j['body'] as String?) ?? ''));
    } catch (_) {
      return null;
    }
  }
}

/// The part of a release's text about what changed. From "Which file?" on, it
/// is about installing by hand, which the app does itself.
String whatChanged(String body) => body.split(RegExp(r'^\W*Which file\?', multiLine: true)).first.trim();

/// The checksum of [file] in a `sha256sum` listing.
String? checksumFor(String listing, String file) {
  for (final String line in const LineSplitter().convert(listing)) {
    final RegExpMatch? m = RegExp(r'^([0-9a-fA-F]{64}) [ *](.+)$').firstMatch(line.trim());
    if (m != null && m.group(2) == file) return m.group(1)!.toLowerCase();
  }
  return null;
}

/// What the phone side does (`update/Updater.kt`).
abstract class AppInstaller {
  Future<String> version();

  /// Downloads in the background, also while the app is closed, and gives the
  /// file's path. One already here or under way is not started again.
  Future<String> download(Uri url, String file, void Function(int bytes) onBytes);

  /// Forgets any download and its file.
  Future<void> discard();

  /// Checks the file, then opens Android's own question. True once installed,
  /// false if the user said no; throws [UpdateException] otherwise.
  Future<bool> install(String path, String sha256);
}

/// Worded for the user.
class UpdateException implements Exception {
  const UpdateException(this.message);
  final String message;
  @override
  String toString() => message;
}

typedef FetchText = Future<String> Function(Uri url, {bool file});

class AppUpdates {
  AppUpdates({
    required this.settings,
    required this.installer,
    this.text = fetchText,
    String? variant,
    int Function()? now,
  })  : variant = variant ?? runningVariant(),
        _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SettingsRepository settings;
  final AppInstaller installer;
  final FetchText text;
  final String? variant;
  final int Function() _now;

  static const String checkedKey = 'update_checked_at';
  static const String foundKey = 'update_found';

  Future<AppRelease?>? _checking;

  /// The release to offer, if any. Asks Ghost at most once a day, however
  /// often the app opens; in between it is what was found then.
  Future<AppRelease?> check() => _checking ??= _check().whenComplete(() => _checking = null);

  Future<AppRelease?> _check() async {
    final String? mine = variant;
    if (mine == null) return null;
    final int today = istStartOfDay(_now());
    final int? last = int.tryParse(await settings.get(checkedKey) ?? '');
    if (last == null || istStartOfDay(last) != today) {
      // Before asking, so a failure is not tried again on every opening.
      await settings.set(checkedKey, '${_now()}');
      try {
        final AppRelease? r = AppRelease.fromApi(await text(Uri.parse('$_releases/latest')), mine);
        if (r != null) await settings.set(foundKey, r.toJson());
      } on Exception {
        // Offline: tomorrow will do.
      }
    }
    final AppRelease? found = AppRelease.fromJson(await settings.get(foundKey) ?? '');
    if (found == null) return null;
    if (isNewer(found.version, await installer.version())) return found;
    // Installed by now: its file is of no more use.
    await settings.remove(foundKey);
    await installer.discard();
    return null;
  }

  /// Downloads [r] unless it is already here, and has Android install it.
  Future<bool> install(AppRelease r, {required void Function(double done) onProgress, required void Function() onReady}) async {
    final String? sum;
    final String path;
    try {
      sum = checksumFor(await text(r.sums, file: true), r.file);
      if (sum == null) throw const UpdateException("Couldn't check that this update is safe, so it wasn't installed.");
      path = await installer.download(r.apk, r.file, (int n) => onProgress(r.bytes <= 0 ? 0 : (n / r.bytes).clamp(0.0, 1.0)));
    } on UpdateException {
      rethrow;
    } on Exception {
      throw const UpdateException("Couldn't download the update. Check your internet and try again.");
    }
    onReady();
    try {
      return await installer.install(path, sum);
    } on UpdateException {
      // Whatever was wrong with it, start from a fresh copy next time.
      await installer.discard();
      rethrow;
    }
  }
}

/// A short text. With [file], a release's file: Ghost gives its details, not
/// the file itself, unless asked like this.
Future<String> fetchText(Uri url, {bool file = false}) async {
  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 8)
    ..userAgent = 'Phoebe';
  try {
    final HttpClientRequest q = await client.getUrl(url);
    q.headers.set(HttpHeaders.acceptHeader, file ? 'application/octet-stream' : 'application/json');
    final HttpClientResponse r = await q.close().timeout(const Duration(seconds: 15));
    if (r.statusCode != HttpStatus.ok) throw HttpException('${r.statusCode}');
    final List<int> out = <int>[];
    await for (final List<int> chunk in r.timeout(const Duration(seconds: 15))) {
      out.addAll(chunk);
      if (out.length > 1 << 20) throw const HttpException('too long');
    }
    return utf8.decode(out);
  } finally {
    client.close(force: true);
  }
}
