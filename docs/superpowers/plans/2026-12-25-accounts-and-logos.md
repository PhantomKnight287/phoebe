# Accounts, Logos and Day Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A clear account form, readable shared limits, real brand logos, a page per day, and commas in every money field.

**Architecture:** A pure brand list maps institutions, networks and merchants to a fixed logo URL. A file-backed store downloads each once. Widgets show the stored image or fall back to today's icon. Card network is one new nullable column.

**Tech Stack:** Flutter, Riverpod, Drift, `dart:io` HttpClient. No new packages.

**Spec:** `docs/superpowers/specs/2026-12-25-accounts-and-logos-design.md`

## Global Constraints

- Money is integer paise. Colours only from `PhoebeTokens`. Haptics through `Haptics`. Amounts owed stay `sensitive: true`.
- `lib/domain/` has no Flutter imports. No new dependencies.
- A logo request holds only a URL from the brand list, never text from a transaction.
- Card field explanations are copied word for word from the spec.
- Check screens at 360 dp and text scale 0.9 with real names such as "HDFC Bank Card 3453".
- Each task: failing test, implementation, `tool/check.sh <its tests>`, commit.

## Review Focus

1. Offline at first use: the ordinary icon shows, and a later launch tries again (Task 3).
2. The CDN answers with an error page or a non-PNG: never saved (Task 3).
3. Deleting next to a comma, or editing mid-number: the cursor stays by the same digit (Task 1).
4. An ordinary payee containing a brand word ("Uberoi Stores"): no logo (Task 2).
5. An upgrade with existing cards: network stays unknown, everything else unchanged (Task 4).

---

### Task 1: Commas while typing

**Files:** Create `lib/ui/widgets/money_input.dart`. Modify `lib/domain/money.dart`, `fields.dart`, `rolling_amount.dart`, `account_form_screen.dart`, `fund_form_screen.dart`, `note_sheet.dart`. Test `test/ui/money_input_test.dart`, `test/domain/money_test.dart`.

**Produces:** `String groupTyped(String raw)` and `String paiseToInput(int paise)` in `money.dart` (0 gives `''`); `class MoneyInputFormatter extends TextInputFormatter`; `PhoebeTextField.money({controller, label, hint, help})`; `PhoebeTextField.help` (String?, caption under the field).

- [ ] Tests: `parseRupeesToPaise('1,23,456.50') == 12345650`; `('₹ 300,000') == 30000000`; `('1.2.3') == null`; `paiseToInput(12345650) == '1,23,456.50'`; typing `300000` shows `3,00,000`; backspace in `1,23|,456` leaves `12,456` with the cursor after `12`; a third decimal is refused; budget sheet, fund target and both card amounts show commas.
- [ ] Move `groupTyped` from `rolling_amount.dart`, keeping its empty-to-`0` behaviour in `RollingAmount`. Replace both private paise-to-text helpers with `paiseToInput`. The formatter counts digits left of the cursor and restores that count.

### Task 2: Brand list

**Files:** Create `lib/domain/brands.dart`. Test `test/domain/brands_test.dart`.

**Produces:** `class Brand { String id; String name; Uri logo; }`; `enum CardNetwork { visa, mastercard, rupay, amex, diners }`; `Brand? bankBrand(String institution)`; `Brand networkBrand(CardNetwork n)`; `Brand? merchantBrand(String merchantRaw, String? vpa)`; `List<Brand> pickerBanks`.

- Cashfree: `https://cashfreelogo.cashfree.com/assets_images/pg/<nb|card|wallet|upi>/128/<key>.png`. Banks: hdfc, axis, icici, sbi, kotak, idfc, indusind, yes, federal. Cards: the enum names. Wallet: paytm, phonepe. UPI: gpay.
- Google: `https://www.google.com/s2/favicons?domain=<domain>&sz=128`. blinkit.com, zeptonow.com, swiggy.com, zomato.com, flipkart.com, myntra.com, amazon.in, uber.com, netflix.com, bigbasket.com. Add another shop only after checking its icon by eye.
- [ ] Tests: "HDFC Bank" and "hdfc" give hdfc; "Blinkit", "Grofers" and `blinkit@hdfcbank` give Blinkit; "Swiggy Instamart" gives Swiggy; "Uberoi Stores", "Mr Axis Kumar" and `''` give null; every logo is https on one of the two hosts.
- [ ] Match whole words on `normalizeMerchant`, and VPAs by the known prefixes.

### Task 3: Logo store and widget

**Files:** Create `lib/data/logos/logo_store.dart`, `lib/ui/widgets/brand_logo.dart`. Modify `lib/providers.dart`, `lib/main.dart`, `lib/features/settings/settings_screen.dart`. Test `test/data/logo_store_test.dart`, `test/ui/brand_logo_test.dart`.

**Consumes:** `Brand`. **Produces:** `LogoStore(Directory dir, {Future<List<int>?> Function(Uri)? fetch})` with `Future<File?> get(Brand b)` and `Future<void> clear()`; `logoStoreProvider`; `logoProvider` (family by brand id); `BrandLogo({Brand? brand, required Widget fallback, double size = 36})`.

- [ ] Tests: a second `get` does not fetch; two at once fetch once; a failure returns null, saves nothing, is not retried in the same run, and is retried by a new store; HTML, an empty body and anything over 200 KB are refused; `clear` empties the folder; the widget shows the fallback, then the logo, at the same size.
- [ ] Save to `<filesDir>/logos/<id>.png` through a temporary file and rename. Check the PNG signature. Timeouts as in `fx_rates.dart`. White tile, `BoxFit.contain`, colour from tokens. Call `clear` from "Erase all data".

### Task 4: Card network and names

**Files:** Modify `lib/data/db/tables.dart`, `database.dart` (v9), `lib/data/account_label.dart`. Create `test/data/schemas/v8.sql` **before** the change. Test the migration test and `test/features/account_label_test.dart`.

**Consumes:** `CardNetwork`. **Produces:** `accounts.network` (nullable `textEnum<CardNetwork>`); `String cardName(Account a)`; `String lineName(CreditLine l, List<Account> members)`.

- [ ] Tests: v8 to v9 keeps every row with network null, and is safe to rerun; `cardName` gives "Regalia" when named, "RuPay card" when generic with a network, "Credit card" when generic without; `lineName` gives the user's name, else "HDFC shared limit" when the stored one is empty or just a member card's name.
- [ ] Add the column with `_addColumn`, then run `dart run build_runner build`.

### Task 5: Account form

**Files:** Rewrite the layout of `account_form_screen.dart`; create `lib/features/accounts/bank_picker.dart`, `day_picker.dart`. Test `test/features/account_form_test.dart` and goldens for new bank, new card, and a card on a shared limit.

**Consumes:** Tasks 1 to 4. **Produces:** `BankPicker({String value, ValueChanged<String> onChanged})`; `Future<int?> pickDayOfMonth(BuildContext, {String title, int? selected})`.

- [ ] Tests: each type shows only its own fields; all six card explanations are present; choosing HDFC stores "HDFC Bank"; Other keeps typed text; a new card saved with "Shares a limit with" joins that line; a shared limit's name can be edited; an empty nickname is allowed on a card with last 4 and stores the generated name; the existing debit card, archive and sharing tests still pass.
- [ ] Keep `_save`'s rules about lines. Archive and "This is a debit card" move below a divider.

### Task 6: Accounts list and logos in rows

**Files:** Modify `accounts_screen.dart`, `lib/ui/widgets/rows.dart` (`TxnRow.leading`, Widget?), `txn_format.dart`, `txn_detail_screen.dart`. Test `test/features/accounts_screen_test.dart` and goldens.

**Consumes:** `BrandLogo`, `cardName`, `lineName`, `merchantBrand`.

- [ ] Tests: eight cards on one limit make one row reading its name and "8 cards"; tapping expands and collapses; each card shows its name and "••" with last 4; tapping a card opens its page; owed amounts are masked until revealed; a Blinkit payment has its logo and an unknown shop its category icon; transfers keep their icon.

### Task 7: Day page from the Home bars

**Files:** Modify `lib/ui/widgets/charts.dart` (`DailyBars.onDay`, `ValueChanged<int>?`), `home_screen.dart`, `lib/providers.dart` (`dayTransactionsProvider`, family by start of day). Create `lib/features/transactions/day_screen.dart`. Test `test/ui/charts_test.dart`, `test/features/day_screen_test.dart`.

**Produces:** `DayScreen({required int day})`, `day` being the IST start of day in ms.

- [ ] Tests: tapping the gap beside a bar, or above a short one, opens that column's day; the touch area is 48 dp high; the first bar opens 29 days ago and the last today; previous and next move one day, and next is off on today; the page's Spent equals the bar's value, including a refund that belongs to that day's purchase; an empty day says "Nothing spent this day."; each column has a label for screen readers.

### Task 8: Finish

- [ ] Update `CLAUDE.md` and `PRODUCT.md` (network rule now allows logo downloads), `plan.md` §4 and §8.4 (network column; real logos replace monograms), `LEDGER.md`.
- [ ] Run `tool/check.sh` in full and look at every changed golden.
- [ ] Build the release APK. Install it on the phone only if the user is not using it, then check logos download, survive a restart and work in flight mode.
