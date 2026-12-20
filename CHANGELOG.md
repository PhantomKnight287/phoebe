# Changelog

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
