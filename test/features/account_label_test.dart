import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/features/common/txn_format.dart';

void main() {
  Account acc(String name, AccountType type, String? last4, {String inst = 'HDFC Bank'}) => Account(
      id: 1, name: name, type: type, institution: inst, last4: last4, openingBalancePaise: 0, isArchived: false, sortOrder: 0);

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
}
