# Contracts

> The agreement at the handover between two apps: what one gives the other, and the query that works out each value from the provider's tables.

A contract lists each value the receiving app needs and how it is read from the provider's tables in `schema/`, as SQL. Writing a value as a query tests the model: if it can't be written, something is missing. How an app behaves on its own is an expectation (`expectations/`), not a contract.

Contracts use our own small YAML format. It holds the same content as the [Open Data Contract Standard](https://bitol-io.github.io/open-data-contract-standard/) (ODCS), so a contract can move there later if the team wants a standard.

| File | What it is |
|---|---|
| `template.yaml` | How to write a contract: the fields we use, in order |
| `ghgi-to-report.yaml` | GHGI to Report: a first set of seven data points, from Stefania's mapping (draft) |
| `third-party-data-to-ghgi.yaml` | Third-party data to GHGI: what GHGI can rely on from Data Products. Lists the values and points to the API models in data-products, where the detail lives (draft) |

The conventions every contract follows are in `conventions.md`, under Contracts.

## Reading a value

Each value is one entry under `values`:

| Field | What it says | Example |
|---|---|---|
| `id` | The consumer's id for it | GHG-212 |
| `description` | What it is, in plain words | Scope 1 CO2 from commercial buildings, from I.2.1 |
| `rule` | How it is worked out, in one sentence | Fossil CO2 on I.2.1 from commercial, combined or not split activities |
| `query` | The SQL | `SELECT SUM(e.co2e_amount) FROM ghgi.emission e ...` |

`:inventory_id` in a query stands for the inventory being handed over, as it stood in its locked Ready to Report version.

## Report requirements

Report's requirements are spread over several documents. What each one is, and what it is used for here:

| Document | Owner | What it is | Used here for |
|---|---|---|---|
| [Report concept model](https://docs.google.com/spreadsheets/d/15uSrkx-EcQRHuoRawPkAT4IKPjGuuEkX8TWBY6p0OeU) | Ayinawu | Report's own concepts: submissions, answers, approvals. Tagged v1.1, not reviewed here yet | Report's schema, later |
| [Data Point Master](https://docs.google.com/spreadsheets/d/1s7Nm2FLpL1RJNCxbmskby8eGIQZiEktezUL6mnypMfY) | Olivia (C40) | Every Report data point, with its id (such as GHG-101) and which network and level asks for it | The ids in the contract |
| [GHGI data form proposal](https://openearthfoundation.slack.com/archives/C0BT6NU454K/p1797447312868559) | Esin (C40) | The GHGI data Report shows, laid out by CRF category (16 Dec) | What Report needs from GHGI |
| [GHGI to Report mapping](https://docs.google.com/spreadsheets/d/1LKKzRUHJe8_bVWKOrnwXi9vsfA7AtuMFn8lCJ0mJc9Y) | Stefania | For each Report data point, the GHGI field that fills it and how. Draft (17 Dec), being validated | The source of `ghgi-to-report.yaml`. Its open points stay there |
| [GHGI → Report](https://docs.google.com/document/d/1cywrP6GcxadQZWzC-d7RvpeqdW3zY4Gy) | Ayinawu | The first mapping (November), built on an earlier Report sheet | Reference only |

The questionnaire's wording belongs to C40 and GCoM, so the contract keeps only the data point ids, with our own short description of each.
