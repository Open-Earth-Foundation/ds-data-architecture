# Site

> The files that draw the map of the DS and the schema diagram, and the setup that builds them.

## Files

| File | What it holds |
|---|---|
| `system.c4` | The system map. Every component is named once, with how they connect and the views that show them |
| `concepts.c4` | The data concept views, drawn from the concept files in `concepts/`. Reference data first |
| `package.json`, `package-lock.json` | The build: the pinned versions of LikeC4 (the map) and Liam ERD (the schema diagram), and the Node.js version it needs (24) |

Each domain's concept view is added as it is reviewed, drawn from `concepts/<domain>.yaml`.

## Legend

Every view has its own legend: the button at the bottom right opens it, with what each box colour and line means in that view.

| On the map | Means |
| :-- | :-- |
| Grey box | A source of data outside the DS |
| Blue box | An app or a system |
| Purple box | A pipeline or an API |
| Orange cylinder | A database |
| Green bucket | File storage (S3) |
| Solid arrow | A known flow, pointing the way data moves |
| Dashed arrow or border | A proposal, or a flow still to confirm |

The following symbols are reserved for future concept views; they are not in the first release.

| On the map | Means |
| :-- | :-- |
| Concept box | A concept from the concept model. On the Concept overview, each domain has its own colour: reference data grey, GHGI blue, Audit dark teal, CRVA orange, Actions green, Report purple, Monitor light blue, Implement dark grey |
| Line with a diamond at one end | Part of: the box at the diamond is the whole, the box at the other end is a part of it. Drawn from the whole, with no arrowhead |
| Line ending in a hollow triangle | Subtype of: the box at the triangle is the more general concept |
| Line ending in an open arrow | References: points to a concept that exists on its own |
| Dotted line | Picks from a taxonomy |
| Dashed line | Calculation input: what the concept is worked out from |
| "2 calculation · 3 data" under a concept's name | How many expectations in `expectations/` apply to it, by type. Open the box to read them |
| /Name on a box | A derived attribute: worked out each time, not stored. Open the box to see the rule that works it out |
| Dashed frame on a domain's view | A group: concepts that play the same part in the domain |
| Box colour on the GHGI view | Its group: Standards light blue, activity data green, emissions blue |
| Grey block outside a domain's frame | Another domain the concepts take from, such as Reference data, holding just the concepts used. The boxes that use one also name it under their title |
| Grey page with a wavy bottom | A taxonomy: a list that values are picked from, kept as a file in `taxonomies/`. Click it to open the file. Dotted lines show what picks from it |

Click a box to see what is inside it. Each box has a one-line description.

## Views

Every view is a filter on the same model: no view holds anything the others don't.

A domain's view shows its own concepts and the concepts it takes from other domains, never the domains that use it. Reference data and Audit don't show GHGI: which apps use what is on the system map.

Views are grouped into folders. Open them from the menu at the top left of the map. The menu lists views in the order of their files, so a new view goes in the file that puts it in its numbered place.

| Folder | View | Shows |
| :-- | :-- | :-- |
| 1. System | 1. Overview | The three sources of data and the DS, one box each |
| 1. System | 2. End to end | The whole journey, left to right: data sources; historical extracts and city uploads landing in S3, processed, and loaded through each Plan app's API; Shared services (Reference data and core-identity), which every app uses; each Plan app with its own database and API, Report with its Records API and reporting database, then Monitor with its own database and API |
| 1. System | 3. Third-party data | How global and country datasets are landed, modelled and served, including restricted and confidential data |
| 2. Data concepts | 1. Reference data | The Reference data concepts and how they relate. Colour shows the audit type: blue for current state, green for sourced, amber for versioned. Dataset release, from Audit, shows where sourced values come from |
| 2. Data concepts | 2. Audit | How every value is stamped: how a city's work changed (record, version, change log) and where a value came from (publisher, dataset, release), with the taxonomies each picks from. The inputs a value comes by are on the system map, not here |
| 2. Data concepts | 3. GHGI | The inventory, from lines to activities to notation keys and emissions, with the parameters it uses, and the standards of published parameters and global warming potentials. Colour shows the audit type, as on every concept view. Concepts from Reference data and Audit sit in their own domain's frame. A dashed line is a calculation input |
| 2. Data concepts | 6. CRVA (draft) | The ideas in a climate risk assessment and how they are built, not the tables. A risk pathway (what) and a scenario (when) make the risk to assess. A city assesses it by an impact estimate, a comparative index or a judged rating, or more than one. The first two start from the same risk indicators. Blue arrows are steps that use a method. Colour shows the idea here, not the audit type. Each box has an example from `concepts/crva-example.yaml` |

Start with System 1 and 2. Click a box to open its detail view.

To keep End to end readable, historical data and third-party data each send one arrow into Plan, labelled with what they carry. The split for third-party data is in System view 3.

## Data flows

- **City uploads** land in S3 and go through core-ingest: one pipeline for every file, structured or PDF. Each Plan app has its own adapter, which writes through the app's API. Only the GHGI adapter works today: CRVA's stops at a review draft, and Actions has none yet. PDF extraction happens inside the adapters.
- **Third-party data** is provided by Data Products, OEF's own platform: S3 landing, a pipeline that models the releases into its own database, and the Data Products API. The Plan apps read the API directly, under a contract kept in data-products. It does not go through core-ingest.
  - Country datasets are classed public, restricted or confidential. Public and restricted land in the same S3, with the tag following the dataset; restricted data is served only to DS apps.
  - Confidential data would land and be processed in the host country, with only aggregates flowing on. We would rather avoid this case by asking for data at a coarser resolution.
- **Each Plan app** (GHGI, CRVA, Actions) has its own API and database. A city's working data stays there. The API serves two things: working data, drafts included, to other Plan apps (Actions plans against GHGI and CRVA drafts), and only the frozen Ready to Report version to Report.
- **Reporting:** at submission, Report pulls a snapshot of the Ready to Report version from each Plan app's API, adds what Plan doesn't collect, and saves the submission through the Records API. The reporting database (what C40 calls the warehouse) keeps each submission frozen as it was sent, with its history and status. Monitor reads reported records through the Records API and keeps its own database of progress and KPIs, served by its own API (proposal).
  - Why a separate store and not live APIs: a submitted report must not change when the city edits its inventory later, it holds more than one app's data, and Monitor needs history across years.
- **Historical data** is extracted in bulk from CDP and C40 into an S3 landing inside the DS, processed and remapped, and loaded through each Plan app's API and Report's Records API. Each value keeps the extract version and source row, so a rerun replaces like for like. How historical data comes in is still open, so this is drawn as a proposal. CDP inventory files are also being tested through core-ingest.
- **Reference data** (proposal) is its own database and API, owned by the platform. It holds every taxonomy and its values in one store, each marked with the domain it belongs to, plus population and other indicators, boundaries and periods. Every app reads it, and each app keeps its own links to the values, such as GHGI's activity dimensions.
- **core-identity** holds users, organisations, roles and draft shares, and answers through its API who a user is and what they can do on a product. Every app asks it before showing or changing data. Names and emails stay there and never reach the reporting database. It sits with Reference data under Shared services.
- **Writes go through APIs.** Each app owns its database. Anything else that writes to it goes through that app's API, so the app's rules and validation always apply.

## Paths

| Path | Domains | Status |
| :-- | :-- | :-- |
| City uploads (core-ingest) | GHGI, CRVA, Actions (MVP) | GHGI works. CRVA stops at review. No Actions adapter yet |
| Third-party data (Data Products API) | GHGI, Actions. CRVA to confirm | GHGI and Actions known |
| Historical: inventory files (core-ingest bulk) | GHGI | Being tested with CDP-ICLEI files |
| Historical: questionnaire answers (extract and remap) | GHGI, CRVA, Actions, Report responses, maybe Monitor | Proposal. One extract and one remap, each value routed to its domain |

## Previewing

From this folder, use Node.js 24, run `npm ci`, then `npm run dev`.
The map updates as you save. `npm run validate` checks the model for mistakes.
The builder version and its dependencies are pinned in `package.json` and `package-lock.json`.

To learn the format, see [likec4.dev](https://likec4.dev/).

## Building

Run `npm run build` from this folder. This validates the model, writes the map to
`dist/index.html` as a self-contained page, and writes the schema diagrams: the schema,
from `../schema/audit-sourcing.sql` and `reference.sql`, to `dist/erd/`, and the audit blueprint,
from `audit-sourcing.sql` and `audit-versioning.sql`, to `dist/erd/audit/`, GHGI, from `audit-sourcing.sql` and `ghgi.sql`, to `dist/erd/ghgi/`, System and identity, from `system.sql`, to `dist/erd/system/`, and CRVA (draft), from `audit-sourcing.sql` and `crva.sql`, to `dist/erd/crva/`. Before that, `erd-names.mjs` copies the schema files into `dist/sql`, writing each table as `"schema.table"`, such as `"ghgi.emission"`, so the diagrams show which schema a table belongs to: Liam drops schema names otherwise. The SQL files in `schema/` stay as they are. Relative asset paths and hash navigation
let the map work under the repository's GitHub Pages path and keep view links usable
on refresh. Generated output is ignored by git.

## Publishing

One-time repository setup: open **Settings → Pages → Build and deployment** and
select **GitHub Actions** as the source. GitHub Actions must be enabled for the
repository. Any protection rules on the `github-pages` environment must allow `main`.

`.github/workflows/site.yml` validates and builds every pull request and every push
to `main`. Only `main` can deploy to GitHub Pages. PR builds have read-only permissions
and do not interrupt deployments. The deployment job alone receives Pages write permissions.

After merging, check **Actions → Site** for a successful deployment, then open
[the published map](https://open-earth-foundation.github.io/ds-data-architecture/).
To rerun it by hand, open **Actions → Site → Run workflow** and select `main`.
A successful local build does not confirm that Pages has been enabled or deployed.

The site publishes the system map at `/`, the draft schema diagram at `/erd/` and the audit blueprint at `/erd/audit/`.
Concept views are future work.

## Viewing locally

Run `npm run preview` from this folder. It builds the site and serves `dist/` at
http://localhost:8000, with the schema diagram at http://localhost:8000/erd/ and the audit
blueprint at http://localhost:8000/erd/audit/. Add `?showMode=ALL_FIELDS` to see every column. The schema
diagram needs the server: it won't open as a file. Stop it with Ctrl+C.

## Dependency security overrides

`package.json` temporarily overrides Liam CLI 0.7.24's `glob` and `valibot`
dependencies to 14.0.6 and 1.4.2. The lockfile also resolves `minimatch` to
11.0.13 through glob. These address the dependency alerts without downgrading Liam.

Glob changes major version, so after changing these overrides run `npm ci`,
`npm audit`, and `npm run build`, and check that all three schema diagrams contain
their expected tables. Remove the overrides when a Liam release includes patched
dependencies and passes the same checks.
