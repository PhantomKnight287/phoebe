import '../domain/brands.dart';
import '../domain/enums.dart';
import 'db/database.dart';

String _bank(String institution) => institution.replaceFirst(RegExp(r'\s+Bank$', caseSensitive: false), '').trim();

/// A name Phoebe or the bank gave, which says nothing the bank does not:
/// "HDFC", "HDFC Bank Card".
bool _isGeneric(String name, String bank) =>
    bank.isNotEmpty &&
    RegExp('^${RegExp.escape(bank)}( bank)?( card| a/c)?\$', caseSensitive: false).hasMatch(name);

/// The account's own name, less a repeated number.
String _ownName(Account a) {
  final String last4 = a.last4 ?? '';
  final String name = a.name.trim();
  final String less = last4.isNotEmpty && name.endsWith(last4) ? name.substring(0, name.length - last4.length).trim() : name;
  return less.isEmpty ? a.name : less;
}

/// What the user called the account; empty when Phoebe made the name up.
String nicknameOf(Account a) => _isGeneric(_ownName(a), _bank(a.institution)) ? '' : a.name;

/// The name stored when the user gives none, as for accounts Phoebe adds:
/// "HDFC Bank Card 3453". Empty without a bank.
String madeUpName(AccountType type, String institution, String last4) {
  if (institution.isEmpty || last4.isEmpty) return institution;
  return switch (type) {
    AccountType.creditCard => '$institution Card $last4',
    AccountType.bank => '$institution A/c $last4',
    _ => '$institution $last4',
  };
}

/// Which bank and what it is: "HDFC Credit Card". The names Phoebe makes up
/// ("HDFC Bank Card 3453") are long and hide the part that matters; a name
/// the user chose is kept, less a repeated number.
String accountName(Account a) {
  final String name = _ownName(a), bank = _bank(a.institution);
  if (!_isGeneric(name, bank)) return name;
  return switch (a.type) {
    AccountType.creditCard => a.network == null ? '$bank Credit Card' : '$bank ${networkBrand(a.network!).name} card',
    AccountType.bank => '$bank A/c',
    AccountType.wallet => '$bank Wallet',
    AccountType.cash => name,
  };
}

/// A card among others of its bank, where the bank is already said:
/// "Regalia", "RuPay card".
String cardName(Account a) {
  final String name = _ownName(a);
  if (!_isGeneric(name, _bank(a.institution))) return name;
  return a.network == null ? 'Credit card' : '${networkBrand(a.network!).name} card';
}

/// What a shared limit is called: the user's name for it, else its bank.
/// Sharing used to store one card's name, which is not a name for them all.
String lineName(CreditLine l, List<Account> members) {
  final String bank = _bank(l.institution.isNotEmpty
      ? l.institution
      : members.map((Account a) => a.institution).firstWhere((String i) => i.isNotEmpty, orElse: () => ''));
  final String name = l.name.trim();
  final bool chosen = name.isNotEmpty &&
      !members.any((Account a) => a.name.trim() == name) &&
      !_isGeneric(name.replaceFirst(RegExp(r'\s*\d{4}$'), ''), bank);
  return chosen ? name : (bank.isEmpty ? 'Shared limit' : '$bank shared limit');
}

/// [accountName] with its number: "HDFC Credit Card ••3453".
String accountLabel(Account a) => (a.last4 ?? '').isEmpty ? accountName(a) : '${accountName(a)} ••${a.last4}';
