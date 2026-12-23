import 'package:material_ui/material_ui.dart';

import '../../data/account_label.dart';
import '../../data/db/database.dart';
import '../../data/repositories/accounts_repository.dart';
import '../../domain/credit/limits.dart';
import '../../domain/time.dart';
import '../../ui/widgets/accounts.dart';

/// A credit card, or all the cards on one shared limit, as one card. Used
/// by Home and Accounts.
class CreditEntryCard extends StatelessWidget {
  const CreditEntryCard(this.entry, {super.key, required this.now, required this.onOpen, this.width});
  final AccountEntry entry;
  final int now;
  final ValueChanged<Account> onOpen;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final Account a = entry.first.account;
    final LimitStatus s = entry.status;
    final int? due = entry.dueDay;
    return CreditCardCard(
      width: width,
      name: entry.members.length > 1 && entry.line != null && entry.line!.name != a.name
          ? entry.line!.name
          : accountName(a),
      last4: a.last4 ?? '',
      outstandingPaise: entry.outstandingPaise,
      limitUsed: s.used,
      availablePaise: s.available,
      limitEstimated: s.estimated,
      dueInDays: due == null ? null : daysUntilDayOfMonth(now, due),
      members: <CardMember>[
        for (final AccountSummary m in entry.members)
          CardMember(
            last4: m.account.last4 ?? '••••',
            outstandingPaise: m.balancePaise,
            onTap: () => onOpen(m.account),
          ),
      ],
      onTap: () => onOpen(a),
    );
  }
}
