import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/account_label.dart';
import '../../data/db/database.dart';
import '../../domain/brands.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/raised.dart';

/// An experiment: which cards can be read by tapping them. Shows what it got
/// and saves nothing. The full number never leaves `nfc/EmvCard.kt`.
class NfcTestScreen extends ConsumerStatefulWidget {
  const NfcTestScreen({super.key});

  @override
  ConsumerState<NfcTestScreen> createState() => _NfcTestScreenState();
}

class _NfcTestScreenState extends ConsumerState<NfcTestScreen> with WidgetsBindingObserver {
  static const MethodChannel _nfc = MethodChannel('fyi.procrastinator.phoebe/nfc');

  /// `ready`, `off` or `none`; null while asking.
  String? _state;
  String? _problem;

  /// What was asked of a card that gave no number, without any values.
  String? _steps;

  /// Newest first.
  final List<_Read> _reads = <_Read>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _nfc.setMethodCallHandler(_onCall);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nfc.setMethodCallHandler(null);
    _nfc.invokeMethod<void>('stop').ignore();
    super.dispose();
  }

  // Android stops reading when the app is left, e.g. to turn NFC on.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _start();
  }

  Future<void> _start() async {
    String state;
    try {
      state = await _nfc.invokeMethod<String>('start') ?? 'none';
    } on MissingPluginException {
      state = 'none';
    }
    if (mounted) setState(() => _state = state);
  }

  Future<void> _onCall(MethodCall call) async {
    if (call.method != 'card' || !mounted) return;
    final Map<String, String?> m = (call.arguments as Map<Object?, Object?>).cast<String, String?>();
    final String? last4 = m['last4'];
    if (last4 == null) {
      Haptics.heavy();
      return setState(() {
        _steps = m['steps'];
        _problem = switch (m['error']) {
            'moved' => 'Lost it. Hold the card still for a second.',
            'not_a_card' => 'That is not a bank card, or its contactless is off.',
            'failed' => 'Could not read it (${m['detail']}).',
            _ => 'The card answered but did not give its number.',
          };
      });
    }
    await Haptics.success();
    if (!mounted) return;
    setState(() {
      _problem = null;
      _steps = null;
      _reads.insert(
        0,
        _Read(
          last4: last4,
          network: CardNetwork.values.where((CardNetwork n) => n.name == m['network']).firstOrNull,
          type: m['type'],
          label: m['label'],
          memory: m['memory'],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final List<Account> accounts = ref.watch(activeAccountsProvider).value ?? const <Account>[];
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                Semantics(
                  button: true,
                  label: 'Back',
                  child: RaisedSurface(
                    radius: 24,
                    width: Dim.minTouch,
                    height: Dim.minTouch,
                    haptic: HapticKind.selection,
                    onTap: () => Navigator.of(context).pop(),
                    child: Center(child: Icon(LucideIcons.arrowLeft, size: 20, color: t.textPrimary)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text('Tap a card', style: PhoebeText.title(t))),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              switch (_state) {
                'ready' => 'Hold a card flat against the back of the phone.',
                'off' => 'NFC is off. Turn it on in the phone\'s settings and come back.',
                'none' => 'This phone cannot read cards.',
                _ => '',
              },
              style: PhoebeText.headline(t),
            ),
            const SizedBox(height: 6),
            Text('Nothing is charged and nothing is saved. Only the last 4 digits are kept, on this screen.',
                style: PhoebeText.caption(t)),
            if (_problem != null) ...<Widget>[
              const SizedBox(height: 16),
              Text(_problem!, style: PhoebeText.label(t).copyWith(color: t.caution)),
              if ((_steps ?? '').isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(_steps!, style: PhoebeText.caption(t)),
              ],
            ],
            const SizedBox(height: 24),
            for (final _Read r in _reads) _row(t, r, accounts),
          ],
        ),
      ),
    );
  }

  Widget _row(PhoebeTokens t, _Read r, List<Account> accounts) {
    final Account? known = accounts.where((Account a) => a.last4 == r.last4).firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('••${r.last4}', style: PhoebeText.title(t)),
          Text('Network: ${r.network == null ? 'not given' : networkBrand(r.network!).name}', style: PhoebeText.body(t)),
          Text('Type: ${r.type ?? 'not given'}', style: PhoebeText.body(t)),
          Text('Chip calls itself: ${r.label ?? 'nothing'}', style: PhoebeText.body(t)),
          Text(known == null ? 'Not in Phoebe yet' : 'In Phoebe as ${accountLabel(known)}', style: PhoebeText.body(t)),
          if ((r.memory ?? '').isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text('What it remembers', style: PhoebeText.label(t)),
            Text(r.memory!, style: PhoebeText.caption(t)),
          ],
        ],
      ),
    );
  }
}

class _Read {
  const _Read({required this.last4, this.network, this.type, this.label, this.memory});
  final String last4;
  final CardNetwork? network;
  final String? type;
  final String? label;

  /// Balance and past payments, as the chip gives them.
  final String? memory;
}
