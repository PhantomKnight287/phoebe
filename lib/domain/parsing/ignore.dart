import 'raw_message.dart';

/// Messages that must never become transactions, checked before any parser
/// (plan §5.3). Deliberately conservative: anything not clearly ignorable
/// goes on to the parsers, and if none reads it, to the debug inbox.
class IgnoreRule {
  const IgnoreRule(this.id, this.matches);
  final String id;
  final bool Function(String body) matches;
}

final RegExp _futureDebit =
    RegExp(r'\b(will|to|shall)\s+be\s+(auto[- ]?)?debited\b', caseSensitive: false);
final RegExp _otp =
    RegExp(r'\b(otp|one[- ]time password|verification code)\b', caseSensitive: false);

/// Words that say money already moved. A message with one of these is never
/// ignored as an OTP, because banks append "never share your OTP" to real
/// transaction alerts.
final RegExp _pastTxn = RegExp(
  r'\b(debited|credited|spent|paid|sent|received|withdrawn|transferred|deducted|refunded|reversed)\b',
  caseSensitive: false,
);

final List<IgnoreRule> defaultIgnoreRules = <IgnoreRule>[
  IgnoreRule('ignore.future_debit.v1', _futureDebit.hasMatch),
  IgnoreRule('ignore.otp.v1', (String b) => _otp.hasMatch(b) && !_pastTxn.hasMatch(b)),
];

/// The id of the first rule that ignores [m], or null.
String? ignoreReason(RawMessage m, [List<IgnoreRule>? rules]) {
  final String text = '${m.title}\n${m.body}';
  for (final IgnoreRule r in rules ?? defaultIgnoreRules) {
    if (r.matches(text)) return r.id;
  }
  return null;
}
