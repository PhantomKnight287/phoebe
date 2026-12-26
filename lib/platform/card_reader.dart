import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/brands.dart';

/// A card held to the phone. The full number never gets here: Kotlin
/// (`nfc/EmvCard.kt`) keeps only the last 4 digits.
class ReadCard {
  const ReadCard({this.last4, this.network, this.type, this.log = const <String>[], this.error});

  /// Null when it could not be read; [error] then says why.
  final String? last4;
  final CardNetwork? network;

  /// `credit`, `debit` or `prepaid`; null if the chip does not say.
  final String? type;

  /// A RuPay card's log of past payments, see `readOnePune`.
  final List<String> log;

  /// `moved`, `not_a_card`, `failed` or null.
  final String? error;
}

enum NfcState { ready, off, none }

/// Reads cards while the app is open. While it does, the phone cannot be
/// used to pay from this app's screen, which it never is.
class CardReader {
  static const MethodChannel _channel = MethodChannel('fyi.procrastinator.phoebe/nfc');
  final StreamController<ReadCard> _taps = StreamController<ReadCard>.broadcast();
  Stream<ReadCard> get taps => _taps.stream;

  Future<NfcState> start() async {
    _channel.setMethodCallHandler((MethodCall c) async {
      if (c.method != 'card') return;
      final Map<String, String?> m = (c.arguments as Map<Object?, Object?>).cast<String, String?>();
      _taps.add(ReadCard(
        last4: m['last4'],
        network: CardNetwork.values.where((CardNetwork n) => n.name == m['network']).firstOrNull,
        type: m['type'],
        log: (m['log'] ?? '').split('\n').where((String s) => s.isNotEmpty).toList(),
        error: m['error'],
      ));
    });
    try {
      return NfcState.values.byName(await _channel.invokeMethod<String>('start') ?? 'none');
    } on MissingPluginException {
      return NfcState.none;
    }
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // Nothing was started.
    }
  }
}
