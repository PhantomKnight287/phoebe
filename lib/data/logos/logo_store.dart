import 'dart:async';
import 'dart:io';

import '../../domain/brands.dart';

typedef LogoFetch = Future<List<int>?> Function(Uri url);

/// Brand logos, each downloaded the first time it is needed and kept. A
/// request is one of the fixed addresses in `brands.dart` and nothing else.
class LogoStore {
  LogoStore(this._dir, {this.fetch = fetchLogo});
  final Directory _dir;
  final LogoFetch fetch;

  static const int maxBytes = 200 * 1024;

  /// How a PNG and a JPEG begin.
  static const List<List<int>> _images = <List<int>>[
    <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
    <int>[0xFF, 0xD8, 0xFF],
  ];

  /// Answers of this run. A failure stays here too, so a phone without a
  /// network is not asked for the same logo on every screen.
  final Map<String, Future<File?>> _known = <String, Future<File?>>{};
  int _cleared = 0;

  /// The logo's file, or null when it could not be had.
  Future<File?> get(Brand b) => _known.putIfAbsent(b.id, () => _load(b));

  Future<File?> _load(Brand b) async {
    final int run = _cleared;
    try {
      final File file = File('${_dir.path}/${b.id}.png');
      if (await file.exists()) return file;
      final List<int>? bytes = await fetch(b.logo);
      if (bytes == null || run != _cleared || !_isLogo(bytes)) return null;
      await _dir.create(recursive: true);
      // Renamed into place, so a half-written file is never taken for a logo.
      final File part = File('${file.path}.part');
      await part.writeAsBytes(bytes, flush: true);
      if (run != _cleared) return null;
      return await part.rename(file.path);
    } on Exception {
      return null;
    }
  }

  static bool _isLogo(List<int> bytes) =>
      bytes.length <= maxBytes &&
      _images.any((List<int> head) =>
          bytes.length > head.length && <int>[for (int i = 0; i < head.length; i++) i].every((int i) => bytes[i] == head[i]));

  /// Deletes every logo: which ones are here says where the user shops.
  Future<void> clear() async {
    _cleared++;
    _known.clear();
    if (await _dir.exists()) await _dir.delete(recursive: true);
  }
}

/// Null when offline, or the address has no logo.
Future<List<int>?> fetchLogo(Uri url) async {
  final HttpClient client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final HttpClientRequest q = await client.getUrl(url);
    final HttpClientResponse r = await q.close().timeout(const Duration(seconds: 8));
    if (r.statusCode != HttpStatus.ok) return null;
    final List<int> out = <int>[];
    await for (final List<int> chunk in r.timeout(const Duration(seconds: 8))) {
      out.addAll(chunk);
      if (out.length > LogoStore.maxBytes) return null;
    }
    return out;
  } on Exception {
    return null;
  } finally {
    client.close(force: true);
  }
}
