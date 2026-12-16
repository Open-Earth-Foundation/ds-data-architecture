# Expectations

> What must hold for each domain: how values are worked out, what the data allows, what moves between apps, and what the app does.

This follows the Expectations tab of the concept model sheets, in the sheet's wording. An expectation added during a review, because something must be built that the sheet doesn't say yet, has status `new` and names the review decision; it goes to the sheet's owner to add. Each row has a kind, the same three as the sheets' open questions (structural, rule, reference value), and says where the logical model meets it. Where the model can't show it, such as what the app does, it is handed on to the app team. The concept files point to each expectation from the attribute or relationship it is about.

| File | What it is |
|---|---|
| `template.yaml` | What an expectation is, how to write one, and the three kinds |
| `<domain>-expectations.csv` | One domain's expectations, such as `reference-expectations.csv`. Each comes in as its domain is reviewed |
| `ghgi-expectations.csv` | GHGI: the sheet's 30 expectations (ghgi-2 to ghgi-31, numbered by sheet row) and one new one from the review (ghgi-1). Draft, 16 Dec |

To add an expectation, add a row following `template.yaml`, with the next free `<domain>-<number>` id. Open points stay on the sheet. A data flow expectation moves into `contracts/` once that contract is written.
