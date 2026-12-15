# Conventions

> How things are named and written in this repo, so everyone builds the same way.

These are the habits agreed so far. Each one applies everywhere in the repo unless its section says otherwise. To change one, change it here first.

## Sources

- Nothing goes in without a source. If something isn't decided, mark it as open instead of filling it in: `OPEN` in SQL, `open` in a contract row. For concepts, open points live in the concept model sheet, and the YAML leaves the field empty.
- A taxonomy names its publisher and version in their own fields, never in its description. A list we made ourselves has OEF as its publisher.

## Names and ids

| What | Convention | Example |
|---|---|---|
| Ids | lowercase, hyphens, singular | `inventory-line`, `fuel-type` |
| Names | singular, capital first letter only | Inventory line |
| SQL tables and columns | the same words in snake_case, singular | `inventory_line`, `carbon_type` |
| Terms | Use the common taxonomy's term where there is one | CRVA "sectors" are called receptor |

Ids are stable. Once something has an id, it keeps it: an id is never renumbered when rows move, and never reused when a row is removed.

- Where something already has a lasting name, such as a concept or a taxonomy value, the id is built from it.
- Where it has none, such as a rule or a contract row, the id is a number, given once when the row is added: the next free number. The source's own id, such as a Report question id, goes in its own column instead, because it can change.

## Concepts

- A concept is a thing the domain records, an attribute is one value that describes it, and a derived attribute is worked out each time and not stored. `concepts/template.yaml` has the test for telling them apart.
- Every file follows its folder's template. `concepts/template.yaml` has the sentence pattern for each description and example, and the allowed values.
- A description says what something is, never what was decided or what is still open. Open points stay in the concept model sheet, and decisions where they were made.
- A link to another concept is a relationship: part of, subtype of, references or calculation input. The template gives the technical term for each.
- The concept model sheets are the review copy for C40. The YAML is the working copy. A change in a sheet is brought across by hand, never overwritten.

## Taxonomies

- One CSV per taxonomy in `taxonomies/`, with the columns `id`, `value` and `meaning`. Each one is listed in `taxonomies/dimensions.csv`.
- Each taxonomy has a version. A published list takes its publisher's version, such as v1.1 for the GPC. A list we made starts at 1 and goes up by one whenever a value is added or a meaning changes. Value ids never change between versions, so older data still matches.
- Anything that describes an activity, such as fuel type or building type, is a taxonomy value, never free text or JSON.

## Values and units

- A unit is its own column, never part of a column name.
- Amounts are in tonnes, and emissions in t CO2e.
- Fossil and biogenic carbon are kept apart, in `carbon_type`.
- A provided value is never overwritten. A city's own value is added alongside it, and is the one used.

## Expectations and tables

- An expectation is something that must hold for a domain: a calculation, what the data allows, a data flow between apps, or what the app does. One per row, with its type, in `expectations/`.
- What the model's structure already says, such as a cardinality, is not repeated as an expectation.
- What two apps agree in full is a contract, in `contracts/`. A data flow expectation moves there once the contract is written.
- A list the app picks from is a taxonomy, and so is a mapping between two lists. Methods, the GPC to CRF mapping and expected fuels go in `taxonomies/`.
- Expectations stay out of concept descriptions. The concept file points to them from the attribute or relationship they are about.

## Schema

- Every table and column has a comment naming its concept.
- A table for something that only exists as part of another thing takes its owner's name first: `location_boundary`, `location_identifier`. A table for something that stands on its own keeps its own name: `indicator_value`. Concepts keep their plain names, such as Boundary; the prefix is only for tables.
- A column named after a taxonomy holds a value id from `reference.dimension_value`.
- An id that points to another app (city record, location, user account) has no foreign key, because each app owns its own data.
- A period is a start date and an end date on the record that needs it, not its own table.
- Each table says its behaviour in its comment: sourced (every release kept side by side, insert only, each row has a `release_id`), versioned (one current value, a new version for every change, older versions kept) or frozen (written once, never changed).
- Audit columns follow the blueprint in `schema/audit.sql`: one template per behaviour (sourced, versioned, frozen). Each app has its own versions table and change log, in that shape. The blueprint is not a database and stays off the schema diagram.

## Contracts

- **One way.** Report copies the values when the inventory is Ready to Report, and submitting freezes them. Nothing flows back. A correction starts a new draft in GHGI. Each value keeps its origin, review state and source version (agreed 19 Nov).
- **Sums.** A sum covers every activity and fuel on the line, in t CO2e, using the inventory's GWP set.
- **Gases.** CO2 is fossil CO2 only. Biogenic CO2 is reported on its own, outside the scopes and totals. CH4 and N2O add all carbon types (working assumption).
- **Notation keys.** A line with a notation key (NO, IE, NE, C) has no value, and the key is shown as the reason.
- **Network levels are not in the contract.** Which network asks for a data point, and at which level, is kept apart. A value is the same whoever asks for it.
