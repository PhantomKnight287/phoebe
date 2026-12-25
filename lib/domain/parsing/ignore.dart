import '../enums.dart';
import 'extract.dart';
import 'raw_message.dart';

/// Messages that must never become transactions, checked before any parser
/// (plan §5.3). Deliberately conservative: anything not clearly ignorable
/// goes on to the parsers, and if none reads it, to the debug inbox.
class IgnoreRule {
  const IgnoreRule(this.id, this.matches);
  final String id;

  /// Gets the title and body joined, and the message.
  final bool Function(String text, RawMessage m) matches;
}

final RegExp _futureDebit =
    RegExp(r'\b(will|to|shall)\s+be\s+(auto[- ]?)?debited\b', caseSensitive: false);
final RegExp _futureDeduct =
    RegExp(r'\b(will|to|shall)\s+be\s+(auto[- ]?)?deducted\b', caseSensitive: false);
final RegExp _declined = RegExp(r'\b(transaction|txn)\s+declined\b', caseSensitive: false);
final RegExp _otp =
    RegExp(r'\b(otp|one[- ]time password|verification code)\b', caseSensitive: false);

/// Words that say money already moved. A message with one of these is never
/// ignored as an OTP, because banks append "never share your OTP" to real
/// transaction alerts.
final RegExp _pastTxn = RegExp(
  r'\b(debited|credited|spent|paid|sent|received|withdrawn|transferred|deducted|refunded|reversed)\b',
  caseSensitive: false,
);

/// TRAI header suffix `-P` marks promotional SMS (`-S` service,
/// `-T` transactional, `-G` government). Banks never send alerts as `-P`.
final RegExp _promoSender = RegExp(r'^[A-Z]{2}-[A-Z0-9]{6}-P$', caseSensitive: false);

/// Card statements and due-date reminders (no money has moved yet).
final RegExp _statement =
    RegExp(r'\b(statement|total due|min\.?\s?due|amt due)\b', caseSensitive: false);

/// A mandate being set up or created moves no money yet.
final RegExp _mandateSetup =
    RegExp(r'\bmandate\b.{0,40}\b(set up|been successfully created|created)\b', caseSensitive: false);

/// "AutoPay activation successful. Txn amt: ..." repeats a card spend that
/// has its own alert.
final RegExp _autopayActivation = RegExp(r'^AutoPay activation successful\.', caseSensitive: false);

/// "Decline!" and "Payment Failed!" notices (PayZapp): no money moved.
final RegExp _declineNotice = RegExp(r'^(Decline!|Payment Failed!)');

/// "Your payment for X is registered for E-mandate": what it charges now, if
/// anything, has its own alert.
final RegExp _mandateRegistered = RegExp(r'\bis registered for E-mandate\b');

/// HDFC's note on forex fees, sent next to the alert for the same purchase.
final RegExp _forexNotice = RegExp(r'^Important: Forex Conversion Markup Fee on cross border transaction');

final List<IgnoreRule> defaultIgnoreRules = <IgnoreRule>[
  IgnoreRule('ignore.promo_sender.v1', (String t, RawMessage m) => _promoSender.hasMatch(m.origin.trim())),
  IgnoreRule('ignore.future_debit.v1', (String t, RawMessage m) => _futureDebit.hasMatch(t)),
  IgnoreRule('ignore.future_deduct.v1', (String t, RawMessage m) => _futureDeduct.hasMatch(t)),
  IgnoreRule('ignore.declined.v1', (String t, RawMessage m) => _declined.hasMatch(t)),
  IgnoreRule('ignore.decline_notice.v1', (String t, RawMessage m) => _declineNotice.hasMatch(m.body)),
  IgnoreRule('ignore.otp.v1', (String t, RawMessage m) => _otp.hasMatch(t) && !_pastTxn.hasMatch(t)),
  IgnoreRule('ignore.statement.v1', (String t, RawMessage m) => _statement.hasMatch(t) && !_pastTxn.hasMatch(t)),
  IgnoreRule('ignore.mandate_setup.v1', (String t, RawMessage m) => _mandateSetup.hasMatch(t) && !_pastTxn.hasMatch(t)),
  IgnoreRule('ignore.autopay_activation.v1', (String t, RawMessage m) => _autopayActivation.hasMatch(m.body)),
  IgnoreRule('ignore.mandate_registered.v1', (String t, RawMessage m) => _mandateRegistered.hasMatch(t)),
  IgnoreRule('ignore.forex_notice.v1', (String t, RawMessage m) => m.source == RawSource.email && _forexNotice.hasMatch(m.title)),
  // A message with no rupee amount cannot become a transaction.
  IgnoreRule('ignore.no_amount.v1', (String t, RawMessage m) => amountsInPaise(t).isEmpty),
];

/// The id of the first rule that ignores [m], or null.
/// The rules read alert text, so imported statement rows skip them.
String? ignoreReason(RawMessage m, [List<IgnoreRule>? rules]) {
  if (m.source == RawSource.statement) return null;
  final String text = '${m.title}\n${m.body}';
  for (final IgnoreRule r in rules ?? defaultIgnoreRules) {
    if (r.matches(text, m)) return r.id;
  }
  return null;
}
