import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/domain/brands.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/features/common/txn_format.dart';

void main() {
  Account acc(String name, AccountType type, String? last4, {String inst = 'HDFC Bank', CardNetwork? network}) => Account(
      id: 1, name: name, type: type, institution: inst, last4: last4, openingBalancePaise: 0, isArchived: false, network: network, sortOrder: 0);

  test('an account says which bank, what it is and which number, briefly', () {
    expect(accountLabel(acc('HDFC Bank Card 3453', AccountType.creditCard, '3453')), 'HDFC Credit Card ••3453');
    expect(accountLabel(acc('HDFC Bank A/c 1270', AccountType.bank, '1270')), 'HDFC A/c ••1270');
    expect(accountLabel(acc('Axis Bank A/c 5943', AccountType.bank, '5943', inst: 'Axis Bank')), 'Axis A/c ••5943');
  });
  test('a bank name on its own gets its type', () {
    expect(accountLabel(acc('HDFC Bank', AccountType.bank, '1270')), 'HDFC A/c ••1270');
    expect(accountLabel(acc('HDFC', AccountType.creditCard, '2809')), 'HDFC Credit Card ••2809');
  });
  test("the user's own name is kept, without repeating the number", () {
    expect(accountLabel(acc('Pixel Play 2809', AccountType.creditCard, '2809')), 'Pixel Play ••2809');
    expect(accountLabel(acc('Cash', AccountType.cash, null, inst: '')), 'Cash');
  });

  test('a card under its shared limit leaves the bank out', () {
    const AccountType card = AccountType.creditCard;
    expect(cardName(acc('Regalia', card, '3453')), 'Regalia');
    expect(cardName(acc('HDFC Bank Card 3453', card, '3453', network: CardNetwork.rupay)), 'RuPay card');
    expect(cardName(acc('HDFC Bank Card 3453', card, '3453')), 'Credit card');
    expect(accountLabel(acc('HDFC Bank Card 3453', card, '3453', network: CardNetwork.rupay)), 'HDFC RuPay card ••3453');
  });

  test('a shared limit is called what the user called it, else by its bank', () {
    CreditLine line(String name, {String inst = 'HDFC Bank'}) => CreditLine(id: 1, name: name, institution: inst, createdAt: 0);
    final List<Account> cards = <Account>[acc('Regalia', AccountType.creditCard, '1'), acc('HDFC Bank Card 3453', AccountType.creditCard, '3453')];
    expect(lineName(line('My HDFC cards'), cards), 'My HDFC cards');
    expect(lineName(line(''), cards), 'HDFC shared limit');
    expect(lineName(line('', inst: ''), cards), 'HDFC shared limit');
    // What sharing used to store: the name of one of the cards.
    expect(lineName(line('Regalia'), cards), 'HDFC shared limit');
    expect(lineName(line('HDFC Bank Card 2809'), cards), 'HDFC shared limit');
    expect(lineName(line('', inst: ''), <Account>[acc('A', AccountType.creditCard, null, inst: '')]), 'Shared limit');
  });
}
