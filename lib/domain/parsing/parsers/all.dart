import '../parser.dart';
import 'hdfc/credit_card_upi_v2.dart';
import 'hdfc/money_transfer_old.dart';
import 'email/axis_account_debited.dart';
import 'email/axis_card_spent.dart';
import 'email/hdfc_emandate.dart';
import 'email/hdfc_upi_account.dart';
import 'email/hdfc_upi_card.dart';
import 'email/hdfc_debit_card.dart';
import 'email/hdfc_debit_card_used.dart';
import 'email/hdfc_credit_card.dart';
import 'email/hdfc_pixel_card.dart';
import 'email/hdfc_upi_credit.dart';
import 'email/hdfc_deposit.dart';
import 'email/hdfc_upi_to_account.dart';
import 'email/axis_upi_credit.dart';
import 'email/axis_account_credited.dart';
import 'email/axis_account_charged.dart';
import 'email/axis_card_spent_foreign.dart';
import 'hdfc/amt_sent.dart';
import 'hdfc/upi_credit_old.dart';
import 'hdfc/credit_card_upi_old.dart';
import 'hdfc/upi_debit_old.dart';
import 'hdfc/debit_card_spent_old.dart';
import 'payzapp/card_spent.dart';
import 'payzapp/card_payment_received.dart';
import 'payzapp/refund.dart';
import 'axio_csv/csv_row.dart';
import 'axis/account_credited.dart';
import 'axis/account_debit.dart';
import 'axis/card_payment_received.dart';
import 'axis/credit_card_spent.dart';
import 'axis/credit_card_spent_foreign.dart';
import 'axis/upi_credit.dart';
import 'axis/upi_debit.dart';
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
import 'hdfc/upi_lite_topup.dart';
import 'hdfc/upi_mandate_sent.dart';
import 'hdfc/upi_sent.dart';

/// Every shipped parser, in priority order (HDFC, then Axis). Each was written from the user's
/// real messages and must have fixtures in `test/fixtures/<parser_id>/`.
final List<TxnParser> allParsers = <TxnParser>[
  HdfcUpiSent(),
  HdfcUpiMandateSent(),
  HdfcDebitCardSpent(),
  HdfcDebitCardSpentAvl(),
  HdfcDebitCardAlert(),
  HdfcAtmWithdrawal(),
  HdfcUpiLiteTopup(),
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
  AxisUpiDebit(),
  AxisUpiCredit(),
  AxisAccountCredited(),
  AxisCreditCardSpent(),
  AxisCreditCardSpentForeign(),
  AxisCardPaymentReceived(),
  AxisAccountDebit(),
  HdfcEmailUpiCard(),
  HdfcEmailUpiAccount(),
  HdfcEmailEmandate(),
  AxisEmailCardSpent(),
  AxisEmailAccountDebited(),
  HdfcEmailDebitCard(),
  HdfcEmailDebitCardUsed(),
  HdfcEmailCreditCard(),
  HdfcEmailPixelCard(),
  HdfcEmailPixelPayment(),
  HdfcEmailUpiCredit(),
  HdfcEmailDeposit(),
  HdfcEmailUpiToAccount(),
  AxisEmailUpiCredit(),
  AxisEmailAccountCredited(),
  AxisEmailAccountCharged(),
  AxisEmailCardSpentForeign(),
  HdfcCreditCardUpiV2(),
  HdfcMoneyTransferOld(),
  HdfcAmtSent(),
  HdfcUpiCreditOld(),
  HdfcCreditCardUpiOld(),
  HdfcUpiDebitOld(),
  HdfcDebitCardSpentOld(),
  PayzappCardSpent(),
  PayzappCardPaymentReceived(),
  PayzappRefund(),
  AxioCsvRow(),
];
