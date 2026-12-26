# Credit cards that just work

Approved by the user on 2026-12-26 ("the best technology is the one that just
works in background without you thinking twice").

## Why
Owed was the sum of every message since the first one. Fees, which banks never
text, and missed messages piled up for ever: a replay of the real messages gave
12,589 owed on a card with a 10,000 limit that really owed 1,291. Adding a card
showed a long form, and a debit card went through the credit card's.

## What a card owes
From the newest thing known for sure, plus only what happened since:
1. the bank's available limit (`limit - available`),
2. the bank's bill total, if it is more than 3 days newer than 1 (a bill can
   miss payments not yet posted, so a limit from the same days is better),
3. what the user said they owe, if newer than both.
Without any of these the old sum counts only for cards kept by hand or given an
opening figure. Otherwise no number is shown. Owed + left = limit, both >= 0.
All of it is per limit, so cards sharing one are worked out together.

## The limit keeps itself up to date
Only on proof, never a guess:
- a payment after which exactly N thousand is available: nothing is owed;
- bill total + available limit is exactly N thousand;
- more is available than the limit allows, by a jump of exactly N thousand.
What the user types wins until newer proof arrives. If the bank contradicts the
limit without proving a new one, the limit is not used in the sums.
Bill and due days fill themselves in when empty.

## Adding
"+" asks what it is first: bank account, credit card, debit card, wallet, cash.
A credit card asks bank, last 4, limit, owed now; the rest is under "More". A
debit card asks its last 4 and its bank account. A number Phoebe already knows
from messages updates that card, never makes a second one.

## Approaches
- Bank facts as anchors (chosen): errors cannot outlive a bill.
- Clamping the old sum to the limit: hides the error, still wrong.
- Asking the user to correct balances: work for them, wrong again next month.

## Not in this
Bill totals of card 3453 (its SMS has none), PDF statements (M8), EMIs.

## Order of work
1. `limits.dart` (pure) 2. bill parsers and fixtures 3. schema v11 `owed_marks`,
`limit_at` 4. processor and summaries 5. add screen and forms 6. replay of the
real messages 7. install, check, LEDGER and CHANGELOG.
