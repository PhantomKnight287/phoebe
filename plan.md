# Phoebe: On-Device Expense Tracker (Build Plan)

> Product name "Phoebe" (the plan was drafted under the working name "Ledger"). Package id: `fyi.procrastinator.phoebe`.
> This document is the source of truth for the build. Read it fully before writing code. Follow the milestones in order and don't skip the acceptance criteria.

---

## 0. Context and hard constraints

This is a personal Android app for one user on a Samsung Galaxy Z Flip 8. It replaces an SMS-based expense tracker that has two failures:

1. The user's bank is stopping SMS alerts for transactions under ₹500, so SMS alone will miss most small spends.
2. It counts a credit card swipe **and** the later card bill payment as two expenses.

The app must keep what the old tracker did well. It recognises Indian merchants and billers (Zomato, Swiggy, Blinkit, Zepto, TPDDL, BSES, IGL, MNGL, Jio, Airtel, …), categorises them automatically and runs in the background without attention.

**Non-negotiables**

- **No server, no backend, no cloud functions.** Everything runs on the device. The only network traffic is IMAP to the user's own mailbox, exchange rates for foreign payments (`lib/data/fx`, 2026-12-25), and Phoebe's own releases (`lib/data/update`, 2027-01-01).
- **Never published.** It's sideloaded with the user's own signing key, so use any permission needed (READ_SMS, RECEIVE_SMS, notification listener, POST_NOTIFICATIONS). No Play policy concerns.
- **Data is encrypted at rest** (SQLCipher). Secrets (IMAP app password, statement PDF passwords, DB key) live in the Android Keystore via `flutter_secure_storage`.
- **Money is stored as integer paise** (`int`). Never `double`.
- **Do not invent bank message formats.** Parsers are built from real samples the user provides (see §5.3). If a sample is missing, stop and ask for it. Don't guess.

---

## 1. Tech stack

| Concern | Choice |
|---|---|
| UI | Flutter (latest stable), Dart 3, Material 3 widgets with a **fully custom dark theme** (§8) |
| State | Riverpod (`flutter_riverpod` + `riverpod_annotation` codegen) |
| DB | Drift + `sqlcipher_flutter_libs` (encrypted SQLite) |
| Background work | `workmanager` (periodic and one-off expedited tasks) |
| Native capture | Kotlin: `NotificationListenerService`, SMS `BroadcastReceiver` |
| Email | `enough_mail` (IMAP) |
| PDF statements | Android's own `PdfRenderer` (text and passwords since Android 15). Not `syncfusion_flutter_pdf`: it is proprietary, and Phoebe is AGPL |
| Charts | `fl_chart`, restyled (§8.6) |
| Icons | `lucide_icons_flutter` (one icon family only; replaces `lucide_icons`, which no longer compiles on current Flutter) |
| Fonts | Bundled locally (no runtime font fetching): **Geist** for UI and amounts (tabular figures). |
| Biometric auth | `local_auth` (approved 2026-12-20, §8.11) |
| Home screen widgets | `home_widget` plus native Kotlin layouts (approved 2026-12-20, §8.10) |
| Formatting | `intl` with `en_IN` locale (₹1,23,456.00 grouping) |
| Local notifications | `flutter_local_notifications` (sticky, actionable categorisation notifications, §7.4) |
| Tests | `flutter_test`, `drift` in-memory DB tests, golden tests for key widgets |

Min SDK 29 (Android 10) and target the latest SDK. Only arm64.

---

## 2. Architecture

```
┌──────────────── Kotlin (always-on, survives app kill) ────────────────┐
│ NotificationListenerService ─┐                                        │
│ SMS BroadcastReceiver ───────┼─► raw_inbox (plain SQLite, app-private)│
│                              └─► enqueue WorkManager "process_inbox"  │
└───────────────────────────────────────────────────────────────────────┘
                                   │
┌──────────────── Dart (headless engine via WorkManager, or UI) ────────┐
│ drain raw_inbox ─► raw_events (encrypted) ─► Parser registry          │
│      ─► ParsedTxn ─► Dedup ─► Categorizer ─► transactions             │
│                                  │                                    │
│                                  └─► TransferMatcher (CC bills, self, │
│                                       wallet top-ups, refunds)        │
│ IMAP poll (periodic, 15 min) ─► raw_events                            │
│ Statement import (manual) ─► Reconciler                               │
└───────────────────────────────────────────────────────────────────────┘
```

Principles:

- **Capture is dumb and durable. Processing is smart and re-runnable.** Kotlin only captures and queues. All parsing lives in Dart.
- **Raw events are immutable.** Store every captured event before parsing. When a parser is fixed, re-run it over historical raw events with `reprocess(fromDate)`. Processing must be **idempotent**.
- The Kotlin side writes to a tiny unencrypted `raw_inbox.db` in app-private storage, because sharing the SQLCipher DB across Kotlin and Dart isn't worth the complexity. Dart drains it into the encrypted DB and deletes the drained rows immediately, so plaintext stays on disk for seconds.
- Use clean layering: `data/` (Drift, DAOs), `domain/` (pure Dart: parsers, dedup, categorizer, matcher, all unit-testable with no Flutter imports), `features/` (UI per screen), `platform/` (method channels, background entrypoints).

---

## 3. Project structure

```
lib/
  main.dart
  bootstrap.dart                  # DB key, providers, workmanager init
  background/
    entrypoint.dart               # @pragma('vm:entry-point') callbackDispatcher
    tasks.dart                    # process_inbox, imap_poll, daily_maintenance
  data/
    db/ (drift tables, daos, migrations)
    repositories/
  domain/
    money.dart                    # Paise value type + formatting
    parsing/
      parser.dart                 # abstract TxnParser
      registry.dart
      parsers/                    # one file per bank/app/source format
      normalize.dart              # merchant string normalisation
    dedup/
    categorize/
      categorizer.dart
      seed_rules.dart             # curated Indian merchant dictionary
    transfers/
      matcher.dart
    reconcile/
  features/
    home/ transactions/ txn_detail/ accounts/ insights/
    review/ sources/ settings/ onboarding/ rules/ debug_inbox/
  ui/
    theme/ (tokens.dart, theme.dart, typography.dart)
    widgets/ (AmountText, TxnRow, Section, Pill, EmptyState, …)
android/app/src/main/kotlin/fyi/procrastinator/ledger/
  capture/LedgerNotificationListener.kt
  capture/SmsReceiver.kt
  capture/RawInbox.kt
  MainActivity.kt                 # method channel: permission status, rebind, sms history import
test/
  fixtures/                       # real (anonymised) samples, one .txt per sample
  domain/…
```

---

## 4. Data model (Drift)

All amounts are `int` paise. All timestamps are UTC epoch millis, displayed in IST.

**accounts**
`id, name, type (bank|credit_card|wallet|cash), institution, last4 (nullable), opening_balance_paise, reserve_paise (not cc; default 0), credit_limit_paise (cc only), statement_day (cc), due_day (cc), credit_line_id (nullable, cc only), network (visa|mastercard|rupay|amex|diners, nullable, cc only), is_archived, sort_order`

**account_cards**: extra card numbers that draw on an account, e.g. a debit card on a bank account (schema v2): `account_id, last4`

**credit_lines**: one credit limit shared by several card accounts (§6.2)
`id, name, institution, limit_paise (nullable), statement_day (nullable), due_day (nullable), created_at`. When a card belongs to a line, the line's limit, statement day and due day are used, and the card's own `credit_limit_paise`, `statement_day` and `due_day` are ignored.

**raw_events**
`id, source (notification|sms|email|statement|manual), origin (package name / SMS sender id / email from), received_at, title, body, content_hash UNIQUE, status (pending|parsed|ignored|failed), parser_id, error, processed_at`

**transactions**
`id, account_id, direction (debit|credit), amount_paise, occurred_at, kind (expense|income|transfer|refund|fee|cashback), merchant_raw, merchant_id (nullable), category_id (nullable), ref_no (UPI RRN / card auth code, nullable), counterparty_vpa (nullable), note, confidence (0–100), user_edited bool, is_hidden bool, counts_from (nullable, start of the first month it counts in), counts_months (1 = one month), created_at, updated_at`

**transaction_sources**: provenance and dedup
`transaction_id, raw_event_id` (one transaction ← many raw events)

**transfer_links**
`id, out_txn_id, in_txn_id (nullable, e.g. CC payment credit), type (cc_bill|self_transfer|wallet_topup|refund), matched_by (auto|user), created_at`

**merchants**
`id, normalized_key UNIQUE, display_name, default_category_id, logo ('' automatic, none, brand:<id>, photo:<file>)`

**merchant_rules**
`id, match_type (exact|prefix|contains|regex|vpa), pattern, category_id, merchant_display_name, priority, origin (seed|user), created_at`. User rules always outrank seed rules.

**categories**
`id, name, icon (lucide name), color_token, parent_id, counts_as_spend bool, sort_order`

Seed categories: Food & Dining, Groceries, Shopping, Transport, Fuel, Electricity, Gas (piped), Water, Mobile & Internet, Rent, Subscriptions, Health, Entertainment, Travel, Personal Care, Education, Fees & Charges, Investments (counts_as_spend = false), Transfers (counts since 2026-12-25: money between own accounts has *kind* transfer; an expense filed here went to someone), Income (false), Other.

**budgets**: `id, scope (category|group), scope_id, month (YYYY-MM, nullable = every month), amount_paise`

**groups**: see §7A
`id, name, icon, color_token, kind (ongoing|event), starts_at (nullable), ends_at (nullable), auto_tag_active bool, is_archived, sort_order`

**group_categories**: `group_id, category_id` (a category can sit in several groups)

**group_overrides**: `group_id, transaction_id, mode (include|exclude)`

**funds**: see §7A
`id, name, icon, color_token, target_paise (nullable), target_date (nullable), linked_group_id (nullable), spend_mode (ask|auto|never), is_archived, sort_order`

**fund_entries**
`id, fund_id, type (deposit|withdrawal|spend|transfer_in|transfer_out), amount_paise (always positive), occurred_at, transaction_id (nullable), counterpart_fund_id (nullable), note, created_at`

**sync_state**: `key, value`. Holds the IMAP last UID per mailbox, the last SMS id imported and similar cursors.

Write migrations from day one (`schemaVersion` + step migrations). Never use destructive migrations.

---

## 5. Ingestion

### 5.1 Notification listener (Kotlin)

- `LedgerNotificationListener : NotificationListenerService`.
- **Package allowlist**, configurable from Settings and stored in SharedPreferences so Kotlin can read it without Dart. Default candidates (verify package names on device):
  GPay `com.google.android.apps.nbu.paisa.user`, PhonePe `com.phonepe.app`, Paytm `net.one97.paytm`, CRED `com.dreamplug.androidapp`, Gmail `com.google.android.gm`, plus the user's bank and card apps (added in onboarding from a list of installed apps).
- On `onNotificationPosted`, extract `EXTRA_TITLE`, `EXTRA_TEXT`, `EXTRA_BIG_TEXT` and `EXTRA_TEXT_LINES`, and use the most complete one. Skip group-summary notifications and ongoing notifications.
- Compute a hash of `(package + normalized text + 2-minute time bucket)` to skip repost spam.
- Insert into `raw_inbox` and enqueue a WorkManager expedited one-off `process_inbox` with `ExistingWorkPolicy.APPEND_OR_REPLACE`.
- `onListenerDisconnected` → `requestRebind`. Also expose `isListenerEnabled()` over the method channel.

### 5.2 SMS (Kotlin)

- `SmsReceiver` for `SMS_RECEIVED`. Multipart messages are concatenated by sender + timestamp. Insert into `raw_inbox` and enqueue `process_inbox`.
- **Historical import** (method channel): read the `content://sms/inbox` cursor from `sync_state.last_sms_id` and filter senders by bank-style IDs (`XX-HDFCBK`-style regex `^[A-Z]{2}-[A-Z0-9]{6}`, plus user-added senders). Run it on first launch to bootstrap months of history.

### 5.3 Parsers (Dart, the core of the app)

```dart
abstract class TxnParser {
  String get id;                       // e.g. "sms.hdfc.upi_debit.v1"
  bool canHandle(RawEvent e);          // cheap origin/keyword check
  ParsedTxn? parse(RawEvent e);        // null = not a transaction (OTP, promo, balance alert)
}

class ParsedTxn {
  final Direction direction;
  final int amountPaise;
  final DateTime occurredAt;
  final String? accountLast4;
  final InstrumentHint instrument;     // bank|credit_card|wallet|unknown
  final String? merchantRaw;
  final String? vpa;
  final String? refNo;                 // UPI RRN (12 digits) or similar
  final bool looksLikeCardBillPayment; // CRED, BBPS, BillDesk, "payment received towards your card"
  final bool looksLikeRefund;
  final int? availableBalancePaise;    // if the message includes it
}
```

- The registry tries parsers in priority order. The first non-null result wins. Record `parser_id` on the raw event.
- An explicit **ignore list** comes before parsing: OTPs, promos, "Avl bal" only, EMI offers, payment reminders, and "will be debited" mandate pre-alerts (must not become transactions).
- Parse amounts robustly: `Rs.`, `Rs`, `INR`, `₹`, with or without commas, with or without decimals.
- Parse dates in the formats `dd-MM-yy`, `dd-MMM-yyyy`, `dd/MM/yyyy` and `yyyy-MM-dd`. If there's no date, use `received_at`.
- **Fixture-driven development.** Every parser has a test file iterating over `test/fixtures/<parser_id>/*.txt`, each with an expected JSON alongside. Before writing a parser, ask the user for 3–5 real (anonymised) samples of that message type. Don't write a parser without samples.
- `features/debug_inbox` shows raw events with status `failed`/`pending`/`ignored`, filterable by origin. This is the user's tool for finding unhandled formats and sending samples. Build it early (M2).

### 5.4 Email (IMAP, Dart)

- Setup screen: email, host (default `imap.gmail.com:993`) and an app password (the user creates one in their Google account; the screen links instructions in plain text). Store the password in secure storage.
- WorkManager periodic `imap_poll` every 15 minutes with a network-connected constraint.
- Search `UID > last_uid` within a configurable list of sender addresses (bank/card alert senders). Fetch `text/plain`, falling back to HTML → text. Insert into `raw_events` with `source=email`.
- On first setup, offer a backfill for the last 90 days.
- Email parsers follow the same contract as §5.3, with their own fixtures.

### 5.5 Statement import (manual)

- Import through the Android share sheet ("Share to Ledger") or a file picker.
- Store the PDF password per account in secure storage (card statement passwords are usually derived from name and DOB; the user enters theirs once).
- Use a per-issuer line parser to get `[date, description, amount, Dr/Cr]` rows.
- The **Reconciler** matches statement rows to existing transactions (amount exact, date ±2 days, fuzzy description). It produces three lists: matched, missing in app (offer to add) and in app but not in statement (flag). The user confirms in a review screen.

---

## 6. Processing pipeline (Dart)

Runs in `process_inbox`, after `imap_poll` and on app resume. It's a single serialised processor with a DB-level lock row, so it never runs concurrently.

1. **Drain** `raw_inbox` → `raw_events` (dedupe on `content_hash`).
2. **Parse** each pending raw event.
3. **Dedup**: decide whether a ParsedTxn is a new transaction or another sighting of an existing one.
   - Strong match: same `refNo` → same transaction.
   - Otherwise: same amount, same direction, same account (last4 match, or either side unknown) and `|Δt| ≤ 10 min` → same transaction.
   - On a match, attach the raw event via `transaction_sources` and **enrich** any null fields (e.g. the notification had the merchant, the SMS had last4). Never overwrite `user_edited` fields.
4. **Resolve account** by last4 and instrument hint. An unknown last4 creates a draft account that goes to the Review queue.
5. **Categorize** (§7).
6. **Transfer matching** (§6.1).
7. If the category is still null or confidence is under 60, post a **sticky categorisation notification** (§7.4) that stays until the user picks a category.

### 6.1 Transfer matcher

- **Credit card bill:** a debit on a bank account with `looksLikeCardBillPayment` (or the merchant matches CRED/BBPS/BillDesk/the issuer name/the card last4) pairs with a credit on the card account of the same amount within 5 days. Mark both `kind=transfer` and create a `transfer_links(type=cc_bill)`. If only the bank side exists, still mark it a transfer when the CC account is identifiable. Keep it in the Review queue until the card-side credit is seen or the user confirms.
- **Self-transfer:** a debit on own account A and a credit on own account B with the same amount within 30 minutes, or a counterparty VPA on the user's list of own VPAs (set in Settings).
- **Wallet top-up:** debit to Amazon Pay/Paytm Wallet/etc. becomes a transfer into a wallet account.
- **Refund:** a credit from a merchant that has a prior debit of ≥ the amount within 60 days becomes `kind=refund`, linked to the original. It reduces spend in that category for the month of the original.
- **Cashback** is `kind=cashback` and is excluded from income.
- All automatic links can be undone from the transaction detail screen.

### 6.2 Shared credit limits (credit lines)

Several cards can draw on **one credit limit**: an add-on card (Axis Scapia 6478 with add-on 3101, whose SMS carry one falling "Avl limit" series), a RuPay/UPI variant of a card (HDFC Pixel Play 2809 and 6366), or a virtual card. Each card stays its own account, so spend per card is still visible, and they join one **credit line**.

- **Shared:** limit, available limit, statement day and due day belong to the line. Outstanding for the line = the sum of its cards' outstanding. Limit used = line outstanding ÷ line limit. Spend on any member card lowers the line's available limit, and a bill payment to any member card (or one naming only the product, §5.3 card products) reduces the line.
- **Available limit from messages:** parsers capture `availableLimitPaise` when a message states it ("Avl limit: INR 53690.35", "YOUR AVAILABLE LIMIT IS RS. 19874.95"). The latest value across the line's cards corrects the computed available limit, the same way `availableBalance` corrects bank balances. If a card has no limit set, `outstanding + available` gives an estimate, shown as "≈".
- **Suggesting a line:** when two cards from the same issuer report available limits that form one series (each message's limit equals the previous one from either card minus the new spend, within ₹1), the Review queue offers "These cards share a limit: combine?". It's never automatic: the user confirms.
- **Managing it:** a card's edit screen has "Shares a limit with…". Pick another card to create a line (or join its line), set the shared limit, statement day and due day once, and "Stop sharing" to leave. The last card leaving deletes the line. Transactions never move between accounts.
- **Transfer matching (§6.1):** a bill payment matches the line, not only the exact card number: the bank-side debit pairs with a credit on any member card within 5 days.
- **Statements (§5.5):** a statement covers the line. Reconcile against the transactions of all member cards.
- **Privacy (§8.11):** the line's limit, available limit and outstanding are masked like every card amount.

**Spend definition** used everywhere: `sum(debits where kind=expense and category.counts_as_spend) − refunds`. Card swipes count at swipe time. Bill payments never count.

---

## 7. Categorization

### 7.1 Normalisation (`normalize.dart`)
Lowercase. Strip the `upi/`, `upi-`, `pos `, `ecom ` prefixes, RRNs/long digit runs, `pvt ltd`, `private limited`, `ltd`, `llp`, `india`, trailing city names, `*` and anything after it. Collapse whitespace. Pull the VPA handle out separately.

### 7.2 Resolution order
1. **User rules** (`merchant_rules.origin = user`), highest priority first.
2. **VPA rules**: the handle prefix before `@` is highly stable for big merchants.
3. **BBPS biller names**: utility payments arrive with clean biller names (TPDDL, BSES Rajdhani/Yamuna, IGL, MNGL, Adani Gas, Delhi Jal Board, …).
4. **Seed dictionary** (`seed_rules.dart`), in contains/prefix/regex form, ~250 entries at launch. Minimum coverage:
   - Food: zomato, swiggy, eatsure, dominos, mcdonalds, kfc, burger king, starbucks, third wave, blue tokai, chaayos
   - Groceries: blinkit, grofers, zepto, instamart, bigbasket, bbnow, dmart, jiomart, reliance fresh, more retail, natures basket
   - Shopping: amazon (non-pay), flipkart, myntra, ajio, nykaa, meesho, croma, reliance digital, decathlon, ikea, tata cliq
   - Transport: uber, ola, rapido, namma yatri, irctc, dmrc, metro, fastag, redbus
   - Fuel: iocl, indian oil, hpcl, bpcl, shell, nayara
   - Electricity: tpddl, tata power, bses, msedcl, bescom, adani electricity
   - Gas: igl, indraprastha gas, mngl, maharashtra natural gas, adani total gas, gujarat gas
   - Mobile & Internet: jio, airtel, vi, vodafone idea, bsnl, act fibernet, hathway, excitel
   - Subscriptions: netflix, spotify, youtube premium, google play, apple.com/bill, hotstar, jiohotstar, prime video, sony liv, zee5, claude, openai, github, notion, figma
   - Health: apollo, 1mg, tata 1mg, pharmeasy, netmeds, practo, medplus, cult.fit
   - Travel: makemytrip, goibibo, cleartrip, ixigo, indigo, air india, akasa, oyo, airbnb, booking.com
   - Fees & Charges: annual fee, late fee, gst on, finance charge, surcharge, forex markup
   - Investments: zerodha, groww, kuvera, coin, indian clearing corp, nps, ppf
5. **Learned merchant default**: once the user categorises a merchant, `merchants.default_category_id` is set.
6. **Fallback**: no category, confidence 0. It goes to the Review queue and a sticky notification that forces a choice (§7.4).

There's no LLM and no network categorisation.

### 7.3 Confidence
User rule = 100, learned merchant = 95, VPA/BBPS = 90, seed exact/prefix = 85, seed contains = 70, seed regex = 65.

### 7.4 Categorisation notification

> **Changed by user feedback, 2026-12-25.** The sticky version was annoying enough that the user force-stopped the app over it, which also stops SMS capture. Now: an ordinary notification, at most 3 at a time, each transaction announced **once**; a swipe or "Clear all" is final; no summary; a switch in Settings ("Ask about unknown payments"). Home's Review row remains. Buttons, wording, scope and the 48-hour limit below still apply; everything about being sticky, returning or a summary does not.

Every expense must end up with a category. When §7.2 can't guess one (no category, or confidence under 60), the app **makes the user choose** through a sticky notification that stays until a category is picked.

- **Sticky:** posted as an ongoing notification (`setOngoing(true)`, `FLAG_NO_CLEAR`, `setAutoCancel(false)`), so "Clear all" doesn't remove it. Android 14+ still lets users swipe ongoing notifications away, so each one also carries a `deleteIntent`. If it's swiped away while the transaction is still uncategorised, the next `process_inbox` run (or app resume) posts it again, and a swipe-away never counts as an answer. The notification goes away only when the transaction gets a category (from the notification, the Review queue or the detail sheet), or when it's deleted or hidden.
- **Content:** "₹240 · XYZ ENTERPRISES · HDFC ••1234" with up to 3 action buttons (the user's top-3 most-used categories in the last 30 days) and **"Other…"**. "Other…" opens the app straight on the category picker for that transaction, with "New category…" available (custom categories). Credits never show an amount, per §8.11: "Money received · XYZ · HDFC ••1234".
- **Effect of a choice:** it creates a user rule for that normalised merchant (§7.2) and re-categorises past uncategorised transactions from the same merchant. Their sticky notifications are cancelled too. Actions are handled in Kotlin → WorkManager → Dart, so this works without opening the app and from the cover screen (§8.8).
- **Volume:** at most 3 per-transaction notifications at a time, newest first. Beyond that, one sticky summary "5 transactions need a category" opens the Review queue. All of them share one notification group and channel ("Needs a category", importance default, no sound after the first).
- **Scope:** only expenses and fees. Transfers, card bill payments, refunds linked to an original, and cashback are never asked about. Only transactions from the last 48 hours notify. Older ones (a history import, an Axio import, a re-read after a parser update) go to the Review queue silently, so an import never floods the shade.
- **In the app:** while anything needs a category, Home shows a pinned Review row with the count (lime edge, §8.1). It can't be dismissed, only emptied.
- `POST_NOTIFICATIONS` is requested in onboarding. If it's denied, the pinned Review row is the only prompt, and Settings shows that notifications are off.

---

## 7A. Groups and Funds

Two features that sit on top of categories. Keep the terms distinct in code and UI:
- **Group** answers "how much did I spend on X?". It looks backward and aggregates transactions.
- **Fund** answers "how much have I set aside for X?". It looks forward and earmarks savings.

### 7A.1 Groups

A group is a named collection of spending that spans categories. Examples: **House** (Rent, Electricity, Gas, Water, Mobile & Internet, plus appliance purchases), **Travel** (Travel, plus cabs and food while on a trip).

**Membership** of a transaction in a group is computed:
```
(transaction.category ∈ group_categories  OR  include-override exists)
AND NOT exclude-override exists
```
- This allows one-off pulls. A ₹32,000 refrigerator is categorised Shopping but explicitly included in House. A Blinkit order doesn't become House just because Groceries is in it, unless the user adds Groceries.
- A transaction can belong to several groups (Travel and "Goa Mar 2027"). Group totals therefore **never sum to total spend**, so the UI must never show groups as shares of a whole (no stacked bars of groups).
- Only spend counts toward a group (the §6.1 spend definition): transfers never, refunds subtract.

**Two kinds**
- `ongoing`: House, Travel, Health. Reported per month or any date range.
- `event`: a trip or a wedding, with `starts_at`/`ends_at`. While `auto_tag_active` is on, **every new expense** gets an include-override for the event automatically (trip mode). A persistent low-key notification is shown while trip mode is on ("Goa Mar 2027 · ₹18,400 so far"), and it turns off at `ends_at`. Transactions can be removed from the event afterwards in one tap.

**UI**
- Group detail: total for the period, a 6-month trend (ongoing) or a running total by day (event), a breakdown by category inside the group (horizontal bars, §8.6), and the transaction list.
- Transaction detail gets a "Groups" row showing computed membership, with toggles to include/exclude.
- Multi-select in Activity has "Add to group…" and "Remove from group…".
- Budgets can be set on groups as well as categories ("House: ₹35,000/month").

### 7A.2 Funds (savings earmarks)

Funds are **virtual envelopes** on top of real money. They don't move money between bank accounts. They label part of the money as reserved: "₹20,000 of what I have is for travel, ₹10,000 is the medical fund."

**Balance** = `deposits + transfer_in − withdrawals − spend − transfer_out`.

**Actions**
- **Add money** (deposit): amount, date and note.
- **Take out** (withdrawal): releases money back to unallocated.
- **Move between funds**: a transfer pair, atomically.
- **Pay from fund** (spend): link an actual expense transaction to the fund. The expense still counts as normal spend in categories and groups, and the fund balance reduces. This is how "I saved for the trip, then spent it" works without double counting.

**Linking a fund to a group** (`linked_group_id`, `spend_mode`)
- `ask`: when a new expense joins the linked group, the sticky categorisation notification (§7.4) or the Review queue asks "Pay from Travel fund?" with Yes/No.
- `auto`: create the spend entry automatically, up to the fund's balance. If the expense exceeds the balance, take what's available and flag the remainder in Review.
- `never`: only manual linking.

**Unallocated money**
- `unallocated = Σ(usable money of bank + wallet + cash accounts) − Σ(fund balances)`. Credit cards are excluded because they're liabilities.
- **Reserve:** an account can have an amount that must stay in it, such as a bank's minimum balance (`accounts.reserve_paise`). `usable = balance − min(reserve, max(balance, 0))`, per account: an account holding less than its reserve has nothing usable, and the shortfall is not taken from other accounts. The account still shows its full balance, with the usable part under it. Metro cards have no reserve.
- **Below the reserve:** Review shows a card until it is answered or the money is back, and one notification says so without an amount (§8.11), again only after the account has recovered. It has its own Android channel.
- Show it at the top of the Funds screen. If it's negative ("you've earmarked more than you have"), show it in `caution` with one line of explanation. Never block the action.

**Targets**: optional target amount and date. Show a thin progress bar and "₹6,000/month to reach by Jun 2027" (computed from the remaining amount and the months left). No celebratory animations.

**Salary nudge**: when an income credit above a user-set threshold is detected, post a notification: "Salary received · Allocate to funds?" (no amount in the notification text, see §8.11). It opens an allocation sheet listing each fund with its suggested monthly amount pre-filled and editable, plus Confirm. It never allocates automatically.

**UI**
- Funds lives next to Accounts: the Accounts tab has a top segmented control, **Accounts | Funds**. The bottom nav is 4 tabs plus a centred add key (§8.4).
- **Funds list (layout "Your money, split", chosen 2026-12-20):** under the Accounts | Funds control, a hero amount (total money across funds and free money) over a stacked colour bar that splits it into each fund's colour plus the free portion, a short legend, the salary "Allocate" nudge card when relevant, then one raised card of fund rows: round coloured icon, name, subline (monthly plan or target), balance, and a thin progress bar in the fund's colour under the subline until the target is reached (a ring until 2027-01-01; the user found it out of place). Each fund has its own colour and icon. Mock: `.impeccable/mocks/screens/funds-b.html`.
- Fund detail (redrawn 2027-01-01: the user wanted no ring and no empty screen after one entry): a card in the fund's colour with its name, balance, what is left to go and a progress bar; **Add money / Take out / Move** keys; a card of facts that open the form (target, date, monthly amount, linked group, when it started); and a history list with an icon and the balance after each entry (deposits `+` in `positive`, spends and withdrawals in `textPrimary`). The salary allocation sheet has a stepper per fund pre-filled from each fund's monthly plan, the amount left unallocated, and Confirm (opened only after authentication).
- Home gets one compact row: "Funds · set aside · unallocated" (amounts masked by default, §8.11).

### 7A.3 Tests
- Group membership: category match, include override, exclude override, multi-group, refund in group, transfer never in group.
- Trip mode: auto-tagging starts and stops at the boundaries, and the notification lifecycle works.
- Fund balance arithmetic across all entry types. Move-between is atomic.
- `auto` spend mode with insufficient balance (partial plus flag).
- Unallocated with credit cards present (excluded) and when negative.
- Deleting or unlinking a transaction removes its fund spend entry and restores the balance.

---

## 8. Design system: read carefully

**Direction: "Big number".** Locked on 2026-12-20 from the user's references: Axio (Android), Dime (iOS) and CRED. Reference screenshots are in `docs/refs/axio/` and `docs/refs/dime/`; the agreed Home sketch is `.impeccable/mocks/decision/dime.html`. This section replaces the earlier flat, neutral-first rules.

The goal: a **rich, rewarding, dark app that is never daunting**. Think Dime's one big friendly number on Axio's dark card layout, with a touch of CRED's tactile depth. It must read at a glance as a multi-account expense tracker, and must **not** look like a spreadsheet, a bank app, or a generic AI-generated app.

### 8.1 Rules
- **Dark only for v1.** Near-black base, no light theme yet (revisit later).
- **One big number per screen** leads. Everything else supports it. Never more than a handful of figures competing in one view.
- **Raised surfaces.** Cards and pills use a 1px lighter top edge and a hard darker lower edge for tactile depth (the CRED feel). No blur, no glassmorphism, no soft drop-shadow glow, no gradient fills on cards or charts (a very subtle tint on a hero card is allowed).
- **Category colour lives on icons and chart marks**, on a dark round or rounded-square button, as in Axio and Dime. Never as a card background.
- **Lime is the only action colour**: active tab, primary action key, links like "Review". One filled lime key per screen at most.
- **Spending is not red.** Debits are plain text. Credits are green with `+`. A soft coral is used only for due or overdue states and never for ordinary spending.
- **Calm copy:** sentence case, no exclamation marks, no "Oops!", no scolding or alarm framing.
- **No emoji, no mascots, no illustrations** in empty states. Lucide icons only, in the category colour.
- Never ads, promos or upsell cards.

### 8.2 Colour tokens (dark)
```
bg             #121214   base
surface        #232127   cards
surfaceRaised  #2E2B34   icon buttons, inset rows, raised pills
edge           #34313A   1px borders
edgeLight      #3F3B47   top inner highlight on raised surfaces
edgeDark       #0A0A0B   hard lower edge on raised surfaces
textPrimary    #F3F2F5
textSecondary  #A9A6B0
textTertiary   #7D7A86
accent         #8EDB4B   lime: active, links, progress
accentFill     #C8F59C   filled primary key (text #0F2A0A)
positive       #17C964   credits and refunds only
caution        #F2837C   due and overdue only
```
**Category colours** (vivid on dark; icon glyphs, chart marks, and legend dots only): shopping `#1BB5D8`, food `#EC407F`, bills `#17C964`, transfers `#A83FD4`, entertainment `#6F86FF`, other `#FF7A1A`, investment `#7F95A6`; extend the set for the remaining categories in the same saturation range. Account cards may use a muted bank-brand tint.

Define tokens in `ui/theme/tokens.dart` as a `ThemeExtension`. **No hex literals outside the tokens file.** Add a lint/test that greps `lib/features` for `Color(0x` and fails.

### 8.3 Typography
- **Geist** for everything. Amounts also use Geist with **tabular figures** (`FontFeature.tabularFigures()`) so columns align. No mono face.
- Scale (sp): Hero amount 54/60 w300, letter-spacing -2 · Display 30/36 w700 · Title 20/26 w700 · Headline 16/22 w600 · Body 15/20 w400 · Label 13/18 w500 · Caption 12/16 w400.
- List amounts are w700. Secondary text uses `textSecondary`.
- Amounts use the `en_IN` format: `₹1,23,456`. Show paise only on the detail screen and where non-zero.

### 8.4 Layout and shape
- 4pt grid. Screen horizontal padding 16 (user, 2026-12-23). Section gap 24.
- Radii: cards 24, icon tiles 14 (rounded square) or full circle, pills 20, primary add key 18, inputs 14.
- Lists live inside a raised card, rows separated by a hairline, 64dp row height, round icon button on the left, merchant over caption (time, account), amount right.
- Day headers inside the card (Home, Income): "Today" with the day's total right-aligned in `textSecondary`. **Activity** (user request, 2026-12-23, after Axio) has a scrolling row of monthly columns on top instead, and one flat card of rows with the date and a direction mark at the right.
- Home leads with a month pill (top right), the big **spent this month** number with income and net underneath (masked by default, §8.11), a daily bar strip, a stacked category colour bar with legend, then lists.
- Bottom navigation: **4 tabs plus a centred add key**, two tabs on each side so the bar is symmetric: Home, Activity, [add], Insights, Accounts. The add key is a raised lime key, slightly proud of the bar. Active tab in `accent`. Funds is reached from the Accounts tab (segmented control **Accounts | Funds**).
- **Account cards (Axio/CRED style):** bank, wallet and cash accounts are split cards: a muted bank-tint panel on the left with a monogram tile, the account name and last 4 digits, and a light panel on the right with the balance in dark ink, an open-account arrow chip, the last-updated time and a refresh icon. Credit cards are full blue card visuals with a chip, masked number `XXXX XXXX XXXX 2809`, outstanding amount, a limit-used bar, and "Due in N days" (coral). Real bank, network and shop logos are used wherever there is one (user, 2026-12-25; it used to say monograms only), see `lib/domain/brands.dart`. Cards swipe horizontally on Home and stack vertically on Accounts.
- Accounts (cards for bank, savings, credit card with due date) sit one tab away and as a compact strip further down Home; they are never hidden from the first scroll.

### 8.5 Motion
150-250ms, `Curves.easeOutCubic`. Fades, short slides, and a pressed-in effect on raised keys (the lower edge collapses). No bounce or spring, **except on the Add screen** (user, 2026-12-25: "something to make this thing fun"): typed digits pop in and tumble out, keys squash and spring back, a refused key shakes the amount, the saved amount flies off, and Home's total rolls. Respect the system "remove animations" setting. Numbers may count up once on first load.

### 8.6 Charts
- Home: 30 rounded daily bars (8px wide), muted violet-grey for past days, `accent` for today, no axis lines.
- Home and Insights: one **stacked category colour bar** (12px high, rounded) with a short legend of the top three.
- Insights: category rows with a coloured round icon, amount, and a thin progress bar when a budget is set. Budget progress may use a ring. Avoid pie charts with many slices.
- Month trend: 6 rounded columns, current month in `accent`.

### 8.7 Components to build first (`ui/widgets`)
`AmountText`, `HeroAmount`, `RaisedCard`, `RaisedPill`, `AddKey`, `CategoryIconButton`, `TxnRow`, `DayHeader`, `StatChip`, `DailyBars`, `StackedColourBar`, `AccountCard`, `CreditCardCard` (shows outstanding and due date), `DueRow`, `SectionHeader`, `EmptyState` (one line plus one text button), `SheetScaffold`, `SourceStatusRow`.

Golden-test every one of these, including at font scale 1.3.

### 8.8 Galaxy Z Flip specifics
- Test at the unfolded inner display size and respect hinge-safe layouts. Use `MediaQuery.displayFeatures`, avoid placing key controls across the fold in tabletop/Flex mode, and keep the main screens single-column.
- **The app must run well on the cover screen.** The cover screen is a first-class target, not an afterthought, and the app must be fully usable there without unfolding the phone.
  - Don't hardcode cover-screen dimensions. Lay out from `MediaQuery`/`LayoutBuilder` constraints so the same screens adapt to the small, nearly square cover display and the large inner display. Verify the real cover size on the device.
  - Handle the transition between cover and inner display (fold/unfold) without losing state, scroll position or an open sheet, and without restarting the process or background work.
  - Keep touch targets at 48dp or more, with no controls that depend on hover or tiny precision taps. Text stays at the §8.3 scale and must not clip at the system font scale (test at 1.3).
  - Prioritise glanceable use on the cover: Home's month-to-date spend, the Review queue count, and one-tap categorisation must be reachable without horizontal scrolling or clipped content. Long lists (Activity) stay single-column. Bottom sheets must fit the shorter height and scroll internally.
  - Sticky categorisation notifications (§7.4) must work from the cover screen without opening the app.
  - Check app-wide: the bottom nav, the transaction detail sheet, and the onboarding/permissions checklist must render cleanly on the cover screen.
  - Samsung may restrict which apps run on the cover screen by default; the permissions checklist (§9.1) should include the cover-screen app allowance step (Settings, then Advanced features, then Labs / "Cover screen apps" or the equivalent on this One UI version, shown as text if it can't be deep-linked).

---

### 8.9 Haptic feedback (required)
The app **must** give haptic feedback on meaningful interactions. It is part of the tactile feel and is not optional polish.
- Use Flutter's built-in `HapticFeedback` (`package:flutter/services.dart`); no new dependency. Wrap it in one `Haptics` helper in `ui/` so every call goes through a single place and can be switched off.
- Map by meaning: `selectionClick` for tab changes, segmented controls, chips, toggles and pickers; `lightImpact` for keypad digits and row taps; `mediumImpact` for the primary add/confirm key and pull-to-refresh release; a distinct confirm pattern (two quick light impacts) for success such as categorising, linking a transfer, or saving; `heavyImpact` only for destructive confirmations such as deleting or hiding.
- The raised keys' press-in animation (§8.5) and the haptic fire together on touch-down, not on release.
- Never buzz on passive events: background captures, scrolling, or incoming notifications handled in the app.
- Respect the system "Touch feedback / vibration" setting, and add a **Haptics** switch in Settings (default on).
- Haptics work from the cover screen and the inner display alike.

### 8.10 Home screen widgets (required)
Android home screen widgets, modelled on Dime's widgets, in the same dark raised style (28dp corners, `surface` fill, 1px edge, lime action key). Reference: `docs/refs/dime/8.png`; mock: `.impeccable/mocks/screens/widgets.html`.
- **Budget ring (2x2):** one category budget as a ring with the amount left and the percentage spent.
- **Spent this month (2x2):** the big spend figure plus the 3 most recent transactions with category-colour ticks. Widgets never show balances, income or net (§8.11).
- **This week (4x2):** week-to-date spend, 7 daily bars with the average dashed and today in lime, a stacked category bar with a 3-item legend, and a lime **+ Add expense** key.
- **Quick add (4x1):** a lime **+ Add expense** key and a **N to review** pill.
- Tapping **+ Add expense** opens the Add screen directly on the keypad; the review pill opens the Review queue. Widgets update after each processed capture and at midnight, and show the same numbers as the app (spend definition §6.1).
- Widgets use no network and never show raw message text. Amounts can be hidden when the device is locked (a Settings switch).
- **Dependency:** building these in Flutter needs a widget bridge (`home_widget`) plus native Kotlin Glance/RemoteViews layouts. Approved by the user on 2026-12-20.
- Android has no lock screen complications like Dime's iOS ones; skip those.

### 8.11 Privacy: balances hidden by default (required)
The owner does not want income, net or balances visible in public. Sensitive amounts are **masked by default** and shown only after the user presses an eye button and authenticates.
- **Masked (default):** account balances, credit-card outstanding and minimum due, credit limit amounts, income (including income transactions in Activity), the net figure, fund amounts and the free/unallocated amount, and any amount in a due or allocation row. Masked text reads `₹•••••` in the same size and weight so layouts don't jump.
- **Always visible:** spending totals (the Home hero is "Spent this month"), each expense transaction amount, budget progress, percentages and ring/bar proportions, due dates and "due in N days".
- **Reveal:** an eye button (raised round chip) on Home, Accounts and Funds. Press it, authenticate with the system biometric prompt (fingerprint, with device PIN or pattern as the fallback), and all masked amounts on every screen show at once. The eye turns lime.
- **Re-mask:** when the app goes to the background, the screen turns off or locks, or after 2 minutes idle. There is no "stay revealed" setting in v1.
- **Surfaces that can't authenticate stay masked for ever:** home screen widgets never show balances, income or net (§8.10); notifications never contain income or balance amounts (the salary nudge says "Salary received", not the amount); the recent-apps preview is hidden with `FLAG_SECURE` set from Kotlin on the main activity (no screenshots of the app either; Settings can allow them).
- **Sheets that need numbers** (allocate salary, fund detail, account detail, add money) open only after authentication.
- **Dependency:** the biometric prompt needs `local_auth`, Approved by the user on 2026-12-20. Haptics (§8.9) confirm a successful reveal with the success pattern and a failed attempt with a heavy impact.
- Settings: toggle for masking (default on), idle timeout is fixed, and a switch to allow screenshots (default off).

## 9. Screens

1. **Onboarding / Permissions.** A checklist with live status: Notification access, SMS, Post notifications, Battery optimisation exemption, Samsung "Never sleeping apps" (deep-link to Device Care where possible and show the steps as text otherwise). Then add accounts (bank, card, wallet, with last4 and statement/due days for cards), pick bank/card apps to listen to, and run the SMS history import.
2. **Home.** Month pill, the big **spent this month** number (Hero) with income and net beneath it (masked by default, §8.11), an eye button to reveal, a 30-day bar strip, a stacked category colour bar with legend, "Needs review (n)" as a single row if n > 0, an Accounts strip (bank and credit-card cards with outstanding and due date; cards on a shared credit line appear once, as the line, §6.2), then the recent transactions card (§8.4).
3. **Activity.** Infinite list grouped by day, a search field (merchant, note, amount) and filter pills (account, category, kind, date range).
4. **Transaction detail** (a full page since 2026-12-23, after Axio: one tinted hero card with merchant, amount, category and time; the account with a "counts" switch; notes; then the reference number and the source messages word for word, with every amount but the transaction's own masked until revealed). Amount, merchant, date and time, and account, all editable. Category picker. Groups row (computed membership plus include/exclude toggles). "Paid from fund" row. A "Apply to all from this merchant" toggle (creates a user rule). Kind (expense/transfer/refund/…). Link/unlink transfer. Note. Hide. A **Sources** section listing each raw event that contributed, with its full text, for trust and debugging.
5. **Accounts.** Shown as Axio/CRED-style cards (see §8.4): a vertical list of **split cards** for bank, wallet and cash accounts, and a real **credit-card card** for each credit card. Bank and wallet balances (derived from opening balance plus transactions, corrected by the latest `availableBalance` seen in a message). Cards show outstanding, available limit, statement date and due date, with "due in N days" in `caution` when ≤ 5 days, or "bill paid" once the bill due next is paid in full. Cards on one **credit line** (§6.2) are drawn as one credit-card card for the line: combined outstanding, the shared limit-used bar and due date, and a row of member chips ("••6478 ₹12,400 · ••3101 ₹2,100", masked by default). Tapping a chip filters Activity to that card.
6. **Insights.** Month selector with a segmented control for **Categories | Groups**: category breakdown bars, group totals (listed, not as shares of a whole), 6-month trend and budgets for categories and groups (progress as a thin bar that turns `caution` only when over). Tapping a group opens group detail (§7A.1).
6a. **Groups management** (from Insights). Create or edit a group, pick member categories, set kind (ongoing/event) with dates, and toggle trip mode.
6b. **Funds.** Described in §7A.2.
7. **Review queue.** Uncategorised transactions, low-confidence ones, unknown accounts, unconfirmed CC bill matches and probable duplicates. Each has inline one-tap resolution.
8. **Sources** (in Settings). Per source: enabled state, **last event received** time and the count over the last 7 days. If the notification listener is silent for more than 24 hours while it's enabled, show a `caution` row with "Re-enable". The same check runs in `daily_maintenance` and posts a notification. This is how background death gets caught.
9. **Rules.** List, search, edit and delete user rules, plus a seed rules viewer (read-only).
10. **Debug inbox.** Described in §5.3.
11. **Settings.** IMAP setup, own VPAs, allowlisted apps, budgets, categories (rename, recolour from the palette, reorder), encrypted backup/restore, and CSV export.

---

## 10. Backup

- **Export:** one file locked with a user password, written by SQLCipher (`sqlcipher_export`), with every table and the vendor pictures. Saved to a file the user creates via SAF (Drive included). See `docs/superpowers/specs/2026-12-26-backup-design.md`.
- **Import:** pick the file, enter the password, see what is in it, validate the schema version, swap the DB at the next start (migrating if needed) and keep the old one.
- **CSV export** of transactions for any date range.
- A weekly automatic backup to that same file is a toggle, on after setup.

---

## 11. Background tasks

| Task | Trigger | Work |
|---|---|---|
| `process_inbox` | expedited one-off, enqueued by Kotlin on capture, plus on app resume | §6 pipeline |
| `imap_poll` | periodic 15 min, network required | fetch new mail → raw_events → `process_inbox` |
| `daily_maintenance` | periodic 24 h | source health check, retry failed parses with the current parsers, CC due-date reminders (3 days and 1 day before), prune drained inbox rows |

All tasks must be safe to run twice and safe to be killed mid-way (transactions per batch).

---

## 12. Milestones

Each milestone ends with working, tested code and a short note in `CHANGELOG.md`.

**M0: Scaffold and design system**
Flutter project, package id, flavors not needed. Bundled fonts, tokens, theme (light/dark), all §8.7 components with golden tests, and a "Kitchen sink" debug screen rendering every component. The hex-literal lint test is in place.
*Accept:* the kitchen sink looks right on the device, on both the inner display and the cover screen, and matches the agreed Home sketch (§8); every interactive widget fires the right haptic (§8.9).

**M1: Data layer and manual entry**
Drift schema, SQLCipher with the key in secure storage, migrations scaffold, repositories, Money type, seed categories. Accounts CRUD, manual transaction entry, the Activity list and the transaction detail sheet.
*Accept:* add accounts and transactions by hand. Data survives an app restart and is unreadable without the key.

**M2: SMS capture, parser framework and debug inbox**
Kotlin SMS receiver, raw_inbox, method channel, WorkManager `process_inbox`, the parser contract and registry, the ignore list, historical SMS import, the debug inbox, and fixture test harness. **Ask the user for SMS samples** for their banks and cards, then write the parsers.
*Accept:* historical import produces correct transactions for the sample formats, and unknown formats show up in the debug inbox.

**M3: Notification listener**
Kotlin listener, allowlist, rebind, permission status, and the Sources screen with last-seen health. **Ask for notification samples** (screenshots or text) from GPay, PhonePe, the bank app and the card app.
*Accept:* a sub-₹500 UPI payment appears within seconds with no SMS.

**M4: Dedup and categorisation**
Dedup engine with enrichment, normalisation, seed rules, user rules, learned merchants, confidence, the sticky categorisation notification (§7.4) and the Review queue.
*Accept:* one payment seen via notification, SMS and email gives exactly one transaction with 3 sources. Zomato/Blinkit/TPDDL/IGL/MNGL categorise correctly with zero taps. An unknown merchant raises a sticky notification that survives "Clear all", comes back after a swipe-away, and goes away only when a category is chosen (from the notification, without opening the app). A history import raises no notifications.

**M5: Transfers and credit cards**
Transfer matcher (CC bill, self, wallet, refund, cashback), the spend definition applied in all aggregates, card account balances and due dates, **shared credit lines (§6.2)** with available limit from messages and the "share a limit?" suggestion, and undo for links.
*Accept:* a month with card swipes and a card bill payment shows spend equal to the swipes only, and the bill payment appears as a transfer. With Axis 6478 and add-on 3101 on one line, spends on either card lower one available limit that matches the latest "Avl limit" in the SMS, the line shows one due date, and a bill payment to 6478 clears outstanding for both.

**M6: Email (IMAP)**
Setup screen, secure storage, poll task, 90-day backfill and email parsers. **Ask for email samples.**
*Accept:* email-only transactions are captured and email duplicates merge into existing transactions.

**M7: Home and Insights**
Home screen, Insights, charts per §8.6, budgets, and the home screen widgets (§8.10, after approval of the widget dependency).
*Accept:* the numbers reconcile with Activity filters, and charts follow §8.6 exactly.

**M7A: Groups and Funds**
Schema for groups, overrides, funds and fund entries. Group membership resolver, event groups with trip mode, group budgets. Funds CRUD, deposit/withdraw/move/spend, linked-group spend modes, unallocated computation, salary nudge and the allocation sheet. Seed two example groups (House, Travel) on first run, both editable and deletable.
*Accept:* all §7A.3 tests pass. With House = Rent + Electricity + Gas + Mobile & Internet plus one included appliance purchase, the House total for the month is exactly right. A trip-mode event captures every expense in its window and nothing outside it. Spending ₹8,000 on a trip with Travel fund `ask` mode reduces the fund by ₹8,000 after one tap, and category spend still shows the ₹8,000.

**M8: Statements, backup and polish**
Statement import and reconciler, encrypted backup/restore, CSV export, daily maintenance, onboarding flow and an empty-state pass.
*Accept:* importing a real card statement reconciles with ≥95% auto-match, and restoring a backup on a fresh install reproduces the data exactly.

---

## 13. Testing requirements

- `domain/` has ≥90% line coverage. Every parser is fixture-tested, including negative fixtures (OTPs, promos, mandate pre-alerts must return null).
- Dedup has table-driven tests: same RRN across sources, time-window edges, unknown last4, and two genuinely separate identical-amount payments 11 minutes apart (must stay separate).
- The transfer matcher has scenario tests for every §6.1 rule and for undo.
- Spend aggregation tests cover refunds that cross months and card swipes plus bill payment.
- Golden tests run for the §8.7 components, including at font scale 1.3.
- `reprocess(fromDate)` is tested for idempotency: running it twice changes nothing.

---

## 14. Working rules for Claude Code

- Work milestone by milestone. At the end of each, summarise what was built, what was tested and what you need from the user (samples, decisions).
- Ask before adding any dependency not listed in §1.
- Don't add network calls beyond those `CLAUDE.md` lists. Don't add analytics, crash reporting or any SDK that phones home.
- Don't relax the §8 design rules to save time. If a Material default introduces its own elevation, surface tint or ripple colour, override it in the theme so depth comes only from the §8.1 raised-surface recipe.
- Keep `domain/` free of Flutter imports.
- When a real-world message doesn't parse, never "fix" it by loosening a regex until it matches everything. Write a specific parser version and a fixture.