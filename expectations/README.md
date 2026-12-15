# Expectations

> What must hold for each domain: how values are worked out, what the data allows, what moves between apps, and what the app does.

This follows the Expectations tab of the concept model sheets. Each row has one of four types, so they can be told apart: calculation, data, data flow and behaviour. The concept files point to each expectation from the attribute or relationship it is about.

| File | What it is |
|---|---|
| `template.yaml` | What an expectation is, how to write one, and the four types |
| `<domain>-expectations.csv` | One domain's expectations, such as `ghgi-expectations.csv`. None yet: each comes in as its domain is reviewed |

To add an expectation, add a row following `template.yaml`, with the next free `<domain>-<number>` id. Open points stay on the sheet. A data flow expectation moves into `contracts/` once that contract is written.
