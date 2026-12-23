import '../domain/enums.dart';
import 'db/database.dart';

/// Which bank and what it is: "HDFC Credit Card". The names Phoebe makes up
/// ("HDFC Bank Card 3453") are long and hide the part that matters; a name
/// the user chose is kept, less a repeated number.
String accountName(Account a) {
  final String last4 = a.last4 ?? '';
  String name = a.name.trim();
  if (last4.isNotEmpty && name.endsWith(last4)) name = name.substring(0, name.length - last4.length).trim();
  if (name.isEmpty) return a.name;
  final String bank = a.institution.replaceFirst(RegExp(r'\s+Bank$', caseSensitive: false), '').trim();
  final bool generic = bank.isNotEmpty &&
      RegExp('^${RegExp.escape(bank)}( bank)?( card| a/c)?\$', caseSensitive: false).hasMatch(name);
  if (!generic) return name;
  return switch (a.type) {
    AccountType.creditCard => '$bank Credit Card',
    AccountType.bank => '$bank A/c',
    AccountType.wallet => '$bank Wallet',
    AccountType.cash => name,
  };
}

/// [accountName] with its number: "HDFC Credit Card ••3453".
String accountLabel(Account a) => (a.last4 ?? '').isEmpty ? accountName(a) : '${accountName(a)} ••${a.last4}';
