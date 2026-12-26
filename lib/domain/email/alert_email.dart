/// Turning a bank's alert email into the text its parser reads. Pure Dart.
library;

/// The only senders ever read.
const List<String> alertSenders = <String>['alerts@hdfcbank.bank.in', 'alerts@axis.bank.in', 'alerts@hdfcbank.net'];

/// Whether [from] is one of [alertSenders] and the receiving server found the
/// bank's own valid signature ([authResults] is its `Authentication-Results`
/// header). Anyone can write a sender's name; only the bank can sign for its
/// domain, and a forged alert must never become a transaction.
bool signedByBank(String from, String? authResults) {
  final String sender = from.trim().toLowerCase();
  if (!alertSenders.contains(sender) || authResults == null) return false;
  final String domain = sender.substring(sender.indexOf('@') + 1);
  return RegExp('\\bdkim=pass\\b[^;]*\\bheader\\.[id]=@?${RegExp.escape(domain)}(?=[\\s;]|\$)')
      .hasMatch(authResults.toLowerCase());
}

/// The message as lines of plain text: tags, styles, odd spaces and blank
/// lines removed. Prefers the plain part when it says anything.
String alertText({String? plain, String? html}) {
  final String tidy = plain == null ? '' : _lines(plain);
  return tidy.isNotEmpty || html == null ? tidy : _lines(_untag(html));
}

String _untag(String html) => html
    .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), ' ')
    .replaceAll(RegExp(r'<(script|style|head)\b.*?</\1\s*>', dotAll: true, caseSensitive: false), ' ')
    // Line ends inside the HTML source mean nothing.
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll(RegExp(r'<br\s*/?>|</(p|div|tr|td|th|table|li|h[1-6])\s*>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAllMapped(RegExp(r'&(#x?[0-9a-fA-F]+|[a-zA-Z]+);'), (Match m) => _entity(m[1]!) ?? m[0]!);

String? _entity(String e) {
  if (e.startsWith('#')) {
    final int? code = e[1] == 'x' || e[1] == 'X' ? int.tryParse(e.substring(2), radix: 16) : int.tryParse(e.substring(1));
    return code == null || code > 0x10ffff ? null : String.fromCharCode(code);
  }
  return const <String, String>{
    'nbsp': ' ', 'amp': '&', 'lt': '<', 'gt': '>', 'quot': '"', 'apos': "'", 'rsquo': "'", 'lsquo': "'",
    'ndash': '-', 'mdash': '-', 'copy': '©', 'zwnj': '', 'bull': '•',
  }[e];
}

String _lines(String s) => s
    .replaceAll(RegExp('[\u200b-\u200f\u2060\ufeff]'), '')
    // Axis's non-breaking spaces arrive undecodable ("INR\\ufffd18802").
    .replaceAll('\ufffd', ' ')
    .split(RegExp(r'\r\n|\r|\n'))
    .map((String l) => l.replaceAll(RegExp(r'[\s\u00a0]+'), ' ').trim())
    .where((String l) => l.isNotEmpty)
    .join('\n');
