# Changelog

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
