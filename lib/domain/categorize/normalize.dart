/// Merchant name normalisation (plan §7.1). Pure Dart.
library;

final RegExp _leading = RegExp(r'^(?:upi[/\-]|pos\s+|ecom\s+|www[.\s]+)', caseSensitive: false);

/// Payment aggregators that print `AGGREGATOR*MERCHANT`: the merchant is
/// after the star. For everyone else the star starts noise.
final RegExp _aggregator = RegExp(r'^(?:rsp|raz|razorpay|payu|pyu|paytm|ptm|cca|ccavenue|cashfree|cf|bbps)\s*\*\s*(?=\S)', caseSensitive: false);

final RegExp _longDigits = RegExp(r'\b[a-z]{0,4}\d{6,}\b');
final RegExp _company = RegExp(r'\s+(?:private limited|pvt limited|pvt ltd|p ltd|limited|ltd|llp|pvt)$');

const List<String> _cities = <String>[
  'new delhi', 'delhi', 'mumbai', 'navi mumbai', 'pune', 'bangalore', 'bengaluru', 'hyderabad',
  'chennai', 'kolkata', 'gurgaon', 'gurugram', 'noida', 'ahmedabad', 'jaipur', 'chandigarh',
];
final RegExp _city = RegExp('\\s+(?:${(_cities.toList()..sort((String a, String b) => b.length.compareTo(a.length))).join('|')})\$');

/// "UPI/Zomato Pvt Ltd/123456789012" -> "zomato". Empty when nothing
/// readable is left.
String normalizeMerchant(String raw) {
  String s = raw.trim().toLowerCase().replaceFirst(_leading, '').replaceFirst(_aggregator, '');
  final int star = s.indexOf('*');
  if (star > 0) s = s.substring(0, star);
  s = _fold(s.replaceAll(_longDigits, ' '));
  // "Zomato India Pvt Ltd, Delhi": peel endings until nothing changes, but
  // never down to nothing ("New Delhi" stays).
  while (true) {
    String next = s.replaceFirst(_company, '');
    if (!_cities.contains(next)) next = next.replaceFirst(_city, '');
    if (next != 'air india') next = next.replaceFirst(RegExp(r'\s+india$'), '');
    if (next == s) return s;
    s = next;
  }
}

/// Lower-case letters and digits, one space between words. `&` and `+`
/// become spaces like any other punctuation.
String _fold(String s) => s.replaceAll(RegExp(r"['’]"), '').replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ').trim();

/// The part before `@`, lower case; null when there is no handle.
String? vpaHandle(String? vpa) {
  if (vpa == null) return null;
  final int at = vpa.indexOf('@');
  return at <= 0 ? null : vpa.substring(0, at).trim().toLowerCase();
}

/// Text a bank prints when it names the channel, not who was paid. A rule
/// learned from one of these would sweep up unrelated payments.
final RegExp _notAMerchant = RegExp(
    r'^(?:na$|imps|neft|rtgs|upi(?! lite)|rev upi|payzapp|atm|setu|payment received|money transfer via|neft cr|initial funding|cash withdrawal|atm withdrawal)\b');

/// The name as people would write it: "PYU*MYNTRA" -> "Myntra". Mixed case is
/// left alone, since someone chose it; UPI ids only lose the bank's mask star.
/// Empty when the bank gave no name ("NA").
String displayMerchant(String raw) {
  String s = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (s.toUpperCase() == 'NA') return '';
  if (s.contains('@')) return s.replaceFirst(RegExp(r'^\*'), '');
  s = s.replaceFirst(_aggregator, '');
  // "PROTON AG* PROTON AG" repeats itself; "ANTHROPIC* CLAUDE SUB" does not.
  final int star = s.indexOf('*');
  if (star > 0) {
    final String before = s.substring(0, star).trim(), after = s.substring(star + 1).trim();
    s = after.isEmpty || after == before ? before : '$before $after';
  }
  if (s != s.toUpperCase()) return s;
  return s.splitMapJoin(
    RegExp(r'[A-Z]+'),
    onMatch: (Match m) {
      final String w = m[0]!;
      const Set<String> words = <String>{'LTD', 'PVT', 'MR', 'MRS', 'DR', 'ST'};
      final bool initials = w.length <= 3 && !words.contains(w) && (!w.contains(RegExp('[AEIOU]')) || const <String>{'ATM', 'AG', 'UPI'}.contains(w));
      return initials ? w : w[0] + w.substring(1).toLowerCase();
    },
  );
}

/// What identifies "the same merchant" for rules: the normalised name, or
/// the whole VPA when that is all we have (its digits are the identity, so
/// they are kept). Empty when the message names no merchant.
String merchantKey(String merchant, String? vpa) {
  final String m = merchant.trim();
  // HDFC masks some UPI ids ("*2917@ybl"); other sources drop the star.
  if (m.contains('@')) return m.toLowerCase().replaceFirst(RegExp(r'^\*+'), '');
  final String n = normalizeMerchant(m);
  if (n.isEmpty) return m.isEmpty ? (vpa ?? '').trim().toLowerCase() : '';
  return _notAMerchant.hasMatch(n) ? '' : n;
}
