# LEDGER: handoff log for Phoebe

This file is the memory of the project. Whoever (human or agent) works next
reads it **first**, does the next task, and updates it **last**. Conversation
context does not survive; this file does.

Last updated: 2027-01-01 (0.1.5 released). Update the date each time.

## How to resume (do this every session)

1. Read this file, then `CLAUDE.md`, then the sections of `plan.md` for the
   milestone you are about to work on. `plan.md` is the source of truth for
   behaviour; `PRODUCT.md` for product facts; §8 of `plan.md` for the design.
2. `git log --oneline -10` and `git status` to see where the last session stopped.
3. Run `flutter analyze && flutter test`. Both must be clean before you start.
   If not, fix that first.
4. Pick the first unchecked item under "Current milestone". Do it, test it.
5. Update this file (tick boxes, add to the decision log, note blockers), add a
   `CHANGELOG.md` entry when a milestone ends, then commit.
6. Repeat until the milestone's acceptance criteria are met, then move to the
   next milestone. Keep going until M8 is done or you are blocked on the user.

## Status

| Milestone | State |
|---|---|
| M0 Scaffold and design system | Done, except the on-device check (see blockers) |
| M1 Data layer and manual entry | Done in code and tests; Android debug APK builds (2026-12-22); on-device check pending |
| M2 SMS capture, parser framework, debug inbox | **In progress.** 20 HDFC + 6 Axis parsers, dedup, linked cards, auto-created accounts; on-device check with the user pending |
| M3 Notification listener | Capture done (2026-12-26), off until the user allows it. Parsers need the samples it collects |
| M4 Dedup and categorisation | **Code and tests done**; notifications never run on a phone yet (checklist below) |
| M5 Transfers and credit cards | **Code and tests done**; checking on the phone (checklist below) |
| M6 Email (IMAP) | **Done in code and tests** (2026-12-25), installed; user to connect their mailbox (checklist below) |
| M7 Home and Insights (and widgets) | **Done in code and tests** (2026-12-25); widgets drawn on the phone, not yet placed by the user |
| M7A Groups and Funds | **Done in code and tests** (2026-12-25); user to try |
| M8 Statements, backup, polish | Backup done in code and tests (2026-12-26). Statements need a real card statement |

## Current milestone: M2 (SMS capture, parser framework, debug inbox)

Plan §12 M2, §5.2, §5.3, §6, §11. Acceptance: historical import produces
correct transactions for the sample formats, and unknown formats show up in
the debug inbox.

- [x] Parser contract: `lib/domain/parsing/` (`RawMessage`, `ParsedTxn` +
      `InstrumentHint`, `TxnParser`, versioned ids `<source>.<sender>.<format>.vN`
      checked by the registry).
- [x] Extractors (`extract.dart`): `amountsInPaise` (Rs/Rs./INR/₹, commas,
      ≤2 decimals, never double), `parseDateIst`/`findDateIst` (the four §5.3
      formats, impossible dates rejected), `occurredAt` (same day keeps the
      received time, a future date is not trusted).
- [x] Ignore list (`ignore.dart`): `ignore.future_debit.v1` ("will/to/shall be
      (auto-)debited"), `ignore.otp.v1` (OTP words with no past-tense money verb).
      Deliberately nothing else; promos and balance-only alerts land in the
      debug inbox until real samples justify a rule.
- [x] Registry: ignore, then first parser wins; throw / zero amount / no
      match => `Unhandled`, never a crash. `parsers/all.dart` is **empty**.
- [x] Content hash: pure-Dart SHA-256 (no `crypto` dep) over source, sender,
      sent timestamp, title, whitespace-collapsed body.
- [x] `RawEventsRepository`, `TransactionsRepository.addParsed`,
      `InboxProcessor` (drain, per-event transaction, lock row in `sync_state`,
      `reprocess(from)`, `reprocessOne`, idempotent; unknown/ambiguous/missing
      last4 stays `failed`).
- [x] Fixture harness: `test/fixtures/README.md`, `test/helpers/fixtures.dart`,
      `test/domain/parsing/fixtures_test.dart` (parser without fixtures fails,
      orphan folder fails, `_negative/` must never parse).
- [x] Kotlin: `capture/RawInbox.kt`, `SmsReceiver.kt`, `SmsFilter.kt`
      (`^[A-Z]{2}-[A-Z0-9]{6}` + user senders in SharedPreferences),
      `SmsHistory.kt`, `InboxWork.kt`; SMS channel in `MainActivity`;
      manifest permissions + receiver. **Android debug APK builds.**
- [x] Dart side: `platform/raw_inbox_sqlite.dart`, `platform/sms_bridge.dart`,
      `data/inbox/sms_import.dart` (cursor `last_sms_id`), `background/`
      (workmanager entrypoint, `process_inbox` + 15-min periodic safety net),
      processing on app start and resume.
- [x] Debug inbox screen (Unhandled | Ignored | All, sender chips, sheet with
      Copy message / Try again), reachable from Settings > Developer. Settings
      > Capture: Allow SMS access, Import past bank SMS.
- [x] SMS pulled over adb (user approved, 2026-12-22): 2,992 HDFC messages
      2023-07..2026-12. **20 parsers** in `parsers/hdfc/`, 3-4 anonymised
      fixtures each, 16 negative fixtures. New ignore rules: promo sender
      (`-P`), future deduct, declined, statement, no rupee amount.
- [x] **Dedup pulled forward from M4** (`domain/dedup/dedup.dart`): same ref
      => same; same format twice => different; else 10 min (card bill
      credits: 5 days). Merges enrich empty fields, never user-edited ones.
- [x] **Schema v2**: `account_cards` (data class `LinkedCard`) links debit
      cards to a bank account; "Debit card last 4" in the account form.
      Migration test added. Saving an account re-reads failed events; a
      changed parser set (`sync_state.parser_set`) does too.
- [x] Local-only checks (gitignored `test/_local/`, need
      `PHOEBE_SMS_JSON=<dump>`): `coverage_test`, `pipeline_test`,
      `bless_test` (fills fixture `expect` for human review). Real dump
      result: 2991 events -> 1206 txns (100 triple, 52 double merges),
      890 ignored, 643 failed (mostly 2023-24 formats).
- [ ] Parsers for 2023-mid-2024 formats (~450 msgs): "Money Transfer:Rs",
      "Amt Sent Rs", "HDFC Bank: Rs. credited to a/c", "Used Rs On HDFCBank
      Card", "HDFC Bank: Rs debited", "Alert!You've spent". Also UPI LITE
      top-up, UPI reversal on credit card (no last4; match original by UPI
      ref in M5), old PIXEL messages with `<last 4 digits>` placeholder.
- [ ] On device (app installed 2026-12-22, user doing it): grant SMS, import history, check the debug inbox shows the
      bank SMS, send a test SMS while the app is closed and confirm it is
      captured (WorkManager headless run, secure storage in background isolate).
- [ ] When M2 acceptance is met: `CHANGELOG.md` entry.

While blocked, M4 (dedup, normalisation) and M5 (transfer matcher) domain
logic can be built against hand-written `ParsedTxn` objects (no formats needed).

## M4 checklist (dedup and categorisation)

- [x] Dedup (done in M2). Three-source acceptance needs M3 and M6 parsers.
- [x] `domain/categorize/`: `normalize.dart` (`merchantKey` = what "same
      merchant" means), `categorizer.dart` (order and confidence),
      `seed_rules.dart` (bump `seedRulesVersion` after edits: stored
      uncategorised transactions are looked at again).
- [x] `CategorizationRepository`: `choose` (rule + merchant default + other
      waiting ones), `forget`, `topCategories`, `watchNeedsCategory`,
      `categorizeMissing`. Processor categorises on insert and on merge.
- [x] Review queue (`features/review/`), pinned Home row, "Always categorise
      X as Y" switch in the detail sheet, shared `pickCategory`.
- [x] Android debug APK builds with all of this (2026-12-23).
- [x] Sticky notification: `data/notify/category_notifier.dart` (all the
      logic, tested with a fake), `platform/note_poster.dart` (plugin).
- [x] On device (Z Flip, Android 17, 2026-12-23): updated in place over adb,
      data kept, existing transactions sorted, Review row and merchants
      shown, notifications posted (`ONGOING|NO_CLEAR`, 3 buttons) and the
      user confirms they persist.
- [x] Same day: a category button works end to end (tap 22:41:16.9,
      `choose_category` worker SUCCESS 22:41:18.5, never re-posted), and
      tapping the body opens the app. But the app's process was alive.
- [ ] **Still to do on device:** a category button after the process is gone
      (`adb shell am kill fyi.procrastinator.phoebe`), a cold start from the
      body, and the cover screen. Needs a new unknown payment. Original list: Settings > Allow notifications. Pay an unknown merchant:
      it appears; survives "Clear all"; swipe away, reopen the app: it is
      back; tap a category with the app closed: it goes and stays gone, and
      the next payment there is sorted; tap the body: the picker opens
      (cold start too); works on the cover screen; import raises none.
- [ ] Rules screen (plan §9.9: list, edit, delete, seed viewer). Not in M4's
      acceptance; `forget` covers one merchant at a time meanwhile.
- [ ] `CHANGELOG.md` entry once the device check passes.

## M5 checklist (transfers and credit cards)

- [x] **Schema v3**: `credit_lines`, `accounts.credit_line_id`,
      `transactions.available_limit_paise`, `categories.seed_key` (renaming a
      built-in category keeps its rules). Migration tests start from the real
      old schema, `test/data/schemas/v2.sql`; **dump the next one before every
      schema change**. Steps must be safe to rerun (`_addColumn`).
- [x] `domain/transfers/matcher.dart` (pure) and `TransfersRepository`
      (`apply` after every processing run, `answerBill`, `unlink`, own VPAs).
- [x] **One spend definition**: `spendRowsSql` for totals, `TxnView.spendPaise`
      for rows. A refund comes off the day, category and account of its
      purchase; one with no known purchase, off the day it arrived.
- [x] `domain/credit/limits.dart`, `CreditLinesRepository`, `AccountEntry` /
      `groupEntries` (one card per line), card form sharing, Review suggestion.
- [x] Both acceptance scenarios are tests (`transfers_test`, `credit_lines_test`).
- [x] Phone upgraded to v3 on 2026-12-23: first start clean, all 7,660 events
      there. Pre-upgrade copy (encrypted) at `files/phoebe-before-v3.db` in
      the app's private storage: **delete it once the user confirms**, since
      "Erase all data" does not know about it.
- [ ] User to confirm: months look right, links are right, Axis 6478 + 3101.
- [ ] `CHANGELOG.md` entries for M4 and M5 once checked on the phone.

## M6 checklist (bank alert emails)

Why it matters: HDFC stops UPI SMS for payments up to Rs 500 on 1 Jan 2027
(Axis on 15 Jan 2027); HDFC says email alerts continue.

- [x] `domain/email/alert_email.dart`: allowed senders, `signedByBank` (the
      mailbox's own DKIM result must pass for the bank's domain), `alertText`.
- [x] Five parsers in `parsers/email/`, from five real emails: HDFC UPI on
      credit card, HDFC UPI from account, HDFC e-mandate, Axis card spend,
      Axis account debit (UPI/P2A only). One fixture each.
- [x] `data/email/`: `ImapMailSource` (read-only: EXAMINE and BODY.PEEK, only
      the two bank senders), `EmailSync` (90 days back at first, then by UID;
      a refused password stops retries until it is entered again).
- [x] Settings > Bank emails; app password in the Keystore only; "Erase all
      data" removes it. Read on open (at most every 5 min) and every 15 min
      in the background with a network (`imap_poll`).
- [x] User connected their mailbox (2026-12-25): first read 308 alerts.
- [x] Several mailboxes, and "Read older emails" (6 months, 1 year,
      everything) per mailbox. One `sync_state` row each: `email_box:<address>`
      and `email_cursor:<address>`; `EmailStatus.covered` is how far back it
      has read, `olderSince`/`olderBelow` an unfinished older read, which any
      later run (also background) carries on.
- [x] On the phone (2026-12-25): 186 email alerts parsed, 185 merged with a
      known payment, 1 new (Axis account), no suspected doubles; the old
      single connection carried over. Not checked yet: an older read on the
      real mailbox, and the background poll.
- [x] The 46 unread emails of Oct to Dec: ten more formats (HDFC debit card
      x2, credit card, UPI in, NEFT in, UPI to an account; Axis UPI in,
      credited, charged, USD card spend) and two ignore rules (forex fee
      notice, e-mandate registered). Fixtures anonymised.
- [ ] Still no samples of: refunds, Axis UPI to a
      merchant (P2M).
- [ ] `CHANGELOG.md` entry once checked.

Next work: statements (needs PDFs), notification parsers (needs samples).

## M1 checklist (finished 2026-12-21; kept for reference)

Acceptance (plan §12): add accounts and transactions by hand. Data survives an
app restart and is unreadable without the key.

- [x] Add the §1 dependencies this milestone needs: `flutter_riverpod`,
      `riverpod_annotation`, `drift`, `sqlcipher_flutter_libs`,
      `flutter_secure_storage`, dev: `build_runner`, `riverpod_generator`,
      `drift_dev`. All are listed in plan §1, so they are approved.
- [x] `lib/data/db/`: Drift tables per plan §4 (all of them, even those used
      later), `schemaVersion = 1`, step-migration scaffold, never destructive.
- [x] SQLCipher: random 32-byte key generated on first run, stored with
      `flutter_secure_storage` (Android Keystore). Test: file unreadable without key.
- [x] `lib/domain/money.dart` already exists (integer paise). Add a `Paise`
      helper if useful. Never use `double` for money.
- [x] Seed categories (plan §4) with category colour tokens from
      `PhoebeTokens.categories` and Lucide icon names.
- [x] Repositories + DAOs (accounts, transactions, categories). Riverpod providers.
- [x] Real app shell replacing the kitchen sink as home: `PhoebeNavBar`
      (Home, Activity, Insights, Accounts) with the add key; keep the kitchen
      sink reachable from Settings or a debug route.
- [x] Accounts: list (use `AccountCard` / `CreditCardCard`), add/edit account
      form. Accounts | Funds segmented control on the tab (Funds is empty for now).
- [x] Add transaction screen: the Dime-style keypad from the mock
      `.impeccable/mocks/screens/add.html` (Expense | Income | Transfer toggle,
      amount, note, category / account / time chips, lime confirm key).
- [x] Activity list grouped by day (mock `activity.html`), transaction detail
      sheet (mock `detail.html`).
- [x] Home screen (mock `home.html`) wired to real data: spent this month,
      income and net masked by default, 30-day bars, stacked category bar,
      recent transactions, accounts strip.
- [x] Privacy: replace the unauthenticated reveal with `local_auth`
      (approved). Fingerprint with device-credential fallback. Re-mask on
      background, screen off, or 2 minutes idle (plan §8.11). Set `FLAG_SECURE`
      from Kotlin `MainActivity`.
- [x] Tests: in-memory Drift DB tests, migration test, key test, repository tests,
      new goldens for new widgets. Keep `domain/` free of Flutter imports.
- [x] `CHANGELOG.md` entry for M1.

## Blockers that need the human (do not guess; park the work and keep going elsewhere)

- **On-device check of M0, M1 and M2 capture** (also: biometric prompt, FLAG_SECURE, Keystore key, data surviving restart, SMS permission, receiver with app closed). As of 2026-12-22 `flutter build apk --debug --target-platform android-arm64` **succeeds** (KGP deprecation warning from workmanager_android only). Earlier note, kept for context: M1 Android changes were unbuilt: `FlutterFragmentActivity`, `USE_BIOMETRIC`, `NormalTheme` parent changed to `Theme.AppCompat.DayNight.NoActionBar`, `hooks: user_defines: sqlite3: source: sqlcipher` (the build hook downloads a SQLCipher binary for android-arm64; confirm it works offline-safe in the Gradle build). **On-device check of M0** on the Galaxy Z Flip 8, inner display and cover
  screen. No device was attached. Also confirm the real cover display size
  (mocks assume an illustrative 340x376 dp). The Android debug build
  (`flutter build apk --debug --target-platform android-arm64`) was started but
  stopped by the user; it has never completed, so **Android compilation is
  unverified**. Run it in the background and do not poll it. First Gradle run is slow.
- **M2 needs real SMS samples** (3 to 5 anonymised per bank/card message type).
  plan §0 and §5.3: do not invent bank message formats. Framework is built;
  the request is under "Questions for the user".
- **M3** needs notification samples (GPay, PhonePe, bank app, card app).
  **M6** needs samples of the email types listed in its checklist. **M8** needs a real card statement PDF.
- Cover screen real dimensions (above).

When blocked on samples, write the exact request into this file under
"Questions for the user" and continue with unblocked milestones (M4 and M5
domain logic can be built against hand-written `ParsedTxn` objects).

## Questions for the user

- (Answered 2026-12-22 by pulling SMS over adb.) **SMS samples for M2.** For each bank account and card,
  3 to 5 real messages of each type you get: UPI debit, UPI credit, card
  swipe/online spend, ATM withdrawal, NEFT/IMPS in and out, refund/reversal,
  card bill payment received, salary credit. Also 2 or 3 messages that must
  NOT count (OTP, "will be debited" mandate alert, balance alert, statement
  due reminder, promo). For each: the sender id exactly as shown (e.g.
  `AX-HDFCBK`), the received date/time, and the text verbatim. Replace names,
  replace account digits beyond the last 4, change reference numbers and
  balances, but keep wording, spacing and punctuation. Easiest route once the
  app is on the phone: Settings > Import past bank SMS, then Settings > Debug
  inbox > tap a message > Copy message (copies sender, time and text).
- User said one account (HDFC Bank 1270). SMS also show debit cards 9473
  (current) and 9977 (old) and credit cards 9751, 3453 (RuPay), 2809 (PIXEL),
  6366 (PIXEL Play). Asked which cards are theirs/active; until answered,
  card messages stay failed ("No account ending ...").

## Decision log (newest last)

- 2026-12-20 Product name is **Phoebe**; package id `fyi.procrastinator.phoebe`
  (scaffold). plan.md was drafted as "Ledger".
- Design direction **"Big number"**: dark base, raised cards with a hard lower
  edge, lime accent, vivid category colours on dark round icon buttons, Geist
  with tabular figures. References in `docs/refs/` (Axio, Dime; CRED from
  memory). Replaces the earlier flat/neutral rules. See plan §8.
- Bottom nav is **4 tabs plus a centred add key** (Home, Activity, [+],
  Insights, Accounts). Funds lives inside Accounts via an **Accounts | Funds**
  segmented control. Funds layout is **"Your money, split"** (mock `funds-b.html`).
- Accounts use **Axio/CRED style cards**: split cards for bank/wallet/cash,
  full credit-card visuals for cards. Monogram tiles, never real bank logos.
- **Privacy (plan §8.11):** balances, income, net, card outstanding, fund
  amounts are masked (`₹•••••`) until the eye button + fingerprint. Spending
  totals and expense amounts stay visible. Home hero is "Spent this month".
  Re-mask on background / lock / 2 min idle. Widgets and notifications never
  carry balances or income.
- **Haptics are required** (plan §8.9), all through `lib/ui/haptics.dart`.
- **Cover screen is a first-class target** (plan §8.8).
- Approved extra dependencies: `local_auth`, `home_widget` (plus native Kotlin
  layouts). Added: `intl`, `lucide_icons_flutter`.
- Swapped `lucide_icons` for **`lucide_icons_flutter`**: the old package does
  not compile on Flutter 3.50 (`IconData` is final).
- Telemetry for the Impeccable design tool was turned on at the user's request.
- 2026-12-22 M2: **SHA-256 written in pure Dart** (`content_hash.dart`, tested
  against NIST vectors) rather than adding `crypto` (not in plan §1).
- `workmanager` added (plan §1). Kotlin enqueues the plugin's own
  `BackgroundWorker` via its public `buildTaskInputData(dartTask, payload,
  uniqueName)`, passing `filesDir` in the payload because the background
  isolate has no `MainActivity` channel. App `build.gradle.kts` now declares
  `androidx.work:work-runtime:2.11.2` (same version the plugin uses) and
  `androidx.activity:activity-ktx` (permission launcher). Both are Android
  libraries the approved plugins already pull in.
- SMS capture filters senders in Kotlin for **both** the live receiver and the
  import (bank-style ids + user list), so personal SMS are never stored.
- Content hash uses the SMS **sent** timestamp (`SmsMessage.timestampMillis` /
  provider `date_sent`), so the live and historical copies of one SMS dedupe.
- Parsed credit on a credit-card account is never income: `transfer` if the
  parser flags a bill payment, else `refund`. M5 refines this.
- Registry: a parser returning null just passes; only the ignore list marks
  `ignored`. Everything no parser reads is `failed` ("No parser matched") so
  it shows in the debug inbox.
- 2026-12-22: HDFC dates do not follow the plan's four formats (`22-12`,
  `22/12/26`, `2026-12-21:18:22:00`, `Dec 21 2026 6:22PM`, `17/NOV/2026`);
  each parser reads its own via `istFrom`/`inferYear`/`exactOrReceived`.
- USD AutoPay alerts are never parsed (no rupee amount); the rupee debit
  comes in the matching debit-card "Spent" SMS.
- Card bill payments still count as spend on the bank side until M5.
- 2026-12-22 (user request): **unknown last4 auto-creates an account**:
  card numbers (credit or debit) become a Card account "<Bank> Card NNNN",
  account numbers become a Bank account "<Bank> A/c NNNN". Plan §6 step 4's
  Review queue for these drafts is still M4. Later the user wants to link a
  debit card to its bank account from the UI (linking exists in the account
  form as "Debit card last 4"; a debit card linked to a bank account wins
  over a standalone card with the same number). New `InstrumentHint.debitCard`.
  `InboxProcessor.resolverVersion` is part of `parser_set`, so bumping it
  retries failed events.
- 2026-12-22: Card account form has **"This is a debit card"**: pick a bank
  account; the card's number is linked to it, its transactions move there
  and the card account is deleted (`AccountsRepository.makeDebitCardOf`).
  `CreditCardCard` no longer overflows with long names (name truncates,
  amount scales down above 150 px); goldens `credit_card_long_name_*`.
- 2026-12-22 (user request): plan §6.2 **shared credit limits** ("credit
  lines"): new table `credit_lines` and `accounts.credit_line_id` (schema
  change in M5), cards stay separate accounts, line owns limit/statement/due
  day, `availableLimitPaise` from SMS, Review suggests lines from one
  available-limit series (Axis 6478 + add-on 3101; maybe HDFC 2809 + 6366),
  user confirms. Part of M5; acceptance updated.
- 2026-12-22 (user request): plan §7.4 is now a **sticky categorisation
  notification** that forces a category choice: ongoing + no-clear,
  re-posted after a swipe-away (`deleteIntent`, Android 14+ allows swipes),
  cleared only when categorised, max 3 + a sticky summary, last 48 h only
  (imports never notify), expenses/fees only, pinned Review row on Home.
  Built in M4; M4 acceptance updated.
- 2026-12-22: **Erase all data** (Settings > Data): confirm dialog, then
  `local_auth`; `eraseAllData` empties every table (children first), reseeds
  categories, VACUUMs, clears `raw_inbox.db`. Keeps the DB key and schema;
  the SMS cursor goes, so history import starts over.
- 2026-12-22: **Notes** on any transaction (incl. transfers) from the detail
  sheet (`TransactionsRepository.setNote`, does not set user_edited); one
  shared `showNoteEditor`. **Custom categories**: Settings > Organise >
  Categories (add/edit/delete any category, 49 Lucide icons, the 12 category
  colour tokens, counts-as-spend switch); "New category…" in the detail
  sheet's category picker. Deleting a category uncategorises its
  transactions and drops its rules, group links and budgets.
- 2026-12-22: **More parsers** (user report): HDFC credit-card UPI v2
  (payee `*2917 ybl`), six 2023-24 HDFC formats, PayZapp (`XX-PAYZAP`)
  card spend / card payment / refund, "Decline!"/"Payment Failed!" ignored.
  Messages naming only a card product ("Pixel Play") resolve to the single
  card account whose **name** contains it (`nameMatchesCardProduct`; "Pixel"
  never matches "Pixel Play"). Real data: unhandled since 2023 624 -> 203;
  Axio import then adds only 33 new transactions (1733 merged).
  `resolverVersion` 3. Open: user said 9 Nov and 22 Nov messages were wrong
  but they parse fine here (credits from VPAs, kind transfer from Axio) --
  asked what looks wrong.
- 2026-12-22: **Axio CSV import** (Settings > Import Axio export; Android
  OpenDocument picker in `MainActivity`, method `pickTextFile`). Each row is
  a `statement` raw event (origin `axio`, body = 11 fields as JSON) parsed by
  `statement.axio.csv_row.v1`; SMS ignore rules skip statement rows. Axio's
  EXPENSE/INCOME flag sets kind, its category maps to a seed category, and on
  merge they fill/correct non-user-edited SMS transactions. Identical rows
  collapse (Axio double-counts); an import row may join a transaction while
  it has more captured alerts than import rows. Rows with `XXXX`/short
  numbers stay failed. Real run: 1890 rows -> 563 new (mostly 2023-24),
  1203 merged, 45 unresolved, 63 repeats.
- 2026-12-22: **Axis Bank parsers** (6) from the user's SMS (pulled over
  adb): UPI debit/credit (P2A only seen), NEFT credit, account debit, card
  spend (INR only), card payment received. Only 1-3 samples each exist
  (account opened Nov 2026). Ignore rules added: mandate set-up,
  AutoPay activation. Axis says SMS alerts under ₹500 stop on 15-01-27
  (plan §0 problem; M3 notifications and M6 email cover it).
- UI isolate and background isolate may open the SQLCipher file together;
  `busy_timeout = 5000` added, and the `inbox_lock` row (10-min stale timeout)
  serialises processing. Drift streams in the UI do not see background writes
  until the next query; processing on resume covers that.

- 2026-12-23: **Bank of Baroda SMS (BOBSMS, BOBTXN) are not the user's**, though
  ~165+ sit in the debug inbox. Never write parsers or create accounts for them.
- 2026-12-23 M4 choices: Android shows at most **3 notification buttons**, so
  they are the top 3 categories and tapping the body is "Other…". A button
  tap is handed to WorkManager (`choose_category`), since the broadcast's
  isolate can be killed. No `deleteIntent`: every sync re-posts what is
  missing (app resume, each capture, every 15 min). One card/notification
  per merchant, not per transaction.
- `choose` does not set `user_edited`; confidence 100 protects the category.
  Choosing again also moves what the earlier choice sorted. A category from
  an Axio row is 95: it beats the dictionary, not a user rule.
- Seed rules match whole words; longest wins. Wallets ("amazon pay") are
  known-but-unanswerable. Channel labels (IMPS, PAYZAPP, ATM…) give an empty
  key, so no rule is ever learned from them.
- Added `flutter_local_notifications` (plan §1): needs `compileSdk 37` and
  core library desugaring. It pulls in `http` through its web part; Phoebe
  never calls it.

- 2026-12-23 M5 choices: a debit that says "credit card" or a known card's
  last 4 is a bill at once; CRED/BBPS/BillDesk, or an unlabelled debit equal
  to a card credit, is only a **question** in Review (stored in `sync_state`
  `bill_questions`; kept out of "needs a category" until answered no). With no
  card side, only the last 90 days are asked about.
- Money back into a bank is a refund only from a **recognised shop**: a friend
  paying you back stays income. Self transfers skip recognised purchases.
- Undo sets `user_edited`, which is how the matcher knows to leave it alone.
- `TransactionsRepository.delete` removes the other leg only if no message is
  behind it. It used to delete both sides of any link.
- Tapping a member chip on a shared card opens that card's form (plan §9.5
  says filter Activity; do that with M7).
- Fixed: the Home category bar drew every category above ₹10 equally wide.

- 2026-12-23 (user feedback): **back retraces tabs** (`AppShell`, each tab
  once, out only from Home). **Only income is masked in lists**
  (`isPrivateAmount`); transfers, refunds and cashback show, transfers in grey
  with "Transfer ·" and no plus. The eye is on Activity and on an income's
  detail sheet.
- Matcher, from the phone's real misses: any bank debit within 30 min of an
  equal card payment is that bill; a bank-to-bank transfer may take 5 days if
  the user marked a side as Transfer or the payee is the other account's bank.
  So `user_edited` + kind transfer means "find the other side", and
  `user_edited` + any other kind means hands off. Verified on the phone: 23
  bills and the 23 Nov HDFC to Axis transfer.
- To debug on real data: a temporary `_diag` in `providers.dart` printing to
  logcat, never committed, clean build installed afterwards.

- 2026-12-23 (user feedback, "November is off"): three causes, all fixed and
  checked on the phone. (1) Marking one side Transfer after an Undo left the
  other side as income (26,000). (2) Messages naming only "Pixel Play" now
  find the card through its other messages (`_cardKnownAs`: most used wins;
  2809 and 6366 are both called that), which placed 46 more. (3) CRED charges
  the bill less its discount: up to 5% under a card payment within 10 min.
- **Open:** user reports Activity stays stale after an edit from "See all"
  until a restart. Not reproduced (tried in-memory and isolate databases,
  2,000 rows, past months, repeat edits, undo and re-mark). Edits now also
  call `refreshTransactions`. If it comes back, ask which field was edited.
- Processing commits 50 events at a time; account saves call `retryFailed`,
  not `reprocess` (4,691 ignored messages were re-read on every save).
- Do not test speed with a stopwatch on the Mac: it passed on code that took
  48 s on the phone. Count queries (`_SearchCounter`).

- 2026-12-23 (user request, Axio screenshots): the transaction page is
  `txn_detail_screen.dart` (was a sheet) and shows its **source SMS**
  (`sourceMessagesProvider`, `maskAmounts`: balances in messages stay hidden).
  Edit and Delete are under "More". Activity has `MonthBars` and flat dated
  rows. Names go through `displayMerchant`; `merchantRaw` is never changed.
  Left out of Axio's page: split, receipt photo, tags, location (not in plan).
- "NA" (HDFC's "no name") is no merchant key, so it can never become a rule.

- 2026-12-23 (user, unhappy with the first version): **no centred layouts or
  decorative padding.** Transaction page is left-aligned on one text edge, no
  backdrop icon, single-line rows. Page margin is 16 (`Dim.screenPad`), not
  20. Accounts always read as bank + type + number (`data/account_label.dart`).
  **Render screens with the phone's real account names** ("HDFC Bank Card
  3453") at 360 dp and text scale 0.9; short made-up names hid the truncation.

- 2026-12-25 (user: "laggy, jittery", "does not look good at all"):
  - **Install only release builds on the phone** (`flutter build apk
    --release`; same debug key, so data is kept). Debug froze 356 ms at start.
    Release: no `run-as`, so `files/phoebe-before-v3.db` needs a debug build
    to delete.
  - Jitter was real: `asData?.value` is null while a provider reloads, so
    every month switch flashed zeros. **Always use `.value`**, and
    `skipLoadingOnReload: true` with `when`. Tests: "nothing flickers".
  - Page transitions are 180 ms (`QuickPageTransitions`), not Android's 800.
  - **A force-stopped app gets no SMS**, so every open and resume calls
    `SmsHistoryImporter.catchUp()`. Verified: 16 missed SMS, no duplicates.
  - Notifications: see the note in plan §7.4.
  - Measured with a temporary `addTimingsCallback` logger and `adb input
    swipe`; scrolling is about 2 ms a frame.
- The cover screen is 948 x 1048 px (`dumpsys SurfaceFlinger --display-id`).
- **Open: the look.** The user dislikes it overall. Get real screenshots
  (Settings > Allow screenshots, then `adb exec-out screencap -d <id>`) and
  agree a direction before restyling more screens.

- 2026-12-25 (user: December 61.7k vs Axio's 80k+): the category "Transfers"
  silently excluded 23,000 of expenses the switch showed as counted. Schema
  v4 makes it count. The switch on the transaction page now shows what the
  totals do; Investments stays out (Axio leaves it out too) and says so.
  Totals now agree with Axio: Sep 4.33L vs 4.32L, Nov 78,956 vs 79.2K.
- **Gap:** foreign-currency card spends ("Spent USD 23.6") have no rupee
  amount, so SMS alone misses them. December's came only from the Axio
  import. The next message's available limit would give the rupee amount.

- 2026-12-25 **Redesign** (user: "either Axio or another", then "redesign"),
  checked on real screenshots: flat surfaces (no bevels, borders or shadows;
  `RaisedSurface` keeps its name), 58 dp rows directly on the page, whole
  rupees in lists and totals (paise only on the transaction page), Home
  without account cards, Accounts as a list with "Not used lately" (90 days)
  folded, `TxnListPage` for Income and for one account. Payees can be renamed
  (`merchants.display_name`, `TxnView.name`). `AccountCard` and
  `CreditCardCard` are now only in the kitchen sink.
- **Investments and Transfers both count as spending** (schema v5, v4).
- **Foreign payments** (`domain/credit/foreign.dart`): rupees = the drop in
  the card's stated limit. Proven on the real one: USD 23.60 = 2,178.75.
  Falls back to an estimate that says so in the note.
- Product-only card messages are retried at the end of the same pass; before
  that, 28,804 of card bills counted as spending Jul to Oct.
- The user says 9473 and 9977 are credit cards. HDFC's own SMS for 9473 end
  "SMS BLOCK DC 9473" (debit card) and quote an account balance. Told them;
  do not change it without their say.
- `tool/check.sh` = analyze + tests, failures only. The session scratchpad
  gets wiped, so keep tools in the repo.

- 2026-12-25 **Exchange rates** (user request, so the no-network rule has one
  exception): `lib/data/fx`, api.frankfurter.dev, ECB, no key. The drop in the
  card's limit still comes first, since it is what was charged (2,178.75
  against 2,183.00 at the market rate). Market rates replace *estimates*,
  after processing, outside any transaction, and only when one exists.
- **UPI Lite**: payments from it send no SMS, so the **top-up is the
  spending** (`HdfcUpiLiteTopup`). It was not counted at all before. With a
  wallet account named "UPI Lite" a top-up becomes a transfer into it. ATM
  withdrawals work the same way with a cash account: none, and the withdrawal
  is the spending; one, and it is a transfer to cash.
- Still unread: "Transaction Reversed!" (4, debit card refunds, 2024) and old
  PayZapp wallet messages (2023 to Jan 2026, small).

- 2026-12-25 (user: make adding fun): `RollingAmount` (typed digits), springy
  `_DigitKey`, hold ⌫ to clear, `_sendOff` on save, `CountingHero` on Home.
  Everything stops when Android's animations are off; tests cover that.

- 2026-12-25 **M7**: monthly budgets (`BudgetScope.total` and per category,
  `BudgetLine`), `SpendMonths` in Insights, four widgets (`home_widget`,
  Kotlin `widgets/Widgets.kt`, data from `data/home_widgets/widget_data.dart`,
  spending only). Placed from Settings > Home screen widgets. Filled on
  open, on leaving, and after each background run.
- **Never delete `files/phoebe-before-v3.db`** until the user says so in as
  many words; an attempt to do it unasked was stopped.
- Do not drive the phone with taps while the user is using it: check first.

- 2026-12-25 **M7A**. Groups: membership is computed (`GroupBook.contains`):
  by hand, else by category, or for a trip by its dates, so trip mode needs no
  tagging and no notification. Funds: `FundsRepository`, labels only, never
  touching accounts. `pay` takes at most what the fund has; `unpay` and "No"
  go to `fund_declined` so auto and ask leave it alone; only payments since
  `funds.linked_at` count.
- Bank balances now start from the balance the bank last stated
  (`transactions.available_balance_paise`, v8), like card limits do.
- Left out of the plan on purpose, tell the user if it comes up: multi-select
  "Add to group" in Activity, the trip notification, and the salary
  notification (the user finds notifications annoying; "Set money aside" is
  always there instead).

- 2026-12-25 **M6**. Dependency `enough_mail` (plan §1). Emails and SMS for one
  payment carry the same UPI reference, so they merge; emails without one
  (card spend, e-mandate) rely on amount, account and time. Email parsers
  match on whitespace-collapsed text because HDFC's line breaks vary.

- 2026-12-25 **Dates and times follow the phone** (user). `ClockStyle.current`
  in `domain/time.dart`, set by `DeviceClock` from the 12/24-hour setting and
  region. Always use the label functions there, never a bare `DateFormat`.
  The pickers follow it through `phoebeLocales` and the
  `GlobalMaterialLocalizations` that `material_ui` ships (no new dependency).
  Weeks start on Sunday for India: that is the region's own standard.

- 2026-12-25 **Logo**, final, chosen by the user after many rounds: a stack of
  matte gold, silver and copper coins on black, modelled in Blender
  (`assets/brand/icon_blender.py`; `icon.png` is the result). They rejected
  letters, a rupee sign, animals, an eclipse, flat clip-art, glossy metal and
  many colours. References: CRED, Dime, Axio.

- 2026-12-25 **Accounts and logos** (user request; spec and plan in
  `docs/superpowers/`). Schema v9: `accounts.network`. Logos are **downloaded
  on demand and kept** in `<filesDir>/logos` (the user chose this over
  bundling), full colour only (they rejected Simple Icons). Banks and networks
  come from Cashfree, shops from Google, whose bank icons are 16 px. A new
  shop: look at its icon first, then one line in `domain/brands.dart`.
- A shared limit is one row that opens into its cards. `credit_lines.name` is
  now the user's name for it, empty by default; `lineName` ignores the card
  names that sharing used to store there.
- Money fields are `PhoebeTextField.money` (commas while typing).
- The form's opening figure is what was owed **before the first recorded
  transaction**, so it is only called "You owe right now" when adding.

- 2026-12-25 **Counts in** (user request). A payment can count in another month
  or be spread over 2 to 36 (`CountsIn`; `transactions.counts_from` and
  `counts_months`, schema v10). Month totals, categories, budgets and groups
  use `monthSpendRowsSql`; days, balances, accounts, funds and trips use
  `spendRowsSql`, by payment date. In lists use `TxnView.spendHere`: a row
  knows the month it is shown for.
- **Vendor images** (user request): `merchants.logo`, read with `VendorImage`.
  Built-in logos or a photo (`PhotoStore`, `<filesDir>/vendor_images`). No
  typed websites: that would send what the user types to Google.
- Most shops' logos are **App Store icons** (Apple's search API, no key,
  about 20 searches a minute, then it blocks for a while). Used only while
  developing: the app holds fixed `mzstatic.com` addresses. Look at each one:
  the first result can be another app, and some are festive (Airtel's had snow
  in December, so Airtel and Jio come from Cashfree).
- **"Search more logos"** (user approved): `LogoSearch`, at most 10 a minute, five
  minutes off after a 403 or 429, answers remembered. The chosen icon is kept
  as a photo. Never search by itself or with a payee's name.
- `_Shop.anywhere`: a name nobody else has counts inside a longer one.

- 2026-12-25 **Showcase mode** (user request, to show the app for a design
  review): `Showcase.on` in `lib/ui/showcase.dart`, a switch in Settings. Screens
  must write amounts with `AmountText`, `showRupees` or `showCompact`, and other
  people's text with `showText`; a lint test enforces the first. Data and
  stored notes keep `formatRupees`. A money field with a stored amount shows
  dots and is not editable, so saving never overwrites it. Widgets and
  notifications follow the setting. Names, last 4 digits and chart shapes stay.

- 2026-12-25 **Logos for any bank or wallet** (user request). The
  bank is typed, with suggestions and its logo beside it; there was a grid of
  banks, which the user had removed. A tap on the logo opens the same sheet and search as vendors
  (`features/common/image_sheet.dart`). Kept by the institution's name in
  `sync_state` (`BankLogosRepository`), so all its accounts share it; draw
  accounts with `AccountLogo`. Unsaved picks are deleted when the form closes.
- Number pad: lime light under the finger that fades, bigger digits, no tile
  for the point and ⌫ (user: "kinda bland, but not bad"). Not a calculator.
- Inside a `ListView` give a button's `Semantics` `container: true`, or it is
  folded into its row and a screen reader cannot reach it.

- 2026-12-26 **Credit cards rebuilt** (user: "ass", a 10k limit showing
  11.3k; "the best technology just works in background"). Spec:
  `docs/superpowers/specs/2026-12-26-credit-cards-design.md`.
  - Owed was the sum of all messages for ever, so untexted fees and missed
    payments piled up. Now it starts from the newest fact (available limit, bill
    total, or what the user said) plus what came after: `cardStanding` in
    `domain/credit/limits.dart`. No fact, no number ("Not known yet").
  - Bills are read, not ignored: `domain/parsing/bill.dart`, stored in
    `owed_marks` (schema v11), never as transactions.
  - Limits update themselves on proof only (`provenLimit`, `limit_at`). What the
    user types wins until newer proof.
  - Replay of the real messages: Pixel 1,291.45 owed of 10,000; Axis 32,309.65 of
    86,000 (limit found by itself); 3453 6,948.50 of 30,000 (raised from 20,000).
  - "+" asks the kind first (`add_account_screen.dart`). A debit card is a number
    and a bank account. A typed number Phoebe already has updates that account.
    The kind of an account can no longer be changed in its form.
  - An opened shared limit shows each card's spending, not owed: one bill
    covers them all.
  - Axio's second row for a card payment can still be a duplicate transaction.
    It is a transfer, and no longer affects what is owed.
  - 3453's statement SMS has no total; its figure comes from payment messages.

- 2026-12-26 **Tap a card** (branch `nfc-card-test`). Spec:
  `docs/superpowers/specs/2026-12-26-tap-a-card-design.md`.
  - `nfc/EmvCard.kt` reads any contactless bank card. **The full number must
    never leave it or be logged.** RuPay refuses (6987) unless the terminal
    fields are real values, not zeros. Read on a real card so far: only the
    user's One Pune (RuPay prepaid). Others are to be tried by the user.
    `adb logcat -s PhoebeNfc` shows status codes, tags and sizes.
  - `domain/transit/one_pune.dart` decodes the card's last 9 rides, worked out
    from the real card. It refuses the whole log if anything does not add up.
  - `TransitRepository`: a metro card is a wallet, its state in `sync_state`
    `transit:<account id>`. Balance = chip + waiting. Rides are never guessed: the
    user does not always take the bus and is sometimes on leave.
  - Recharges are bank payments to "ONE PUNE ... NCMC", or an amount that is
    exactly a recharge the card shows. **Not seen yet:** what an online recharge
    (bank's website, UPI) calls itself.
  - 2026-12-30, after the first top-up since: every tap was refused. A recharge
    leaves three records without ride or amount; one starts with `01`, which
    `readOnePune` took for a foreign card. That exact shape is now passed over.
    The user paid 1,000 and the chip rose by **985.80**: the fee (14.16, to the
    next 10 paise) comes out of the recharge (confirmed by the user).
    `RechargeFee.inside` and `forLoad`; a fee on top is still recognised. A round
    payment to the card has no fee until the card shows exactly the fee missing
    (`_feeTakenOut`). To read a log: print `card.log` in `CardTaps` in a
    throwaway build; never commit that line.
    **Released v0.1.4** on Ghost (same signing key; installs over 0.1.3), and on
    the user's phone. The user's tap with the fee fix is not confirmed yet.
  - `CardTaps` listens on every screen; `cardTapClaims` lets a screen take the
    tap. Unknown cards are ignored in silence (cards in the phone's case).
  - Fee 1.8% up to 12 rupees plus GST, from HDFC's and Pune Metro's pages; the
    18% GST is assumed. Editable in the wallet's form.
- 2026-12-26 (user: "22.5 is rounded off to 23"): **payments and day totals are
  always exact.** Other totals and balances drop paise only from 1,000 rupees up
  (`withoutNoise`). This replaces "whole rupees in lists" of 2026-12-25.
  The first tap of the real metro card in the finished app worked.
- 2026-12-26 **Email checked before SMS alerts up to Rs 500 stop** (HDFC 1 Jan,
  Axis 15 Jan 2027). Since 27 Sep every HDFC UPI payment had an email: 57 of 57
  small ones from the account, 46 of 46 small ones on 3453, all larger ones too.
  - With the app closed, the background poll reads mail (seen 12:44:32). With the
    phone locked and asleep one run did not get through; opening the app or the
    next run catches up. WorkManager's quick start-stop-start of a job when the
    process starts cold is normal.
  - Pixel cards write from **alerts@hdfcbank.net** (added): spends, payments and
    bills. When `alertSenders` grows, `EmailSync` reads the new sender's older
    emails once (`email_senders:<address>`).
  - One bill arrives by SMS and email and sometimes again a day later: only the
    first counts (same total and due date).
  - No emails exist for IMPS received or for payments to 3453: SMS only. Bills of
    3453 and Axis come as PDF attachments (M8).
  - Not tried: "Read older emails" on the real mailbox. Do it after backup exists.
- 2026-12-26 **Backup and restore** (branch `backup`). Spec:
  `docs/superpowers/specs/2026-12-26-backup-design.md`. Settings > Backup and restore.
  - One file the user creates (Drive allows files, not folders), locked with
    their password by SQLCipher itself. No new dependency. Dart makes and checks
    `backup.ready`; Kotlin `BackupCopy` saves it and reads it back.
  - Weekly, and never over a backup with twice the payments.
  - A restore is prepared, then swapped in at the next start
    (`RestoreSwap.finish`, called before the database opens). The old data stays
    in `before-restore.db` for "Go back".
  - Android's own backup is now off: it would restore the database without its
    key, and Phoebe would not open.
  - Set up by the user the same day: 1,931 payments, saved and read back, and the
    place can be written again (`placeLasts`). Still to see: a weekly run. The file is named `.db` since the first one.
  - Still open in M8: CSV export, statements (needs a PDF), onboarding.
- 2026-12-26 Code is on the user's Ghost (their GitHub-compatible host), remote
  `origin`, and **public**: the user was shown what that exposes (this file,
  `docs/refs`, card endings, ride times, their address on commits) and chose it.
  Still never commit passwords, keys, full card numbers or real message dumps.
  The README's screenshots come from `test/screenshots` with invented data.
- 2026-12-26 Licence is **AGPL-3.0** (user). New dependencies must be compatible.
- 2026-12-26 **The rest of the list** (branch `finish-the-list`).
  - CSV export (`domain/export/csv.dart`, `data/csv_export.dart`): needs the
    fingerprint, any days, text is never taken for a formula.
  - Rules screen (`features/rules`): the user's rules and the built-in names.
  - M3, first half: `NoteListener` keeps notifications of the payment apps the
    user switches on, only if they name an amount and a payment and no OTP. They
    wait unread in the Debug inbox. **Next:** the user allows it, some days pass,
    then parsers from those real examples. Package names were checked on the phone.
  - Statements: waiting for the user's PDFs and their passwords. Read them with
    Android's `PdfRenderer`; Syncfusion's licence does not fit the AGPL.
- 2026-12-26 (user requests) A rule opens on every payment it is about
  (`RulePage`). Built-in names open too, and can be added to: a `words` rule
  (whole words, priority -1, so a rule for one payee wins). Categories have an
  optional description (schema v12), 158 icons in groups with search
  (`iconGroups`; never remove one), and a small plus instead of a big button.
  Days of another year show the year everywhere.
- 2026-12-26 (user request) A category can have a photo or an app logo in place of
  its icon (`categories.image`, schema v13), chosen with the same sheet as shops
  and banks. Draw categories with `CategoryIcon`, `CategoryGlyph` or `TxnIcon`,
  never `categoryIcon` alone. Category pictures are round, shop logos square.
- A migration step must not read a table through drift's classes: they know
  columns that later steps add. Use plain SQL.
- 2026-12-26 **Release 0.1.0**, signed with a real key: `~/keystores/phoebe/` on the
  user's Mac (never in the repository; `android/key.properties` points to it).
  Losing it means no update can ever install over a release again.
  **The user's phone still has a debug-signed Phoebe.** Until they have moved
  (backup, uninstall, install, restore), build for it with
  `PHOEBE_DEBUG_SIGNED=1 flutter build apk --release --target-platform android-arm64`.
  Never uninstall it for them.
- 2026-12-26 **Restore froze in 0.1.0** on the user's phone: `PhoebeDatabase.close()`
  never finishes while screens listen. Fixed in 0.1.1: never close it; copy the
  file under a write lock, prepare the swap, restart. A test keeps streams open.
  The user then restored 1,931 payments in 11 accounts on the phone. Releases
  v0.1.0 (cannot restore) and v0.1.1 are on Ghost.
  The phone now runs the release-signed Phoebe, so build for it normally
  (`--split-per-abi`, arm64) and no longer with `PHOEBE_DEBUG_SIGNED`.
- Never run several `flutter test` processes at once: they break each other's
  native libraries. One process with `-j 12` is as fast.
- **Flaky under `-j 12`** (2026-12-27, about half of full runs, before and after
  0.1.2; they pass alone): `bank_logo_test.dart` and `vendor_image_test.dart`
  (`photo:` expected, null). Likely their short `runAsync` settles. Not fixed.
- 2026-12-27 **A busy pipeline lock no longer looks like "done"** (0.1.2).
  After the restore, "Import past bank SMS" showed nothing until pressed several
  times: the start-up catch-up (cursor reset to 0, every SMS) held `inbox_lock`,
  and `SmsHistoryImporter.run()` ignored `processor.run()` returning false, so
  the SMS stayed in `raw_inbox.db`. The same silent skip was in the account
  saves (`retryFailed()`: failed messages stayed failed for good), Debug inbox >
  Try again, and the background `process_inbox` task.
  - `InboxProcessor.whenFree(op)` retries a locked operation every 2 s for up
    to 100 s (past `lockStaleMs`, so a killed run's lock is taken over). Used
    where a person waits (import button, Try again: both say when it stays
    busy) and by the background task, which then returns false so WorkManager
    retries (`BackgroundWorker`: false => `Result.retry()`).
  - Account changes do not wait: `retryFailed()` sets `accounts_changed` in
    `sync_state`, and every locked operation ends by honouring it, so the run
    that is busy picks the change up. Never use `whenFree` fire-and-forget
    from a screen: its timer outlives the screen (and broke widget tests).
  - Not verified on the phone (no logs); the code path is certain and tested.
  - **Released v0.1.2** on Ghost (same signing key as 0.1.1; installs over it).
- 2026-12-29 **Reserve** (user asked): `accounts.reserve_paise`, schema v14, for
  bank, wallet and cash. Balances are unchanged; `AccountSummary.usablePaise`
  and `moneyYouCanUse` leave it out, and Funds splits only that. A shortfall in
  one account is not taken from another. Below it: `ReserveAlerts` (Review card,
  own notification channel `below_reserve`, negative ids). In the app it waits
  2 s for balances to settle. Not yet seen on the phone. (It was v12 on the
  branch until `main` was merged; the v14 step also mends a phone that ran it.)
  - **Released v0.1.3** on Ghost (same signing key; installs over 0.1.2).
- 2026-12-29 **`busy_timeout` does not work outside release builds** on Linux and
  Android: Dart's profiler interrupts SQLite's sleep every millisecond, so 5 s
  were over in ~50 ms ("database is locked"). Use `waitWhenBusy` (`busy.dart`).
- 2027-01-01 (user reports; installed on the phone over 0.1.4; released as 0.1.5). Seen there: "Bill paid" on the Axis line (the user
  confirms paying it that day) and on Pixel 2809 (bill and payment both
  4,501.45). Card 3453 says it too, from a payment on 26 Dec; its bill was not
  found in the Debug inbox back to 11 Dec, so that one is **not checked**.
  - **"Due in N days" ignored payments**: it was only the due day of the month.
    `billPaid` (`domain/credit/limits.dart`) compares payments since the latest
    bill with its total. Refunds do not count; a bank debit the card has not
    confirmed counts only if it is exactly the bill. With no bill message it
    needs a statement day and a known owed amount. Unsure means "due".
  - No progress rings in Funds, list or page (the user dislikes them there).
    The fund page was redrawn with them; a tall card that fills with colour was
    tried and dropped: still an empty screen. Payment notifications > an app's
    name opens what was kept from it (`AppMessagesScreen`).
  - Payment app notifications moved to Settings > Developer, since they do
    nothing for the user until there are parsers.
  - **M3 samples, looked at on the phone** (all nine apps on for days, listener
    bound): one in total, Samsung Wallet: "₹<amount> debited from your account.
    Tap to view details." No account or payee, so no parser: it could only
    guess. Nothing from GPay, PhonePe, CRED, the banks' apps or Scapia. The
    Debug inbox hid titles, which might name the bank; it shows them now. Next:
    read that sample's title; otherwise rely on SMS and email.
- 2027-01-01 **Updates** (user request): `lib/data/update`, `lib/features/update`,
  `android/.../update/Updater.kt`; new permission `REQUEST_INSTALL_PACKAGES`.
  - On opening or resuming, at most one request per calendar day (IST), stamped
    before asking, so offline counts too. What was found stays on Home.
  - The variant is the one *running* (`Abi.current()`), not what the phone could
    run: another variant has other version codes and Android may refuse it.
  - **Releases must keep this shape** or nobody is offered them: tag `vX.Y.Z`,
    not a draft or prerelease, files `phoebe-X.Y.Z-<abi>.apk` and
    `SHA256SUMS.txt`, and a higher build number in `pubspec.yaml`.
  - Files come from the API host with `Accept: application/octet-stream`. The
    `web.` download links answered "rate limited" to a script at once; the API
    allows 30 requests without a login. Over HTTP/1.1, all Dart can speak, a
    file took about 3 minutes (HTTP/2: under 1), so Android's DownloadManager
    fetches it: it goes on when the app is left.
  - The release's whole text is shown under "What's new" (the user wants all of
    it): put what changed first.
  - **Wording** (user, annoyed by "Your data stays"): write as a person would
    say it. No reassurance nobody asked for, no "kept", "samples", "is out".
  - **Tried on the phone** with a temporary build numbered 0.1.3: it offered the
    real 0.1.4, downloaded it in 10 s, the checksum matched and Android's
    installer opened. **Not seen yet:** the install itself, as the user has not
    allowed Phoebe to install apps. Look at that with the next release.
  - **Released v0.1.5** on Ghost with all of this (same signing key). The phone
    has an earlier build of the day, numbered 0.1.4, so it should be offered
    0.1.5: the first real update.
  - 0.1.4 and older have no updater: the first release with it is by hand.

## Repo map

```
plan.md            source of truth for behaviour, data model, milestones
PRODUCT.md         product facts, users, constraints, principles
CHANGELOG.md       per-milestone notes
LEDGER.md          this file
CLAUDE.md          short rules for any agent working here
docs/refs/         Axio and Dime reference screenshots
.impeccable/mocks/screens/index.html   all agreed screen mocks (open in a browser)
.impeccable/mocks/decision/            earlier direction rounds (history only)
.impeccable/surfaces/home.md           direction contract for Home
lib/domain/        pure Dart (no Flutter imports): money, time, enums,
                   parsing/ (contract, extract, ignore, registry, hash, parsers/all.dart)
lib/data/inbox/    InboxProcessor, RawInboxSource, SmsHistoryImporter
lib/domain/email/, lib/data/email/   alert email rules, IMAP reader, sync
lib/data/backup/, android/.../backup/   backup file, weekly copy, restore
lib/domain/transit/, lib/data/repositories/transit_repository.dart   metro cards
lib/domain/credit/, lib/data/repositories/card_facts.dart   what cards owe
lib/domain/brands.dart, lib/data/logos/   which logos there are, and the store
lib/platform/      method channels, raw_inbox_sqlite.dart, sms_bridge.dart
lib/background/    workmanager entrypoint + tasks
android/.../capture/  Kotlin SMS receiver, raw inbox, history import, InboxWork
test/fixtures/     parser fixtures (README.md explains the format)
lib/ui/theme/      tokens.dart (ONLY place for colour literals), typography, theme
lib/ui/widgets/    shared widgets (plan §8.7), golden-tested
lib/ui/haptics.dart, lib/ui/icons.dart
lib/features/      one folder per screen (home, transactions, accounts, settings, debug_inbox, ...)
test/              domain tests, widget tests, goldens in test/ui/goldens,
                   lint test forbidding colour literals, flutter_test_config.dart
                   loads real fonts for goldens
assets/fonts/      Geist (OFL licence included)
```

- 2026-12-21 M1: **SQLCipher** now comes from `package:sqlite3` 3.x via the
  `hooks.user_defines.sqlite3.source: sqlcipher` pubspec block, because
  `sqlcipher_flutter_libs` is an empty EOL shim. `sqlite3` is a direct dep.
  Host tests exercise real SQLCipher (`test/data/encryption_test.dart`).
- Not added: `path_provider`/`path` (unapproved). DB dir comes from a Kotlin
  channel `fyi.procrastinator.phoebe/app` (`filesDir`, `setAllowScreenshots`).
- Riverpod is hand-written providers (`lib/providers.dart`), no codegen used yet.
- Spend definition lives once in `TransactionsRepository._isSpend` (visible
  expense/fee debits, category counts_as_spend or none). Day totals and Home
  show spend only; income is never in a header.
- Manual entry: Add screen's line is `note`; list title falls back
  merchant, note, category, kind. Transfers are two legs plus a link; deleting
  one leg deletes both; transfers cannot be edited, only deleted.
- Credit-card balance is "outstanding" (opening owed + debits - credits).
- Lifecycle re-mask is on paused/hidden/detached only (`inactive` is caused by
  the biometric prompt). Idle re-mask is 2 minutes (`IdleMasker`).
- Not done in M1 (belongs later): masking toggle in Settings, Groups row,
  Paid-from-fund row, merchant rule toggle, Sources list, Review row on Home.

## Gotchas learned

- **Drift shares query streams by SQL text**, ignoring `readsFrom`. Two
  `customSelect('SELECT 1', readsFrom: ...).watch()` are one stream that
  listens to the first one's tables only. Give each its own text.

- Widget tests with Drift: `await tester.runAsync(Future.delayed(50ms))` then
  `pump` to let streams deliver; do not `await db.close()` in teardown (hangs).
  Paused app disables frames; resume through hidden, inactive, resumed.
- Put a fixed height on any slot in `PhoebeNavBar`: a bare `Center` expands to
  the screen when the bar sits in a `Scaffold`.
- Name clash: `isNull` in drift vs flutter_test; `hide isNull` on drift.
- `RaisedSurface`/`RaisedCard` already fire a light haptic on tap (default
  `HapticKind.light`); do not call `Haptics.light()` again in `onTap`.
- Riverpod 3 does not export `StreamProviderFamily`; let the type infer.
  Family keys must compare by value (use an index, not a `Set`).
- Widget tests that open a modal sheet: pump several 200 ms frames before
  tapping inside it, or the tap lands off screen.
- **Android SMS bodies often end with `\n`** (810 of 3,218 HDFC SMS). The
  registry trims trailing whitespace before parsing. Never `rstrip` bodies
  when dumping real SMS for tests: it hid this bug for a day.
- Processing lock has a heartbeat (`owner|millis`, stale after 90 s); a
  skipped UI run retries itself after that. Debug builds log status counts
  and failure reasons as `Phoebe:` lines in logcat (`adb logcat | grep Phoebe:`).
- `RegExp.matchAsPrefix` returns `Match?`; cast to `RegExpMatch?` for groups.

- Import UI from `package:material_ui/material_ui.dart` (the scaffold's choice
  on Flutter 3.50), not `package:flutter/material.dart`.
- Colours only via `context.tokens`. `Color(0x...)` and `Colors.<name>` (except
  `Colors.transparent`) are banned outside `tokens.dart` and enforced by
  `test/lint/no_hex_literals_test.dart`.
- Goldens: regenerate with `flutter test --update-goldens test/ui`, then look
  at the PNGs. Fonts load through `test/flutter_test_config.dart`.
- `Column` inside a `RaisedCard` needs `mainAxisSize: MainAxisSize.min` or it
  stretches in tight tests.
- macOS: `sed -i ''` needs the empty string; there is no `timeout` command.
- Long builds: run in the background and wait for the notification; do not poll.
- Money is integer paise everywhere; display with `formatRupees`.
- The mock generators lived in a temp folder and are gone. The final HTML in
  `.impeccable/mocks/screens/` is the reference; edit those files directly.

## Rules for every session

- Follow plan §14: milestone by milestone, ask before any dependency not in
  plan §1 or approved above, no network calls beyond IMAP, no analytics or
  crash SDKs, keep `domain/` free of Flutter imports, never loosen a regex to
  force-match a message (write a new parser version and a fixture).
- Do not relax plan §8 (design) or §8.9 haptics or §8.11 privacy to save time.
- Every new interactive widget fires the right haptic. Every sensitive amount
  goes through `AmountText(sensitive: true)`.
- Commit at the end of each logical step with a clear message. Never commit
  secrets, signing keys or real personal data. Real message samples go
  anonymised into `test/fixtures/`.
- If a decision is genuinely the user's (look and feel changes, dependencies,
  anything outward-facing), write it under "Questions for the user" and move on
  to other work instead of guessing.
