# Accounts form, shared limits, brand logos, day page, typed commas

Approved by the user in conversation, 2026-12-25.

**Why.** The account form looks bad and does not explain its fields. A shared
credit limit lists its cards as "••3453", which says nothing, and with eight
cards is unusable. Rows would be quicker to read with real brand logos.

## What it does

- **Form.** Type first, then only that type's fields. Bank is picked by logo
  (with Other for free text). Every card field has a one-line explanation:
  - Nickname: "What you call it. Shown everywhere in Phoebe."
  - Last 4 digits: "Matches bank messages to this card."
  - Credit limit: "The most the bank lets you owe."
  - You owe right now: "Unbilled spends count too."
  - Bill made on: "The day each month your statement is made."
  - Pay by: "The day each month the payment is due."
  Days are picked, not typed. Sharing a limit is possible while adding a card.
- **Card names.** The nickname wins. Without one: "RuPay card ••3453", or
  "Credit card ••3453" when the network is unknown.
- **Shared limits.** One collapsed row with a name the user chooses, default
  "HDFC shared limit", and "8 cards". Tapping it shows each card's logo,
  name, last 4 and amount owed. Tapping a card opens it.
- **Logos.** Full colour. Downloaded the first time each is needed, kept on
  the phone, reused forever. Banks and card networks from Cashfree's public
  logo CDN, shops from Google's icon service. On account rows, the bank
  picker, card networks and recognised shops. Anything else, and anything not
  downloaded yet, keeps today's icon.
- **Home bars.** Tapping a day's column opens that day, with previous and next.
- **Numbers.** Indian commas appear while typing in every money field; pasted
  commas and a pasted rupee sign are accepted.

## Privacy

The user chose downloading over bundling, accepting that the CDN can see
which logos were asked for. Limits on that: a request holds only a fixed
address from the built-in brand list, never a payee name, amount or account
number. No cookies. Each logo is asked for once. "Erase all data" deletes them.

## Approaches

- Bundled images: nothing leaves the phone. The user preferred downloading.
- Simple Icons: one colour only, so Mastercard is wrong. Rejected by the user.
- **Picked:** full-colour PNGs from Cashfree and Google. Checked by eye on
  2026-12-25: all sharp. PNG needs no new dependency. Google's bank icons are
  only 16 px, which is why banks come from Cashfree.

## Not included

Logos in notifications or home screen widgets; guessing a logo for unknown
shops; users uploading their own.
