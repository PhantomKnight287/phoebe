import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/enums.dart';
import 'package:phoebe/domain/transfers/matcher.dart';

const int minute = 60 * 1000;
const int day = 24 * 60 * minute;
const int bank = 1, bank2 = 2, card = 3, wallet = 4;

const List<MatchAccount> accounts = <MatchAccount>[
  MatchAccount(id: bank, type: AccountType.bank, name: 'HDFC Savings', last4: '1270'),
  MatchAccount(id: bank2, type: AccountType.bank, name: 'Axis Savings', last4: '5555', institution: 'Axis Bank'),
  MatchAccount(id: card, type: AccountType.creditCard, name: 'HDFC Card', last4: '2809'),
  MatchAccount(id: wallet, type: AccountType.wallet, name: 'Paytm Wallet'),
];

int _id = 0;
MatchTxn debit(int account, int paise, int at, String merchant, {TxnKind kind = TxnKind.expense, String? vpa, String? ref, bool edited = false, bool sure = false}) =>
    MatchTxn(id: ++_id, accountId: account, direction: TxnDirection.debit, amountPaise: paise, occurredAt: at, kind: kind, merchant: merchant, vpa: vpa, refNo: ref, userEdited: edited, knownPurchase: sure);
MatchTxn credit(int account, int paise, int at, String merchant, {TxnKind kind = TxnKind.income, String? vpa, String? ref, bool edited = false, bool shop = false}) =>
    MatchTxn(id: ++_id, accountId: account, direction: TxnDirection.credit, amountPaise: paise, occurredAt: at, kind: kind, merchant: merchant, vpa: vpa, refNo: ref, userEdited: edited, knownPurchase: shop);

MatchResult run(List<MatchTxn> t, {List<MatchLink> links = const <MatchLink>[], Set<String> own = const <String>{}}) =>
    matchTransfers(txns: t, accounts: accounts, links: links, ownVpas: own);

void main() {
  group('card bill', () {
    test('a bill-looking bank debit pairs with the card credit within 5 days', () {
      final MatchTxn d = debit(bank, 348900, 0, 'CRED');
      final MatchTxn c = credit(card, 348900, 3 * day, '', kind: TxnKind.transfer);
      expect(run(<MatchTxn>[d, c]).links, <MatchLink>[MatchLink(d.id, c.id, TransferType.ccBill)]);
    });
    test('the card credit may be reported first', () {
      final MatchTxn d = debit(bank, 100, 2 * day, 'CRED');
      final MatchTxn c = credit(card, 100, 0, '', kind: TxnKind.transfer);
      expect(run(<MatchTxn>[d, c]).links, hasLength(1));
    });
    test('six days apart or a different amount does not pair', () {
      expect(run(<MatchTxn>[debit(bank, 100, 0, 'CRED'), credit(card, 100, 6 * day, '', kind: TxnKind.transfer)]).links, isEmpty);
      expect(run(<MatchTxn>[debit(bank, 100, 0, 'CRED'), credit(card, 99, 0, '', kind: TxnKind.transfer)]).links, isEmpty);
    });
    test('the nearest in time wins, and each side is used once', () {
      final MatchTxn d1 = debit(bank, 100, 0, 'CRED'), d2 = debit(bank, 100, 3 * day, 'CRED');
      final MatchTxn c1 = credit(card, 100, minute, '', kind: TxnKind.transfer), c2 = credit(card, 100, 3 * day + minute, '', kind: TxnKind.transfer);
      expect(run(<MatchTxn>[d1, d2, c1, c2]).links.toSet(),
          <MatchLink>{MatchLink(d1.id, c1.id, TransferType.ccBill), MatchLink(d2.id, c2.id, TransferType.ccBill)});
    });
    test('a payment that says "credit card" is a bill even before the card side is seen', () {
      final MatchTxn d = debit(bank, 100, 0, 'HDFC BANK DIGITAL CREDIT CARD PAYMENT');
      expect(run(<MatchTxn>[d]).links, <MatchLink>[MatchLink(d.id, null, TransferType.ccBill)]);
    });
    test('so is one naming the last 4 of a known card, but not of an unknown one', () {
      expect(run(<MatchTxn>[debit(bank, 100, 0, 'BILLPAY 2809')]).links, hasLength(1));
      expect(run(<MatchTxn>[debit(bank, 100, 0, 'SHOP 7777')]).links, isEmpty);
    });
    test('the card side, seen later, completes it', () {
      final MatchTxn d = debit(bank, 100, 0, 'HDFC CREDIT CARD', kind: TxnKind.transfer);
      final MatchTxn c = credit(card, 100, day, '', kind: TxnKind.transfer);
      final MatchResult r = run(<MatchTxn>[d, c], links: <MatchLink>[MatchLink(d.id, null, TransferType.ccBill)]);
      expect(r.links, <MatchLink>[MatchLink(d.id, c.id, TransferType.ccBill)]);
    });
    test('CRED alone, or an unlabelled transfer with a matching card credit, is only a question', () {
      final MatchTxn cred = debit(bank, 777, 0, 'CRED');
      final MatchTxn plain = debit(bank, 100, 0, 'Money Transfer via HDFC Bank Online Banking');
      final MatchTxn c = credit(card, 100, day, '', kind: TxnKind.transfer);
      final MatchResult r = run(<MatchTxn>[cred, plain, c]);
      expect(r.links, isEmpty);
      expect(r.questions, <BillQuestion>[BillQuestion(cred.id, null), BillQuestion(plain.id, c.id)]);
    });
    test('a purchase we recognise is never questioned because of a chance equal amount', () {
      final MatchResult r = run(<MatchTxn>[debit(bank, 100, 0, 'ZOMATO', sure: true), credit(card, 100, day, '', kind: TxnKind.transfer)]);
      expect(r.links, isEmpty);
      expect(r.questions, isEmpty);
    });
    test('names that merely contain the letters are not CRED', () {
      expect(run(<MatchTxn>[debit(bank, 100, 0, 'SACRED HEART SCHOOL')]).questions, isEmpty);
    });
    test('what the user edited (or undid) is left alone', () {
      final MatchResult r = run(<MatchTxn>[debit(bank, 100, 0, 'CREDIT CARD', edited: true), credit(card, 100, 0, '', kind: TxnKind.transfer)]);
      expect(r.links, isEmpty);
      expect(r.questions, isEmpty);
    });
  });

  test('any bank debit equal to a card payment minutes away is that payment, whatever it is called', () {
    for (final bool sure in <bool>[false, true]) {
      final MatchTxn d = debit(bank, 100, 0, sure ? 'Samsung Pay' : 'Money Transfer via HDFC Bank Online Banking', sure: sure);
      final MatchTxn c = credit(card, 100, 4 * minute, '', kind: TxnKind.transfer);
      expect(run(<MatchTxn>[d, c]).links, <MatchLink>[MatchLink(d.id, c.id, TransferType.ccBill)]);
    }
  });

  test('CRED may pay a little less than the bill (its discount), at the same minute', () {
    final MatchTxn d = debit(bank, 343871, 0, 'CRED Club'), c = credit(card, 348871, minute, '', kind: TxnKind.transfer);
    expect(run(<MatchTxn>[d, c]).links, <MatchLink>[MatchLink(d.id, c.id, TransferType.ccBill)]);
    expect(run(<MatchTxn>[debit(bank, 300000, 0, 'CRED'), credit(card, 348871, minute, '', kind: TxnKind.transfer)]).links, isEmpty, reason: 'too far apart');
    expect(run(<MatchTxn>[debit(bank, 343871, 0, 'CRED'), credit(card, 348871, day, '', kind: TxnKind.transfer)]).links, isEmpty, reason: 'too late');
    expect(run(<MatchTxn>[debit(bank, 343871, 0, 'SOMEONE'), credit(card, 348871, minute, '', kind: TxnKind.transfer)]).links, isEmpty);
  });

  group('self transfer', () {
    test('marking one side as a transfer wins over an earlier undo of the other', () {
      final MatchTxn d = debit(bank, 500, 0, 'AXIS BANK LTD', kind: TxnKind.transfer, edited: true), c = credit(bank2, 500, 2 * day, 'X', edited: true);
      expect(run(<MatchTxn>[d, c]).links, <MatchLink>[MatchLink(d.id, c.id, TransferType.selfTransfer)]);
      final MatchTxn d2 = debit(bank, 500, 0, 'X', edited: true), c2 = credit(bank2, 500, 2 * day, 'X', kind: TxnKind.transfer, edited: true);
      expect(run(<MatchTxn>[d2, c2]).links, <MatchLink>[MatchLink(d2.id, c2.id, TransferType.selfTransfer)]);
      expect(run(<MatchTxn>[debit(bank, 500, 0, 'AXIS BANK LTD', edited: true), credit(bank2, 500, 0, 'X', edited: true)]).links, isEmpty, reason: 'both undone');
    });
    test('a payment to the bank of my other account may take days to arrive', () {
      final MatchTxn d = debit(bank, 500, 0, 'AXIS BANK LTD'), c = credit(bank2, 500, 2 * day, 'Initial Funding');
      expect(run(<MatchTxn>[d, c]).links, <MatchLink>[MatchLink(d.id, c.id, TransferType.selfTransfer)]);
      expect(run(<MatchTxn>[debit(bank, 500, 0, 'AXIS BANK LTD'), credit(bank2, 500, 6 * day, 'X')]).links, isEmpty);
    });
    test('one side the user marked as a transfer finds the other side within days', () {
      final MatchTxn d = debit(bank, 500, 0, 'SOMEONE'), c = credit(bank2, 500, 2 * day, 'X', kind: TxnKind.transfer, edited: true);
      expect(run(<MatchTxn>[d, c]).links, <MatchLink>[MatchLink(d.id, c.id, TransferType.selfTransfer)]);
      final MatchTxn d2 = debit(bank, 500, 0, 'SOMEONE', kind: TxnKind.transfer, edited: true), c2 = credit(bank2, 500, 2 * day, 'X');
      expect(run(<MatchTxn>[d2, c2]).links, <MatchLink>[MatchLink(d2.id, c2.id, TransferType.selfTransfer)]);
    });
    test('equal amounts days apart with no such hint are left alone', () {
      expect(run(<MatchTxn>[debit(bank, 500, 0, 'SOMEONE'), credit(bank2, 500, 2 * day, 'X')]).links, isEmpty);
    });
    test('a debit and a credit on two own accounts within 30 minutes', () {
      final MatchTxn d = debit(bank, 500, 0, 'SOMEONE'), c = credit(bank2, 500, 30 * minute, 'ME');
      expect(run(<MatchTxn>[d, c]).links, <MatchLink>[MatchLink(d.id, c.id, TransferType.selfTransfer)]);
    });
    test('not at 31 minutes, on the same account, or for a recognised purchase', () {
      expect(run(<MatchTxn>[debit(bank, 500, 0, 'X'), credit(bank2, 500, 31 * minute, 'Y')]).links, isEmpty);
      expect(run(<MatchTxn>[debit(bank, 500, 0, 'X'), credit(bank, 500, 0, 'Y')]).links, isEmpty);
      expect(run(<MatchTxn>[debit(bank, 500, 0, 'ZOMATO', sure: true), credit(bank2, 500, 0, 'Y')]).links, isEmpty);
    });
    test('the same reference number pairs them however far apart', () {
      expect(run(<MatchTxn>[debit(bank, 500, 0, 'X', ref: '9'), credit(bank2, 500, day, 'Y', ref: '9')]).links, hasLength(1));
    });
    test('a payment to one of my own UPI ids is a transfer even with no other side', () {
      final MatchTxn d = debit(bank, 500, 0, 'Me', vpa: 'Me@ybl');
      expect(run(<MatchTxn>[d], own: <String>{'me@ybl'}).links, <MatchLink>[MatchLink(d.id, null, TransferType.selfTransfer)]);
    });
  });

  group('wallet top-up', () {
    test('a debit naming a wallet the user has', () {
      final MatchTxn d = debit(bank, 500, 0, 'PAYTM WALLET');
      expect(run(<MatchTxn>[d]).topUps, <(int, int)>[(d.id, wallet)]);
    });
    test('an ATM withdrawal goes to the cash account, if there is one', () {
      final MatchTxn d = debit(bank, 400000, 0, 'ATM DASUYA');
      expect(run(<MatchTxn>[d]).topUps, isEmpty, reason: 'no cash account: the withdrawal is the spending');
      final MatchResult r = matchTransfers(
          txns: <MatchTxn>[d], accounts: <MatchAccount>[...accounts, const MatchAccount(id: 9, type: AccountType.cash, name: 'Cash')], links: const <MatchLink>[]);
      expect(r.topUps, <(int, int)>[(d.id, 9)]);
    });
    test('a wallet with a nickname is known by its provider', () {
      const List<MatchAccount> mine = <MatchAccount>[
        MatchAccount(id: bank, type: AccountType.bank, name: 'HDFC'),
        MatchAccount(id: wallet, type: AccountType.wallet, name: 'Daily', institution: 'Paytm'),
      ];
      for (final (String who, bool yes) in <(String, bool)>[('PAYTM', true), ('Paytm Add Money', true), ('PAYTM MALL', false)]) {
        final MatchTxn d = debit(bank, 500, 0, who);
        expect(matchTransfers(txns: <MatchTxn>[d], accounts: mine, links: const <MatchLink>[]).topUps, yes ? <(int, int)>[(d.id, wallet)] : isEmpty, reason: who);
      }
    });
    test('not when the user has no such wallet', () => expect(run(<MatchTxn>[debit(bank, 500, 0, 'AMAZON PAY')]).topUps, isEmpty));
  });

  group('refund', () {
    test('links to the latest earlier purchase from the merchant that is large enough', () {
      final MatchTxn old = debit(card, 900, 0, 'ZOMATO'), small = debit(card, 100, 2 * day, 'ZOMATO');
      final MatchTxn r = credit(card, 500, 3 * day, 'ZOMATO LIMITED', kind: TxnKind.refund);
      expect(run(<MatchTxn>[old, small, r]).links, <MatchLink>[MatchLink(old.id, r.id, TransferType.refund)]);
    });
    test('an exact amount is preferred over a more recent one', () {
      final MatchTxn a = debit(card, 500, 0, 'ZOMATO'), b = debit(card, 900, day, 'ZOMATO');
      final MatchTxn r = credit(card, 500, 3 * day, 'ZOMATO', kind: TxnKind.refund);
      expect(run(<MatchTxn>[a, b, r]).links.single.outId, a.id);
    });
    test('not after 60 days or before the purchase', () {
      expect(run(<MatchTxn>[debit(card, 500, 0, 'X SHOP'), credit(card, 500, 61 * day, 'X SHOP', kind: TxnKind.refund)]).links, isEmpty);
      expect(run(<MatchTxn>[debit(card, 500, day, 'X SHOP'), credit(card, 500, 0, 'X SHOP', kind: TxnKind.refund)]).links, isEmpty);
    });
    test('refunds of one purchase never add up to more than it', () {
      final MatchTxn d = debit(card, 500, 0, 'X SHOP');
      final MatchTxn r1 = credit(card, 300, day, 'X SHOP', kind: TxnKind.refund), r2 = credit(card, 300, 2 * day, 'X SHOP', kind: TxnKind.refund);
      expect(run(<MatchTxn>[d, r1, r2]).links, <MatchLink>[MatchLink(d.id, r1.id, TransferType.refund)]);
    });
    test('money back into the bank counts when it comes from a known shop', () {
      final MatchTxn d = debit(bank, 500, 0, 'ZOMATO', sure: true);
      expect(run(<MatchTxn>[d, credit(bank, 500, day, 'ZOMATO', shop: true)]).links, hasLength(1));
    });
    test('a friend paying back is income, not a refund', () {
      expect(run(<MatchTxn>[debit(bank, 500, 0, 'RAVI KUMAR'), credit(bank, 500, day, 'RAVI KUMAR')]).links, isEmpty);
    });
    test('a reversal with the same UPI reference on the same account', () {
      final MatchTxn d = debit(card, 500, 0, 'SHOP', ref: '42');
      final MatchTxn c = credit(card, 500, minute, '', kind: TxnKind.refund, ref: '42');
      expect(run(<MatchTxn>[d, c]).links, <MatchLink>[MatchLink(d.id, c.id, TransferType.refund)]);
    });
  });

  test('running again on its own result adds nothing', () {
    final List<MatchTxn> t = <MatchTxn>[
      debit(bank, 100, 0, 'CREDIT CARD'),
      credit(card, 100, day, '', kind: TxnKind.transfer),
      debit(bank, 500, 0, 'X'),
      credit(bank2, 500, 0, 'Y'),
      debit(card, 900, 0, 'ZOMATO'),
      credit(card, 900, day, 'ZOMATO', kind: TxnKind.refund),
    ];
    final MatchResult first = run(t);
    expect(first.links, hasLength(3));
    expect(run(t, links: first.links).links, isEmpty);
  });
}
