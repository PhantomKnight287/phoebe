# Phoebe: instructions for agents

Read `LEDGER.md` first. It says where the last session stopped, what to do
next, what is blocked on the user, and the rules. Update it before you finish.

Then read the relevant parts of `plan.md` (behaviour, data model, milestones),
`PRODUCT.md` (product facts), and plan §8 (design system).

Quick commands: `flutter analyze`, `flutter test`,
`flutter test --update-goldens test/ui` (then inspect the PNGs).

Non-negotiables: money is integer paise; colours only from `PhoebeTokens`;
haptics through `Haptics`; sensitive amounts masked by default; no network
beyond IMAP, Phoebe's own releases on Ghost (`lib/data/update`: asked at most once a day, the APK only when the user presses Update), exchange rates (`lib/data/fx`: a currency and a date, nothing else) and brand logos (`lib/data/logos`: the fixed addresses in `lib/domain/brands.dart`, and Apple's app search with only the words the user typed, only when they press search, rate limited); ask before adding dependencies not listed in plan §1 or in
`LEDGER.md`; never invent bank message formats.
