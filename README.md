<p align="center">
  <img src="assets/brand/icon.png" width="112" alt="Phoebe's icon: a stack of gold, silver and copper coins">
</p>

<h1 align="center">Phoebe</h1>

<p align="center">
  A private expense tracker for Android that fills itself in.<br>
  It reads your bank's messages on your phone, and keeps everything there.
</p>

<p align="center">
  <img src="docs/screenshots/home.png" width="30%" alt="Home: what was spent this month, the budget, and recent payments">
  <img src="docs/screenshots/insights.png" width="30%" alt="Insights: spending by month and category">
  <img src="docs/screenshots/accounts.png" width="30%" alt="Accounts: balances, and what is owed and left on each credit card">
</p>

Phoebe is made for one person's money in India: HDFC and Axis accounts and cards, UPI, and Pune's metro. There is no server, no sign-up and no analytics.

> The people, payments and balances in these screenshots are invented.

## What it does

**Records payments by itself.** Bank SMS and alert emails become payments, also while the app is closed. The same payment told twice, by SMS and by email, counts once.

**Counts things once.** A card swipe is spending; paying the card's bill is not. Refunds come off the purchase they belong to, and money moved between your own accounts is left out.

**Knows what you owe.** What a credit card owes starts from the bank's own latest figure, not from adding up every message ever seen. Limits update themselves when the bank's numbers prove a new one, and cards that share a limit are worked out together.

**Reads your metro card.** Hold a One Pune card to the phone and its last rides come in, with times, fares and what is left on it. Recharge fees are worked out.

**Sorts itself.** Common shops are recognised. Choose a category for a new one once and it is remembered, as a rule you can change.

**Helps you plan.** Monthly budgets, funds to set money aside, groups and trips, and payments that count in another month or are spread over several.

<table>
  <tr>
    <td width="25%"><img src="docs/screenshots/activity.png" alt="Activity: every payment, with search and filters"></td>
    <td width="25%"><img src="docs/screenshots/payment.png" alt="One payment, with the bank message it came from"></td>
    <td width="25%"><img src="docs/screenshots/metro.png" alt="A metro card with its rides"></td>
    <td width="25%"><img src="docs/screenshots/funds.png" alt="Funds: money set aside for a trip, a laptop and a rainy day"></td>
  </tr>
  <tr>
    <td align="center">Every payment</td>
    <td align="center">and where it came from</td>
    <td align="center">Metro rides, by tapping the card</td>
    <td align="center">Money set aside</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/add.png" alt="Adding a payment by hand on a number pad"></td>
    <td><img src="docs/screenshots/add-account.png" alt="Adding an account, by tapping a card or choosing its kind"></td>
    <td><img src="docs/screenshots/private.png" alt="Accounts with every balance hidden"></td>
    <td></td>
  </tr>
  <tr>
    <td align="center">Adding one by hand</td>
    <td align="center">Tap a card to add it</td>
    <td align="center">Balances stay hidden until your fingerprint</td>
    <td></td>
  </tr>
</table>

## Privacy

- The database is encrypted with SQLCipher. Its key is made on the phone and kept in the Android Keystore.
- Balances, income and what you owe are hidden until you unlock them, and hide again when you leave. Screenshots are blocked unless you allow them.
- When a card is tapped, only its last 4 digits are kept. Nothing is charged.
- Backups are one file, locked with your own password. A spreadsheet export is there too; that one is not locked.

Phoebe uses the network for five things only:

| What | Where | What is sent |
|---|---|---|
| Bank emails, if you connect a mailbox | your mail server, read-only | your login |
| Exchange rates, for foreign payments | api.frankfurter.dev | a currency and a date |
| Logos of known banks and shops | fixed addresses in `lib/domain/brands.dart` | nothing about you, though the logos asked for hint at where you shop |
| A newer Phoebe, at most once a day; the APK only when you press Update | this repository's releases on Ghost | nothing |
| Searching for another logo | Apple's app search | the words you type, only when you press search |

## What it can read

| | SMS | Email | Other |
|---|---|---|---|
| **HDFC Bank** | account, debit card, credit cards, UPI, bills | the same, except incoming IMPS and payments to most credit cards | |
| **HDFC Pixel cards** | spends, payments, bills | spends, payments, bills | |
| **Axis Bank** | account, credit cards, UPI, bills | account, credit cards, UPI | |
| **One Pune card** | | | by tapping it |
| **Axio** | | | its CSV export |

Every format comes from a real message and has a test with an anonymised sample. A message Phoebe cannot read is never guessed at: it waits in **Settings > Debug inbox**.

## Install it

Take the APK from the [latest release](https://web.ghost.procrastinator.fyi/phantomknight287/phoebe/releases). Nearly every phone needs `arm64-v8a`. Android 10 or newer.

Android holds back SMS and notification access from apps installed this way. If Phoebe cannot be allowed to read SMS, open **Android settings > Apps > Phoebe > ⋮ > Allow restricted settings** first.

**First start**

1. **Settings > Allow SMS access**, then **Import past bank SMS**. Accounts and cards appear by themselves.
2. **Settings > Bank emails**, with an [app password](https://support.google.com/accounts/answer/185833) for Gmail.
3. **Accounts > +** for anything missing: tap a card, or choose what it is.
4. **Settings > Backup and restore**, and write the password down.

## Build it

You need Flutter 3.50 or newer and the Android SDK (API 37).

```sh
flutter pub get
flutter build apk --release --split-per-abi
```

The files are in `build/app/outputs/flutter-apk/`. Use release builds on a phone; debug builds stutter.

Without `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`) a build is signed with your machine's debug key. Android will not install a build over one signed with another key, and uninstalling deletes the data: make a backup in Phoebe first, then restore it.

## Work on it

```sh
tool/check.sh                                   # analyze and test, failures only
dart run build_runner build                     # after changing the tables
flutter test --update-goldens test/ui           # then look at the images
SCREENSHOTS=1 flutter test test/screenshots     # draw this page's screenshots again
```

```
SMS ── Kotlin receiver ──┐
Email ── IMAP ───────────┼─> raw events ─> parsers ─> same payment? ─> category ─> transfers and bills
CSV import ──────────────┘   (never changed)                                       │
Metro card ── NFC ─────────────────────────────────────────────────────────────> SQLCipher ─> screens, widgets
```

| Where | What |
|---|---|
| `lib/domain/` | The rules, in plain Dart: parsing, duplicates, categories, transfers, credit limits, metro cards |
| `lib/data/` | Database, message pipeline, email, backup |
| `lib/features/` | One folder per screen |
| `lib/ui/` | Theme, colours, shared widgets |
| `android/` | SMS capture, card reading, backup copies, home screen widgets |
| `test/fixtures/` | A sample for every message format |

Read [`LEDGER.md`](LEDGER.md) first: it says where the work stands and why things are as they are. [`plan.md`](plan.md) is the full design, [`PRODUCT.md`](PRODUCT.md) the idea, and [`CHANGELOG.md`](CHANGELOG.md) what changed.

A few rules hold everywhere: money is whole paise, never a decimal; bank formats are never made up; colours come only from the theme; and no new dependency or network call without deciding so first.

## Not done yet

- Card statements as PDF
- Payment app notifications: they can be collected (**Settings > Developer > Payment notifications**), but not read yet, for want of real examples

The `ios`, `web`, `macos`, `linux` and `windows` folders are Flutter's defaults and unused.

## Licence

[AGPL-3.0](LICENSE). You may use, change and share Phoebe, but a changed version you give to others, or let them use over a network, must come with its source under the same licence.

Bank and shop logos and names belong to their owners. The Geist font has its own licence, in `assets/fonts/`.
