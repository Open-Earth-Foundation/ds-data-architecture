# Conventions

> How things are named and written in this repo, so everyone builds the same way.

These are the habits agreed so far. Each one applies everywhere in the repo unless its section says otherwise. To change one, change it here first.

## Sources

- Nothing goes in without a source. If something isn't decided, mark it as open instead of filling it in: `OPEN` in SQL, `open` in a contract row. For concepts, open points live in the concept model sheet, and the YAML leaves the field empty.
- A taxonomy names its publisher and version in their own fields, never in its description. A list we made ourselves has OEF as its publisher.

## Names and ids

| What | Convention | Example |
|---|---|---|
| Ids | lowercase, hyphens, singular. A taxonomy value with a code the database already uses keeps the code | `inventory-line`, `fuel-type`, `I.1.1` |
| Names | singular, capital first letter only | Inventory line |
| SQL tables and columns | the same words in snake_case, singular | `inventory_line`, `carbon_type` |
| Terms | Use the common taxonomy's term where there is one | CRVA "sectors" are called receptor |

Ids are stable. Once something has an id, it keeps it: an id is never renumbered when rows move, and never reused when a row is removed.

- Where something already has a lasting name, such as a concept or a taxonomy value, the id is built from it.
- Where it has none, such as a rule or a contract row, the id is a number, given once when the row is added: the next free number. The source's own id, such as a Report question id, goes in its own column instead, because it can change.

## Concepts

- A concept is a thing the domain records, an attribute is one value that describes it, and a derived attribute is worked out each time and not stored. `concepts/template.yaml` has the test for telling them apart.
- Every file follows its folder's template. `concepts/template.yaml` has the sentence pattern for each description and example, and the allowed values.
- A description says what something is, never what was decided or what is still open. A purpose says why the DS needs it: what it lets someone do, and who relies on it. Open points stay in the concept model sheet, and decisions where they were made.
- A link to another concept is a relationship: part of, subtype of, references or calculation input. The template gives the technical term for each.
- The concept model sheets are the review copy for C40. The YAML is the working copy. A change in a sheet is brought across by hand, never overwritten.

## Taxonomies

- One CSV per taxonomy in `taxonomies/`, with the columns `id`, `value` and `meaning`. The file is named after the taxonomy's id with underscores for hyphens, such as `fuel_type.csv`, so dbt can load it as a table; ids and values keep their hyphens. Each one is listed in `taxonomies/dimensions.csv`. A list more than one app uses goes in `taxonomies/shared/`; a list one app uses goes in that app's folder, such as `taxonomies/ghgi/`. One level of folders only.
- Each taxonomy has a version. A published list takes its publisher's version, such as v1.1 for the GPC. A list we made starts at 1 and goes up by one whenever a value is added or a meaning changes. Value ids never change between versions, so older data still matches.
- In a list OEF makes, names use "and" in place of `&`, and no other special characters, such as `/` or brackets. A list from another publisher keeps its own wording.
- Anything that describes an activity, such as fuel type or building type, is a taxonomy value, never free text or JSON.

## Values and units

- A unit is its own column, never part of a column name.
- Amounts are in tonnes, and emissions in t CO2e.
- Fossil and biogenic carbon are kept apart, in `carbon_type`.
- A provided value is never overwritten. A city's own value is added alongside it, and is the one used.

## Expectations and tables

- An expectation is something that must hold for a domain, taken from the concept model sheets in their wording. One added in a review, because it has to be built and the sheet doesn't say it yet, has status `new`, names the review decision, and goes to the sheet's owner to add. One per row, in `expectations/`, with its kind (structural, rule or reference value) and where the logical model meets it. One the structure already meets still goes in, so nothing from the sheet is lost.
- What two apps agree in full is a contract, in `contracts/`. A data flow expectation moves there once the contract is written.
- A list the app picks from is a taxonomy, and so is a mapping between two lists. Methods, the GPC to CRF mapping and expected fuels go in `taxonomies/`.
- Expectations stay out of concept descriptions. The concept file points to them from the attribute or relationship they are about.

## Schema

- The schema is the logical model (see `schema/README.md`). Every table's comment names its concept and its behaviour. Every column's comment names what it holds.
- A table for something that only exists as part of another thing takes its owner's name first: `location_boundary`, `location_identifier`. A table for something that stands on its own keeps its own name: `indicator_value`. Concepts keep their plain names, such as Boundary; the prefix is only for tables.
- Every activity dimension list has an Other value. An activity that picks it keeps what the city typed in `activity_data_dimension.specified_text` (decision, 17 Dec).
- A column named after a taxonomy holds a value id from that taxonomy in `taxonomies/`. Its comment lists the allowed values, so they show in the schema diagram. A taxonomy whose values carry properties other tables need, such as an indicator's unit, also gets its own table in the schema; its values stay in `taxonomies/`.
- An id that points to another app (city record, location, user account) has no foreign key, because each app owns its own data.
- A period is a start date and an end date on the record that needs it, not its own table.
- Where a city can choose or override shared data, such as population or its boundary, there are two tables: a sourced one holding every value from every release, and a versioned one per city holding the value it uses. Each version either points to a sourced value or holds the city's own.
- Each table says its audit type in its comment: sourced (where a value came from: every release kept side by side, insert only, each row has a `release_id`) or versioned (how a city's work changed: one current version, a new version for every change, older versions kept, a locked version never changes). Current-state tables, such as locations and the taxonomy tables, are changed in place with no history: they have no audit type and only carry `created_at` and `updated_at`.
- Every sourced row carries `release_id` (the release it came from, part of the row's unique key) and `loaded_at`, as drawn in `audit_template.sourced_row`.

The minimum behind a sourced value:

| Where | Every source | A release OEF curates also has |
|---|---|---|
| The value's row | `release_id`, `loaded_at` | |
| Release | Dataset, data classification | Version label, link, retrieved on, released on, release notes, source type, spatial granularity, licence, methodology |
| Dataset | Publisher, name | |
| Publisher | Name | |

A city's own source fills only the first column, plus a version label or link if it has one.

- Every versioned row carries its link to a version, `origin`, `release_id` (where it came from, a release we curate or a source the city named) and `review_state`, as drawn in `audit_template.versioned_row`. Each app has one version table per thing it versions, in the shape of `schema/audit-versioning.sql`, named after it, such as `inventory_version`. Where each version is a single value, such as a city's population, the row is the version: it carries the version columns itself, with no separate version table. Every edit makes a version; changes are worked out by comparing versions.
- Audit columns come last in every table, after the table's own columns, so they read the same everywhere: the version columns, then `origin`, `release_id`, `review_state`, `loaded_at`, `created_at`, `created_by` and `updated_at`.
- A name starting `view_` is a view: worked out from other tables, not stored. It is written as a table only so the schema diagram can draw it.
- A column that means the same thing in every table has the same name everywhere, so the apps can read it the same way. A table's own id is `id`, and only foreign keys carry a prefix, such as `inventory_id`. When a row was added and who added it are `created_at` and `created_by`, also on versions, where they say when and by whom the version was made: not `made_at`, `sent_by` or `given_by`. When it last changed is `updated_at`. A date that says when something happened in the world, such as `joined_on` or `checked_on`, keeps its own name (Milan, 16 Dec).

## Contracts

- **One way.** Report copies the values when the inventory is Ready to Report, and submitting freezes them. Nothing flows back. A correction starts a new draft in GHGI. Each value keeps its origin, review state and source version (agreed 19 Nov).
- **Sums.** A sum covers every activity and fuel on the line, in t CO2e, using the inventory's GWP set.
- **Gases.** CO2 is fossil CO2 only. Biogenic CO2 is reported on its own, outside the scopes and totals. CH4 and N2O add all carbon types (working assumption).
- **Notation keys.** A line with a notation key (NO, IE, NE, C) has no value, and the key is shown as the reason.
- **Network levels are not in the contract.** Which network asks for a data point, and at which level, is kept apart. A value is the same whoever asks for it.
