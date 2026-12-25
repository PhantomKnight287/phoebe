import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../domain/time.dart';

/// Rupees for one unit of a currency on a day, in paise; null if unknown.
typedef MarketRate = Future<int?> Function(String currency, int atMs);

/// European Central Bank rates, free and without a key. Only a currency code
/// and a date leave the phone: never an amount, a payee or an account.
Uri rateUrl(String currency, int atMs) {
  final DateTime d = istWall(atMs);
  String two(int n) => n.toString().padLeft(2, '0');
  return Uri.https('api.frankfurter.dev', '/v1/${d.year}-${two(d.month)}-${two(d.day)}',
      <String, String>{'base': currency, 'symbols': 'INR'});
}

int? paisePerUnit(String json) {
  try {
    final Object? inr = ((jsonDecode(json) as Map<String, dynamic>)['rates'] as Map<String, dynamic>)['INR'];
    return inr is num && inr > 0 ? (inr * 100).round() : null;
  } catch (_) {
    return null;
  }
}

/// Null when offline or the service has no such rate.
Future<int?> fetchMarketRate(String currency, int atMs) async {
  final HttpClient client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final HttpClientRequest q = await client.getUrl(rateUrl(currency, atMs));
    final HttpClientResponse r = await q.close().timeout(const Duration(seconds: 8));
    if (r.statusCode != HttpStatus.ok) return null;
    return paisePerUnit(await r.transform(utf8.decoder).join().timeout(const Duration(seconds: 8)));
  } on Exception {
    return null;
  } finally {
    client.close(force: true);
  }
}
