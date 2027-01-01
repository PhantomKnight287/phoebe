# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Stack

Flutter (Dart 3) with Material 3 widgets under a fully custom theme; Riverpod; Drift + SQLCipher; WorkManager; Kotlin for always-on capture (NotificationListenerService, SMS receiver). Decided in `plan.md` §1. The Flutter-scaffolded `ios/`, `web/`, `macos/`, `linux/`, `windows/` folders are unused.

## Users

One person (the owner), on a Samsung Galaxy Z Flip 8. They track personal spending in India and want it to happen in the background with little attention. No other users, no accounts, no sharing.

## Product Purpose

Phoebe is a personal, fully on-device expense tracker that replaces an SMS-based tracker with two failures: the user's bank is stopping SMS alerts for transactions under ₹500, so SMS alone misses most small spends; and the old tracker counted a credit-card swipe and the later card bill payment as two expenses.

Success: small UPI spends are captured within seconds from app notifications, card swipes count once at swipe time, bill payments never count as spend, and merchants like Zomato, Swiggy, Blinkit, Zepto, TPDDL, BSES, IGL, MNGL, Jio and Airtel categorise themselves with zero taps.

## Positioning

No server, no backend, no cloud, no analytics. Capture runs from the device's own notifications, SMS and the user's own mailbox over IMAP, parsed by deterministic per-bank parsers with no LLM. Data is encrypted at rest. A hosted tracker cannot truthfully make these claims.

## Operating Context

- Sideloaded with the user's own signing key; never published, so any permission is allowed (READ_SMS, RECEIVE_SMS, notification listener, POST_NOTIFICATIONS).
- Capture is dumb and durable (Kotlin queues raw events); processing is smart and re-runnable (Dart parsers, dedup, categoriser, transfer matcher). Raw events are immutable and can be reprocessed.
- Sources: notification listener (GPay, PhonePe, Paytm, CRED, Gmail, bank/card apps), SMS (live and historical import), IMAP email, manual card-statement PDF import and reconciliation.
- Daily use is mostly glanceable: month-to-date spend, categorising the occasional unknown merchant from an actionable notification, and a Review queue.
- Android 10+ (min SDK 29), arm64 only. Z Flip inner display; hinge-safe, single-column layouts. The cover screen is a first-class target: the app must run well there, fully usable without unfolding (see `plan.md` §8.8).

## Capabilities and Constraints

- Money is integer paise, never floating point. Amounts display in `en_IN` grouping (₹1,23,456); timestamps stored UTC, shown in IST.
- Spend = expense debits in categories that count as spend, minus refunds. Transfers (card bill payments, self transfers, wallet top-ups) and investments never count as spend.
- Accounts: bank, credit card, wallet, cash. Cards show outstanding, limit, statement and due dates.
- Groups answer "how much did I spend on X?" (backward-looking, overlapping, never shown as shares of a whole). Funds answer "how much have I set aside for X?" (forward-looking virtual envelopes, never move real money).
- Budgets on categories and groups. Review queue for uncategorised, low-confidence, unknown-account, unconfirmed bill-match and duplicate items. Sources screen surfaces silent capture failure. Debug inbox for unparsed messages.
- Encrypted backup/restore, CSV export. Secrets live in the Android Keystore.
- Parsers are built only from real user-provided message samples; never invent bank message formats.
- Only network traffic allowed is IMAP to the user's own mailbox, and exchange rates from api.frankfurter.dev (the user asked for them, 2026-12-25; only a currency code and a date are sent), and brand logos from Cashfree's logo CDN, Google's icon service and Apple's app icon CDN (the user asked for them, 2026-12-25; each is downloaded once and kept, from a fixed list of addresses). Phoebe's own releases are looked up on Ghost at most once a day, and an APK is downloaded only when the user presses Update (the user asked for it, 2027-01-01). When the user presses "Search more logos", the words they typed go to Apple's app search (approved 2026-12-25; at most 10 a minute). No dependencies beyond `plan.md` §1 without asking.
- Open: the salary-nudge threshold, the user's bank/card apps, and own-VPA list are user-set at runtime.

## Brand Commitments

- Name: **Phoebe** (the repo and package name). `plan.md` uses the working name "Ledger" and package id `fyi.procrastinator.ledger`; the user chose Phoebe as the product name, so `plan.md` should be read with that substitution until the package id is reconciled (open decision).
- Voice: calm, plain, sentence case, no exclamation marks, no "Oops!" copy.
- Design references (user-chosen, 2026-12-20): **Axio** (Android, Indian expense tracker; screenshots to be added to the repo), **Dime** (github.com/rafsoh/dimeApp, iOS) and **CRED**. From them the user wants: a rich, rewarding, premium feel; a dark high-contrast base; tactile depth on cards and buttons; bold typography and motion; coloured category tiles and soft cards as in Dime. The result must read clearly as a multi-account expense tracker, not a generic list.
- Direction chosen 2026-12-20: **"Big number"** (Dime's one big friendly number on a dark Axio-style card base, with CRED-like tactile depth, lime accent, vivid category colours). `plan.md` §8 has been rewritten to match; it supersedes the earlier flat, neutral-first rules. Still binding from the user's earlier brief: it must not feel daunting (few numbers at once, no alarm-red framing, no clinical bank look, no jargon-heavy charts) and no red for every debit.

## Evidence on Hand

- `plan.md` (full build plan).
- User has screenshots of the old SMS tracker (not yet in the repo); they show what it did well and should be added before design work leans on them.
- No real, anonymised SMS, notification or email samples in the repo yet. Do not fabricate bank message formats or realistic merchant data beyond clearly labelled placeholders.

## Product Principles

1. Capture must not depend on attention: it survives app kill, and silence is detected and surfaced.
2. Never count the same money twice: one payment seen across notification, SMS and email is one transaction.
3. Private by construction: on-device only, encrypted at rest, no phoning home.
4. Trust through provenance: every transaction can show the raw messages it came from, and automatic links are always undoable.
5. A calm tool, not an engagement product: restrained, glanceable, no celebration.

## Accessibility & Inclusion

Respect the system "remove animations" setting. Amounts use tabular figures so columns align. No other requirements established.
