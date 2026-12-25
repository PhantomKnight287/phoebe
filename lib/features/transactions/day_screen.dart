import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/repositories/transactions_repository.dart';
import '../../domain/time.dart';
import '../../providers.dart';
import '../../ui/haptics.dart';
import '../../ui/icons.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/theme/typography.dart';
import '../../ui/widgets/amounts.dart';
import '../../ui/widgets/raised.dart';
import '../../ui/widgets/rows.dart';
import '../common/txn_format.dart';
import 'txn_detail_screen.dart';

/// One day's transactions, opened from a bar on Home. The bars are thin, so
/// the days either side are one tap away.
class DayScreen extends ConsumerStatefulWidget {
  const DayScreen({super.key, required this.day});

  /// Start of the day (IST), in UTC epoch millis.
  final int day;

  @override
  ConsumerState<DayScreen> createState() => _DayScreenState();
}

class _DayScreenState extends ConsumerState<DayScreen> {
  late int _day = widget.day;

  @override
  Widget build(BuildContext context) {
    final PhoebeTokens t = context.tokens;
    final int now = ref.watch(clockProvider)();
    final bool last = _day >= istStartOfDay(now);
    final List<TxnView>? rows = ref.watch(dayTransactionsProvider(_day)).value;
    Widget key(IconData icon, String label, VoidCallback? onTap) => Semantics(
          button: true,
          enabled: onTap != null,
          label: label,
          child: RaisedSurface(
            radius: 24,
            width: Dim.minTouch,
            height: Dim.minTouch,
            haptic: HapticKind.selection,
            onTap: onTap,
            child: Center(child: Icon(icon, size: 20, color: onTap == null ? t.textTertiary : t.textPrimary)),
          ),
        );
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Dim.screenPad, 8, Dim.screenPad, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                key(LucideIcons.arrowLeft, 'Back', () => Navigator.of(context).pop()),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(dayLabel(_day, now), maxLines: 1, overflow: TextOverflow.ellipsis, style: PhoebeText.title(t)),
                ),
                key(LucideIcons.chevronLeft, 'Previous day', () => setState(() => _day -= dayMs)),
                const SizedBox(width: 8),
                key(LucideIcons.chevronRight, 'Next day', last ? null : () => setState(() => _day += dayMs)),
              ],
            ),
            const SizedBox(height: 14),
            if (rows != null) ...<Widget>[
              Text('Spent', style: PhoebeText.label(t)),
              HeroAmount(rows.fold<int>(0, (int s, TxnView v) => s + v.spendPaise)),
              const SizedBox(height: 8),
              if (rows.isEmpty)
                const EmptyState(message: 'Nothing spent this day.')
              else
                for (final TxnView v in rows) TxnRowFor(v, onTap: () => showTxnDetail(context, v.txn.id)),
            ],
          ],
        ),
      ),
    );
  }
}
