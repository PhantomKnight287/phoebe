import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'logo_store.dart';

/// An app icon that may be the logo the user is after.
class FoundLogo {
  const FoundLogo(this.name, this.url);
  final String name;
  final Uri url;
}

/// Asked too often. Try again after [wait].
class TooManySearches implements Exception {
  const TooManySearches(this.wait);
  final Duration wait;
}

/// No network, or no answer that makes sense.
class LogoSearchFailed implements Exception {
  const LogoSearchFailed();
}

/// Finds logos by name among App Store icons (Apple's public search, no key).
/// Runs only when the user presses search, and sends only the words they
/// typed: never a payee, an amount or an account.
class LogoSearch {
  LogoSearch({int Function()? now, this.ask = _ask, this.download = fetchLogo})
      : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final int Function() _now;
  final Future<(int status, String body)> Function(Uri url) ask;
  final LogoFetch download;

  /// Apple allows about 20, for everyone behind the same connection.
  static const int perMinute = 10;
  static const int _minute = 60 * 1000;

  /// How long to stay away once Apple refuses.
  static const int _backOff = 5 * _minute;

  final List<int> _asked = <int>[];
  int _blockedUntil = 0;
  final Map<String, List<FoundLogo>> _known = <String, List<FoundLogo>>{};

  /// Throws [TooManySearches] or [LogoSearchFailed]. An empty list means
  /// there is nothing by that name.
  Future<List<FoundLogo>> find(String words) async {
    final String q = words.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    if (q.isEmpty) return const <FoundLogo>[];
    if (_known[q] case final List<FoundLogo> known) return known;

    final int now = _now();
    if (now < _blockedUntil) throw TooManySearches(Duration(milliseconds: _blockedUntil - now));
    _asked.removeWhere((int t) => t <= now - _minute);
    if (_asked.length >= perMinute) throw TooManySearches(Duration(milliseconds: _asked.first + _minute - now));
    _asked.add(now);

    final int status;
    final List<FoundLogo> found;
    try {
      final (int s, String body) = await ask(Uri.https('itunes.apple.com', '/search',
          <String, String>{'term': q, 'country': 'in', 'entity': 'software', 'limit': '12'}));
      status = s;
      found = status == HttpStatus.ok ? _read(body) : const <FoundLogo>[];
    } catch (_) {
      throw const LogoSearchFailed();
    }
    if (status == HttpStatus.forbidden || status == HttpStatus.tooManyRequests) {
      _blockedUntil = _now() + _backOff;
      throw const TooManySearches(Duration(milliseconds: _backOff));
    }
    if (status != HttpStatus.ok) throw const LogoSearchFailed();
    return _known[q] = found;
  }

  static List<FoundLogo> _read(String body) {
    final List<dynamic> all = (jsonDecode(body) as Map<String, dynamic>)['results'] as List<dynamic>;
    final List<FoundLogo> out = <FoundLogo>[];
    for (final Map<String, dynamic> r in all.whereType<Map<String, dynamic>>()) {
      final Object? name = r['trackName'], art = r['artworkUrl512'];
      if (name is! String || art is! String) continue;
      final Uri? url = Uri.tryParse(art.replaceFirst(RegExp(r'\d+x\d+bb\.\w+$'), '256x256bb.png'));
      if (url == null || url.scheme != 'https' || !url.host.endsWith('.mzstatic.com')) continue;
      // "Taco Bell: Order Food" is Taco Bell.
      out.add(FoundLogo(name.split(RegExp(r'\s*[:|–—]\s*|\s+-\s+')).first.trim(), url));
    }
    return out;
  }
}

Future<(int, String)> _ask(Uri url) async {
  final HttpClient client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final HttpClientResponse r = await (await client.getUrl(url)).close().timeout(const Duration(seconds: 10));
    return (r.statusCode, await r.transform(utf8.decoder).join().timeout(const Duration(seconds: 10)));
  } finally {
    client.close(force: true);
  }
}
