# Schema

> The logical model: what the DS stores and how the pieces link.

## Logical, not physical

This folder describes the data as one picture, across all the systems that hold it: tables, their key columns and the links between them. It is what the systems are built from, and what reviewers look at.

It is not the physical model. The physical model is the actual tables in each system, with indexes, constraints and migrations, and it lives with that system's code: Data Products' in data-products, each app's in its own repository. It can split, merge or rename what is here, as long as it keeps the same meaning. Which system holds each table, such as Data Products, Reference data or an app, is decided with the physical design.

The files are written as PostgreSQL, because it is precise and the schema diagrams can read it. They are not meant to be run as they are.

## Files

| File | What it holds |
|---|---|
| `audit-sourcing.sql` | Where a sourced value came from: publisher, dataset and dataset release |
| `reference.sql` | Reference data: locations, their identifiers and boundaries, indicator values, and the values a city uses |
| `audit-versioning.sql` | How a city's work changed: the version table every app copies for what it versions, and the change log, which is a view |
| `ghgi.sql` | GHGI: the inventory, its lines, activity data and dimensions, notation keys and emissions, and the standards: published parameters and global warming potentials |
| `system.sql` | System and identity: organisations, city records, network memberships, user accounts, roles and who can see and change a city's work |

Each domain adds its own file as it is reviewed, such as `ghgi.sql`.

## Reading a table

- The comment names the concept the table comes from, in `concepts/`, and its audit type, sourced or versioned, from the two audit files.
- A name starting `view_` is a view: worked out from other tables, not stored.
- OPEN marks what is not decided yet.

## Viewing

The schema diagrams are built with the site: `/erd/` for the schema, `/erd/audit/` for the audit blueprint `/erd/ghgi/` for GHGI and `/erd/system/` for System and identity. See `site/README.md`.
