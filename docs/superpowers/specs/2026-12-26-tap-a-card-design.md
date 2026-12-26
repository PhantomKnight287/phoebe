# Tap a card

Approved by the user on 2026-12-26, after a test on their One Pune metro card.

## Why
The metro card sends no messages, and bank SMS for small payments stop in
January 2027. The card itself remembers its last 9 rides and its balance, so
Phoebe records what the card says and never guesses daily rides (the user may
skip the bus, take a Rapido, or be on leave).

## What it does
- "+" > tap: a metro card becomes a wallet with its rides; a bank card opens
  its form with the last 4 digits and network filled in.
- On any screen, tapping a known metro card adds its new rides, never twice.
- Rides older than the card remembers: one line per month, its total from the
  balance, split over months by working days.
- Recharges: the bank payment becomes a transfer to the card, plus a fee that is
  spending (1.8% up to 12 rupees, plus GST; editable). Found by payee, or by an
  amount that is exactly a recharge the card shows. If neither, the user is asked.
- A recharge is on the chip only after a station visit: until then "waiting".
- No notifications. The row says when it was last updated.

## Approaches
- Read the card (chosen): exact, no messages needed.
- A daily deduction: wrong on every day off.
- Following the bus fare: wrong whenever the user does not take the bus.

## Rules
The full card number never leaves `EmvCard.kt`. A log that does not add up, or
is not from One Pune, is refused as a whole. Money on the card is always the
figure on the chip.

## Not in this
Other cities' cards, reading a card with the app closed, notifications.
