import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/widgets/privacy.dart';

/// Eye button flow (plan §8.11): authenticate, then reveal everywhere.
/// Success plays the success haptic, failure a heavy impact.
Future<void> requestReveal(BuildContext context, WidgetRef ref) async {
  final PrivacyController privacy = PrivacyScope.of(context);
  final bool ok = await ref
      .read(authenticatorProvider)
      .authenticate('Show balances and income');
  if (ok) {
    privacy.reveal();
    await Haptics.success();
  } else {
    Haptics.heavy();
  }
}

/// Re-masks after [timeout] without a touch (plan §8.11: 2 minutes).
class IdleMasker extends StatefulWidget {
  const IdleMasker({
    super.key,
    required this.controller,
    required this.child,
    this.timeout = const Duration(minutes: 2),
  });

  final PrivacyController controller;
  final Duration timeout;
  final Widget child;

  @override
  State<IdleMasker> createState() => _IdleMaskerState();
}

class _IdleMaskerState extends State<IdleMasker> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChange);
  }

  void _onChange() {
    if (widget.controller.revealed) {
      _restart();
    } else {
      _timer?.cancel();
    }
  }

  void _restart() {
    _timer?.cancel();
    _timer = Timer(widget.timeout, widget.controller.mask);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        if (widget.controller.revealed) _restart();
      },
      child: widget.child,
    );
  }
}
