import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/account_label.dart';
import '../../data/db/database.dart';
import '../../data/repositories/transit_repository.dart';
import '../../domain/enums.dart';
import '../../domain/money.dart';
import '../../domain/transit/one_pune.dart';
import '../../platform/card_reader.dart';
import '../../platform/home_widgets.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/showcase.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/keys.dart';
import '../../ui/widgets/sheet.dart';
import '../common/account_logo.dart';

/// Screens that want the next tap themselves (adding a card). The newest
/// one gets it; with none, a tap updates a metro card Phoebe knows.
final List<void Function(ReadCard)> cardTapClaims = <void Function(ReadCard)>[];

/// Listens for cards while the app is open, on any screen.
class CardTaps extends ConsumerStatefulWidget {
  const CardTaps({super.key, required this.messenger, required this.child});
  final GlobalKey<ScaffoldMessengerState> messenger;
  final Widget child;

  @override
  ConsumerState<CardTaps> createState() => _CardTapsState();
}

class _CardTapsState extends ConsumerState<CardTaps> with WidgetsBindingObserver {
  late final CardReader? _reader = ref.read(cardReaderProvider);
  StreamSubscription<ReadCard>? _taps;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _taps = _reader?.taps.listen(_onTap);
    _reader?.start().ignore();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _taps?.cancel();
    _reader?.stop().ignore();
    super.dispose();
  }

  // Android stops reading whenever the app is left.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _reader?.start().ignore();
  }

  Future<void> _onTap(ReadCard card) async {
    if (cardTapClaims.isNotEmpty) return cardTapClaims.last(card);
    // A card in the phone's case is read all day long: anything but a metro
    // card in Phoebe is passed over in silence.
    final String? last4 = card.last4;
    if (_busy || last4 == null || card.log.isEmpty) return;
    _busy = true;
    try {
      if (await ref.read(transitRepositoryProvider).find(last4) == null || !mounted) return;
      final List<Ride>? rides = readOnePune(card.log);
      if (rides == null) {
        Haptics.heavy();
        return _say('Could not make sense of that card. Nothing was changed.');
      }
      final TapResult? r = await takeInRides(ref, last4, rides);
      if (r != null) _say(tapMessage(r));
    } finally {
      _busy = false;
    }
  }

  void _say(String what) {
    final PhoebeTokens t = widget.messenger.currentContext!.tokens;
    widget.messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.surface,
        content: Text(what, style: PhoebeText.body(t)),
      ));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Stores what a metro card said, and brings the rest of the app up to date.
Future<TapResult?> takeInRides(WidgetRef ref, String last4, List<Ride> rides) async {
  final PhoebeDatabase db = ref.read(databaseProvider);
  final TapResult? r = await ref.read(transitRepositoryProvider).tap(last4, rides);
  if (r != null) {
    await Haptics.success();
    updateHomeWidgets(db).ignore();
  }
  return r;
}

String tapMessage(TapResult r) {
  final String ask = r.unexplainedPaise > 0 ? ' It also has a recharge Phoebe did not see: open the card to add it.' : '';
  if (r.rides == 0) return 'Metro card is up to date.$ask';
  return 'Metro card: ${r.rides} new ${r.rides == 1 ? 'ride' : 'rides'}, ${showRupees(r.spentPaise)}.$ask';
}

/// Asks how much was put on the card, when no payment for it was found.
Future<void> askRecharge(BuildContext context, WidgetRef ref, TransitCard card) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
        child: _RechargeSheet(card),
      ),
    );

class _RechargeSheet extends ConsumerStatefulWidget {
  const _RechargeSheet(this.card);
  final TransitCard card;

  @override
  ConsumerState<_RechargeSheet> createState() => _RechargeSheetState();
}

class _RechargeSheetState extends ConsumerState<_RechargeSheet> {
  late final TextEditingController _load = TextEditingController(text: paiseToInput(widget.card.unexplainedPaise));
  int? _bank;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _load.dispose();
    super.dispose();
  }

  Future<void> _save(List<Account> banks) async {
    final int? load = parseRupeesToPaise(_load.text);
    final int? bank = _bank ?? (banks.length == 1 ? banks.single.id : null);
    if (load == null || load <= 0 || bank == null) {
      Haptics.heavy();
      return setState(() => _error = bank == null ? 'Choose where it was paid from' : 'Check the amount');
    }
    setState(() => _saving = true);
    await ref.read(transitRepositoryProvider).addRecharge(widget.card.accountId, loadPaise: load, bankId: bank);
    await Haptics.success();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final List<Account> banks = (ref.watch(activeAccountsProvider).value ?? const <Account>[])
        .where((Account a) => a.type == AccountType.bank)
        .toList();
    final int fee = widget.card.fee.forLoad(parseRupeesToPaise(_load.text) ?? 0);
    return SheetScaffold(
      title: 'How much did you load?',
      child: Flexible(
        child: ListView(
          shrinkWrap: true,
          children: <Widget>[
            PhoebeTextField.money(
              controller: _load,
              label: 'Put on the card',
              onChanged: (_) => setState(() {}),
              help: 'The fee of ${showRupees(fee)} is added by itself.',
            ),
            const SizedBox(height: 16),
            Text('Paid from', style: PhoebeText.label(t)),
            for (final Account b in banks)
              Semantics(
                container: true,
                button: true,
                selected: banks.length == 1 || b.id == _bank,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (_) => Haptics.selection(),
                  onTap: () => setState(() => _bank = b.id),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 58),
                    child: Row(
                      children: <Widget>[
                        AccountLogo(b),
                        const SizedBox(width: 12),
                        Expanded(child: Text(accountLabel(b), style: PhoebeText.headline(t).copyWith(fontSize: 15))),
                        if (banks.length == 1 || b.id == _bank) Icon(LucideIcons.check, size: 18, color: t.accent),
                      ],
                    ),
                  ),
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: PhoebeText.label(t).copyWith(color: t.caution)),
              ),
            const SizedBox(height: 14),
            PrimaryKey(label: 'Add recharge', onTap: _saving ? null : () => _save(banks)),
          ],
        ),
      ),
    );
  }
}
