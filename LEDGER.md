# LEDGER: handoff log for Phoebe

This file is the memory of the project. Whoever (human or agent) works next
reads it **first**, does the next task, and updates it **last**. Conversation
context does not survive; this file does.

Last updated: 2026-12-20 (end of M0 session). Update the date each time.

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
| M1 Data layer and manual entry | **Next** |
| M2 SMS capture, parser framework, debug inbox | Not started. Needs user SMS samples (see blockers) |
| M3 Notification listener | Not started. Needs user notification samples |
| M4 Dedup and categorisation | Not started |
| M5 Transfers and credit cards | Not started |
| M6 Email (IMAP) | Not started. Needs user email samples |
| M7 Home and Insights (and widgets) | Not started |
| M7A Groups and Funds | Not started |
| M8 Statements, backup, polish | Not started. Needs a real card statement |

## Current milestone: M1 (data layer and manual entry)

Acceptance (plan §12): add accounts and transactions by hand. Data survives an
app restart and is unreadable without the key.

- [ ] Add the §1 dependencies this milestone needs: `flutter_riverpod`,
      `riverpod_annotation`, `drift`, `sqlcipher_flutter_libs`,
      `flutter_secure_storage`, dev: `build_runner`, `riverpod_generator`,
      `drift_dev`. All are listed in plan §1, so they are approved.
- [ ] `lib/data/db/`: Drift tables per plan §4 (all of them, even those used
      later), `schemaVersion = 1`, step-migration scaffold, never destructive.
- [ ] SQLCipher: random 32-byte key generated on first run, stored with
      `flutter_secure_storage` (Android Keystore). Test: file unreadable without key.
- [ ] `lib/domain/money.dart` already exists (integer paise). Add a `Paise`
      helper if useful. Never use `double` for money.
- [ ] Seed categories (plan §4) with category colour tokens from
      `PhoebeTokens.categories` and Lucide icon names.
- [ ] Repositories + DAOs (accounts, transactions, categories). Riverpod providers.
- [ ] Real app shell replacing the kitchen sink as home: `PhoebeNavBar`
      (Home, Activity, Insights, Accounts) with the add key; keep the kitchen
      sink reachable from Settings or a debug route.
- [ ] Accounts: list (use `AccountCard` / `CreditCardCard`), add/edit account
      form. Accounts | Funds segmented control on the tab (Funds is empty for now).
- [ ] Add transaction screen: the Dime-style keypad from the mock
      `.impeccable/mocks/screens/add.html` (Expense | Income | Transfer toggle,
      amount, note, category / account / time chips, lime confirm key).
- [ ] Activity list grouped by day (mock `activity.html`), transaction detail
      sheet (mock `detail.html`).
- [ ] Home screen (mock `home.html`) wired to real data: spent this month,
      income and net masked by default, 30-day bars, stacked category bar,
      recent transactions, accounts strip.
- [ ] Privacy: replace the unauthenticated reveal with `local_auth`
      (approved). Fingerprint with device-credential fallback. Re-mask on
      background, screen off, or 2 minutes idle (plan §8.11). Set `FLAG_SECURE`
      from Kotlin `MainActivity`.
- [ ] Tests: in-memory Drift DB tests, migration test, key test, repository tests,
      new goldens for new widgets. Keep `domain/` free of Flutter imports.
- [ ] `CHANGELOG.md` entry for M1.

## Blockers that need the human (do not guess; park the work and keep going elsewhere)

- **On-device check of M0** on the Galaxy Z Flip 8, inner display and cover
  screen. No device was attached. Also confirm the real cover display size
  (mocks assume an illustrative 340x376 dp). The Android debug build
  (`flutter build apk --debug --target-platform android-arm64`) was started but
  stopped by the user; it has never completed, so **Android compilation is
  unverified**. Run it in the background and do not poll it. First Gradle run is slow.
- **M2 needs real SMS samples** (3 to 5 anonymised per bank/card message type).
  plan §0 and §5.3: do not invent bank message formats. Build the framework,
  ignore list, registry, debug inbox and fixture harness, then stop and ask.
- **M3** needs notification samples (GPay, PhonePe, bank app, card app).
  **M6** needs email samples. **M8** needs a real card statement PDF.
- Cover screen real dimensions (above).

When blocked on samples, write the exact request into this file under
"Questions for the user" and continue with unblocked milestones (M4 and M5
domain logic can be built against hand-written `ParsedTxn` objects).

## Questions for the user

- (none open besides the blockers above)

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
lib/domain/        pure Dart (no Flutter imports): money.dart so far
lib/ui/theme/      tokens.dart (ONLY place for colour literals), typography, theme
lib/ui/widgets/    shared widgets (plan §8.7), golden-tested
lib/ui/haptics.dart, lib/ui/icons.dart
lib/features/      one folder per screen (only debug_kitchen_sink so far)
test/              domain tests, widget tests, goldens in test/ui/goldens,
                   lint test forbidding colour literals, flutter_test_config.dart
                   loads real fonts for goldens
assets/fonts/      Geist (OFL licence included)
```

## Gotchas learned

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
