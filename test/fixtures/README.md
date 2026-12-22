# Parser fixtures (plan §5.3)

Real messages only, anonymised (replace names, account digits beyond what
the parser needs, reference numbers and balances with plausible fakes, but
keep the exact wording, spacing and punctuation).

```
test/fixtures/<parser_id>/NN.txt    message body, verbatim (one trailing newline is ignored)
test/fixtures/<parser_id>/NN.json   metadata and expected result
test/fixtures/_negative/NN.txt      messages that must NOT become transactions
```

`NN.json`:

```json
{
  "source": "sms",
  "origin": "AD-BANKSX",
  "receivedAt": "2026-12-05T14:30:00+05:30",
  "expect": {
    "direction": "debit",
    "amountPaise": 25050,
    "occurredAt": "2026-12-05T14:30:00+05:30",
    "accountLast4": "1234",
    "instrument": "creditCard",
    "merchantRaw": "SOME MERCHANT",
    "refNo": null
  }
}
```

Only the fields listed in `expect` are compared. `"expect": null` in a parser
folder means that parser must not read the message. In `_negative/`, add
`"ignored": "ignore.otp.v1"` to require a specific ignore rule.

Every parser in `lib/domain/parsing/parsers/all.dart` must have a folder here
with at least one sample, and every folder (except `_`-prefixed ones) must
belong to a parser. `test/domain/parsing/fixtures_test.dart` enforces both.
