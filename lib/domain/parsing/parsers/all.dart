import '../parser.dart';
import 'hdfc/atm_withdrawal.dart';
import 'hdfc/card_payment_credited.dart';
import 'hdfc/card_payment_received.dart';
import 'hdfc/credit_card_spent.dart';
import 'hdfc/credit_card_spent_old.dart';
import 'hdfc/credit_card_upi.dart';
import 'hdfc/debit_card_alert.dart';
import 'hdfc/debit_card_spent.dart';
import 'hdfc/debit_card_spent_avl.dart';
import 'hdfc/deposit.dart';
import 'hdfc/emandate_success.dart';
import 'hdfc/imps_received.dart';
import 'hdfc/money_received.dart';
import 'hdfc/netbanking_debit.dart';
import 'hdfc/pixel_card_spent_upi.dart';
import 'hdfc/pixel_card_used.dart';
import 'hdfc/pixel_play_upi.dart';
import 'hdfc/upi_credit.dart';
import 'hdfc/upi_mandate_sent.dart';
import 'hdfc/upi_sent.dart';

/// Every shipped parser, in priority order. Each was written from the user's
/// real messages and must have fixtures in `test/fixtures/<parser_id>/`.
final List<TxnParser> allParsers = <TxnParser>[
  HdfcUpiSent(),
  HdfcUpiMandateSent(),
  HdfcDebitCardSpent(),
  HdfcDebitCardSpentAvl(),
  HdfcDebitCardAlert(),
  HdfcAtmWithdrawal(),
  HdfcEmandateSuccess(),
  HdfcNetbankingDebit(),
  HdfcUpiCredit(),
  HdfcDeposit(),
  HdfcImpsReceived(),
  HdfcMoneyReceived(),
  HdfcCreditCardUpi(),
  HdfcCreditCardSpent(),
  HdfcCreditCardSpentOld(),
  HdfcPixelCardUsed(),
  HdfcPixelPlayUpi(),
  HdfcPixelCardSpentUpi(),
  HdfcCardPaymentReceived(),
  HdfcCardPaymentCredited(),
];
