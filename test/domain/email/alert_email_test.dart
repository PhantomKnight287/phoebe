import 'package:flutter_test/flutter_test.dart';
import 'package:phoebe/domain/email/alert_email.dart';

void main() {
  group('alertText', () {
    test('HTML becomes the lines a person sees', () {
      expect(
          alertText(html: '<html><head><style>p{color:red}</style></head><body><p>Dear&nbsp;Customer,</p><table><tr><td>Rs.20.00 is</td>'
              '<td>  debited &amp; done</td></tr></table>a<br/>b<!-- no --><script>x()</script></body></html>'),
          'Dear Customer,\nRs.20.00 is\ndebited & done\na\nb');
    });
    test('plain text is preferred; odd spaces and blank lines go', () {
      expect(alertText(plain: 'INR\ufffd18802 \r\n\r\n \ufffd \u200c\nXX6478', html: '<p>x</p>'), 'INR 18802\nXX6478');
    });
    test('an empty plain part falls back to the HTML', () => expect(alertText(plain: ' \n', html: '<b>x</b>'), 'x'));
    test('entities by number', () => expect(alertText(html: '&#8377;5 &#x20B9;6 We&#39;re'), '₹5 ₹6 We\'re'));
  });

  group('signedByBank', () {
    const String good = 'mx.google.com; dkim=pass header.i=@hdfcbank.bank.in header.s=acls01 header.b=kZ; dkim=pass header.i=@aclmobile.net; spf=pass';
    test('the bank signed it', () => expect(signedByBank('alerts@hdfcbank.bank.in', good), isTrue));
    test('someone else signed it, or the check failed, or nobody checked', () {
      expect(signedByBank('alerts@axis.bank.in', good), isFalse);
      expect(signedByBank('alerts@hdfcbank.bank.in', good.replaceFirst('dkim=pass', 'dkim=fail')), isFalse);
      expect(signedByBank('alerts@hdfcbank.bank.in', 'mx.google.com; dkim=pass header.i=@hdfcbank.bank.in.evil.com'), isFalse);
      expect(signedByBank('alerts@hdfcbank.bank.in', null), isFalse);
    });
    test('only the two alert addresses are read at all', () {
      expect(signedByBank('offers@hdfcbank.bank.in', good), isFalse);
      expect(signedByBank('ALERTS@HDFCBANK.BANK.IN', good), isTrue);
    });
  });
}
