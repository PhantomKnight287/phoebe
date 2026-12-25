# Counting a payment in another month, and vendor images

Agreed with the user in conversation, 2026-12-25.

## Counts in

**Why.** A ₹1,000 metro recharge made in November is December's travel. A
yearly insurance payment is not one month's spending. "Could be anything."

- An expense or fee has a **Counts in** row: the month it was paid unless
  changed. **Move** it whole to one month, or **spread** it over 2 to 36
  months from a chosen one.
- **Follows the chosen months:** the month's total, categories, budgets,
  month charts, groups.
- **Follows the payment date:** balances, card bills, an account's own "this
  month", daily bars, the day page, funds, and trips (the whole amount).
- **Lists.** In a month it counts in: its share, with "Paid 28 Nov". In the
  month it was paid but does not count: grey, with "Counts in December".
- Shares are whole paise and add up exactly. Refunds come off the purchase
  first, so they follow it.
- Set from the transaction page, or while adding an expense.

Storage (v10): `transactions.counts_from` (start of the first month, null for
the payment's own) and `counts_months` (1 is a move).

## Vendor images

- Tapping the image on a transaction page chooses for that vendor, everywhere:
  a built-in logo, a photo from the phone, no logo, or automatic.
- Built-in ones now include about 45 more shops, Hamleys among them, each
  looked at first.
- Photos are cropped square, shrunk to 256 px and kept in the app's private
  storage. They never leave the phone. "Erase all data" deletes them.
- Needs a vendor: a payment that names nobody has nothing to remember it by.

Storage (v10): `merchants.logo`: empty (automatic), `none`, `brand:<id>` or
`photo:<file>`.

## Approaches

- Changing the payment date instead of adding a month: breaks balances,
  matching and duplicate detection. Rejected.
- Splitting into several transactions: breaks the link to the bank's message.
- Added later the same day, approved by the user: "Search more logos" sends
  the typed words to Apple's app search, only when pressed, 10 a minute.
- Letting the user type a website for a logo: would send typed text to Google.
  Not done; the list and photos cover it.
