# Changelog

## 0.1.5 (2027-01-01)

- Phoebe looks for a newer release when it opens, at most once a day, and says so on Home. One press downloads the right file, checks it, and hands it to Android to install. What's new opens the release notes.
- A credit card whose bill is paid in full says "bill paid" instead of "due in 3 days", until the due date has passed.
- A fund's progress is a thin bar under its name, not a ring beside its amount.
- A fund's own page is redrawn: no ring, a card in its colour with a progress bar, its target, date and group to tap and change, and a history that says what was left after each entry.
- Payment notifications: an app's name opens the notifications kept from it.
- "Payment apps" moved to Settings > Developer as "Payment notifications": it only collects examples and adds no payments yet.
- The Debug inbox shows and copies a message's title too.

**0.1.4** (2026-12-30): a One Pune card can be read again after a recharge: the empty record a recharge leaves on it made Phoebe refuse the whole card. A recharge fee taken out of the amount paid (1,000 paid, 985.80 on the card) is recognised, and no longer looks like money still waiting for the station.

## Reserve (2026-12-29)

- A bank account, wallet or cash can have a **reserve**, such as a minimum balance. It stays in the balance but is never counted as usable or free money (schema v14).
- An account that falls below its reserve is said once, in Review and in a notification without amounts.
- Waiting for a busy database now lasts as long as meant in debug builds and tests too.

**0.1.3** (2026-12-29) is the release with the reserve above.

**0.1.2** (2026-12-27): when processing is already running, importing past SMS, Try again and the background task wait for it instead of quietly doing nothing, and say so if it stays busy. Messages that failed for want of an account are read again after an account change even if processing was busy then.

**0.1.1** (2026-12-26): restoring a backup no longer freezes before the restart.

**0.1.0** (2026-12-26) is the first release, with everything below.

## Cards, metro, email and backup (2026-12-26)

- **Credit cards:** what is owed starts from the bank's latest bill or available limit. Bills are read, limits update themselves on proof, and with nothing reliable there is no number (schema v11).
- **Adding accounts** asks what it is first. A debit card is only a number and a bank account.
- **Tap a card** to add it. A One Pune metro card brings its rides and balance; recharges are transfers and only their fee is spending.
- **HDFC Pixel emails:** spends, payments and bills, from a second address.
- **Backup:** one file locked with a password, kept up to date every week, and restore with a way back. Android's own backup is off.
- **Export** of any days as a CSV file, and a **rules** screen: see, search, change and remove what Phoebe has learned.
- **Rules** open on their payments, and names can be added to the built-in ones. **Categories** can have a description and a photo or app logo, and there are 158 icons (schema v13).
- Payment apps' notifications can be collected, as examples for later.
- Licensed under the AGPL-3.0.
- Payments are shown to the paisa; only totals from 1,000 rupees up are rounded.

## M7 and M7A: Insights, widgets, groups and funds (2026-12-25)

- Monthly budgets, spending by month and category, four home screen widgets.
- Groups and trips, funds, and payments that count in another month or over several.
- New flat look, logos for banks and shops, showcase mode, exchange rates for foreign payments.

## M6: Bank emails (2026-12-25)

- Alerts over IMAP, read-only, from several mailboxes. Only emails the bank signed are read.

## M5: Transfers and credit cards (2026-12-23)

- Bill payments, transfers between own accounts and refunds are matched, and can be undone. Cards can share a limit.

## M4: Categories (2026-12-23)

- Known shops sort themselves, choices are remembered, and unknown ones are asked about in Review and in a notification.

## M2: SMS (2026-12-22)

- Capture with the app closed, import of past SMS, HDFC, Axis and PayZapp formats, duplicates merged, Axio import, debug inbox.

## M1: Data layer and manual entry (2026-12-21)

Built
- Drift schema for every plan §4 table, `schemaVersion = 1`, additive step-migration scaffold, seeded categories (`lib/data/db/`).
- SQLCipher database. A random 32-byte key is created on first run and kept in secure storage; the app refuses to open without SQLCipher and never recreates the database on error.
- Repositories for accounts, transactions, categories and settings; one shared definition of "spend".
- App shell with the four tabs and add key. Home (spent this month, 30-day bars, category bar, recent, accounts strip), Activity (by day, search, filters), Add transaction keypad, transaction detail sheet, Accounts with add/edit/archive, basic Insights, Settings.
- Privacy: `local_auth` reveal with device-credential fallback, re-mask on background and after 2 idle minutes, `FLAG_SECURE` from Kotlin with a Settings switch.
- IST time helpers and a paise parser (no `double`).

Tested
- Real SQLCipher on the host: unreadable without the key or with a wrong key, data survives reopen.
- Repository, balance, transfer, spend and income tests on an in-memory DB; time and money tests.
- App-flow widget tests: empty state, add expense, masked income, failed and successful reveal, re-mask on background and after idle.

Changed from the plan
- `sqlcipher_flutter_libs` is end-of-life; SQLCipher now comes from `package:sqlite3` 3.x via a pubspec build hook. `sqlite3` is a direct dependency.
- No `path_provider`; the DB directory comes from a Kotlin method channel.

Not verified
- Android build and the on-device checks (biometric prompt, FLAG_SECURE, Keystore, restart) have not run.

## M0: Scaffold and design system (2026-12-20)

Built
- Design direction "Big number" recorded in `plan.md` §8 from the Axio, Dime and CRED references (`docs/refs/`), with mocks in `.impeccable/mocks/screens/`.
- Tokens as a `ThemeExtension` (`lib/ui/theme/tokens.dart`), Geist typography with tabular figures, dark-only theme with no Material elevation or surface tint.
- Raised-surface recipe (edge, top highlight, hard lower edge, press-in on touch-down) and the full widget set from §8.7 plus `PhoebeNavBar` (two tabs, add key, two tabs), `EyeButton`, `PhoebeSegmented`, `ProgressBar`.
- Privacy masking (`PrivacyController`, `AmountText(sensitive: true)`): income, balances and outstanding amounts show `₹•••••` until revealed; the app re-masks when it leaves the foreground.
- `Haptics` helper (selection, light, medium, heavy, success) wired into every interactive widget.
- `formatRupees` (en_IN grouping, integer paise) in `lib/domain/money.dart`, which has no Flutter imports.
- Kitchen sink screen (`lib/features/debug_kitchen_sink/`) rendering every component.

Tested
- Money formatting, privacy masking, haptic calls, nav symmetry, kitchen sink at 1.3 font scale.
- Hex-literal lint: no colour literals outside `tokens.dart`.
- 10 golden images (dark) with the real Geist and Lucide fonts.

Changed from the plan
- Icons use `lucide_icons_flutter`; `lucide_icons` no longer compiles on current Flutter.
- Added `intl` (listed in the plan).

Not done yet / needs the user
- Not run on the Galaxy Z Flip 8 (inner display and cover screen): no device was attached. M0 acceptance still needs that check.
- Biometric reveal (`local_auth`) and `home_widget` are approved but not wired yet; the kitchen sink reveals without authentication.
- Package id is `fyi.procrastinator.phoebe` (from the scaffold); plan.md now says so. minSdk set to 29. arm64-only ABI filtering is not set up yet.
