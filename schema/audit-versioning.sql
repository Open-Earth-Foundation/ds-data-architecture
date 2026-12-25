-- Audit: versioning, logical model, draft (15 Dec 2026). Written as PostgreSQL. See README.md.
-- Audit is not a database of its own. It has two parts:
--   sourced    where a value came from. Publisher, dataset and dataset release are in audit-sourcing.sql.
--              Every sourced row carries release_id and loaded_at (see conventions.md).
--   versioned  how a city's work changed. The version table below is the shape every app uses for
--              what it versions, named after it, such as inventory_version.
-- The columns every versioned row and every sourced row carry are drawn below as versioned_row and
-- sourced_row. They are not tables: they show the audit columns a domain's own tables end with.
-- A name starting view_ is a view: worked out from other tables, not stored. It is written as a table
-- only so the schema diagram can draw it.
-- Concepts are in concepts/audit.yaml. OPEN marks what is not decided.

CREATE SCHEMA IF NOT EXISTS audit_template;

CREATE TABLE audit_template.version (
  id uuid PRIMARY KEY,
  record_id uuid NOT NULL,
  version_number integer NOT NULL,
  version_reason text NOT NULL,
  is_locked boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid,
  UNIQUE (record_id, version_number)
);

COMMENT ON TABLE audit_template.version IS 'Versioned. Concept: Version (Audit). A dated version of one record, such as a city''s inventory, CRVA or CAP. Every edit makes a new version; a milestone such as Ready to Report is a version with its own reason, locked. The version belongs to the whole record: its rows in every table belong to one or more of its versions, and any version can be rebuilt exactly (decision, 15 Dec). How rows are tied to versions, by copying or by version ranges, is a physical choice for each app. Never deleted.';
COMMENT ON COLUMN audit_template.version.record_id IS 'The record this is a version of, such as an inventory.';
COMMENT ON COLUMN audit_template.version.version_reason IS 'Taxonomy: Version reason. Values: City data, Import, Load, Recalculation, Handover.';
COMMENT ON COLUMN audit_template.version.is_locked IS 'A locked version never changes, such as one made with the reason Handover, which Report pulls. OPEN: stored, or worked out from the reason.';
COMMENT ON COLUMN audit_template.version.created_by IS 'The user account that made it, when a person did. No foreign key: owned by core-identity.';

CREATE TABLE audit_template.versioned_row (
  id uuid PRIMARY KEY,
  version_id uuid NOT NULL REFERENCES audit_template.version (id),
  origin text NOT NULL,
  release_id uuid REFERENCES reference.dataset_release (id),
  review_state text NOT NULL
);

COMMENT ON TABLE audit_template.versioned_row IS 'Not a table of its own: the audit columns every versioned row carries after its own columns, such as ghgi.activity_data or ghgi.emission. Whichever way a value arrives, typed in, uploaded, read from a document by core-ingest or loaded from third-party data, it gets the same four: its version (who, when and why), origin, release and review state (decision, 15 Dec).';
COMMENT ON COLUMN audit_template.versioned_row.version_id IS 'The version the row belongs to, which says who made it, when and why. How rows are tied to versions, by copying or by version ranges, is a physical choice for each app.';
COMMENT ON COLUMN audit_template.versioned_row.origin IS 'Taxonomy: Origin. How the value came in. Entered: typed in or uploaded by the city (an upload is told apart by its version reason, Import). Loaded: from a dataset release in Data Products. Extracted: read from a city''s document by core-ingest. Calculated: worked out from other values. Copied: taken from another record or period. Meanings and tracks in taxonomies/shared/origin.csv. Values: Entered, Loaded, Extracted, Calculated, Copied.';
COMMENT ON COLUMN audit_template.versioned_row.release_id IS 'Where the value came from: a release OEF curates, or a source the city named, such as its energy balance. Empty when the city names none.';
COMMENT ON COLUMN audit_template.versioned_row.review_state IS 'Taxonomy: Review state. Suggested until the city accepts a loaded or extracted value; Accepted for what the city enters. Values: Suggested, Accepted.';

CREATE TABLE audit_template.sourced_row (
  id uuid PRIMARY KEY,
  release_id uuid NOT NULL REFERENCES reference.dataset_release (id),
  loaded_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE audit_template.sourced_row IS 'Not a table of its own: the audit columns every sourced row carries after its own columns, such as reference.indicator_value. Every release is kept side by side, insert only. Origin and review state do not apply: everything here is loaded, and a city accepts a value only once it is used in its own work.';
COMMENT ON COLUMN audit_template.sourced_row.release_id IS 'The release the row came from. Part of the row''s unique key, so a new release adds rows and never overwrites.';
COMMENT ON COLUMN audit_template.sourced_row.loaded_at IS 'When the row was loaded.';

CREATE TABLE audit_template.view_change (
  version_id uuid NOT NULL REFERENCES audit_template.version (id),
  previous_version_id uuid REFERENCES audit_template.version (id),
  table_name text NOT NULL,
  row_id uuid NOT NULL,
  column_name text NOT NULL,
  previous_value jsonb,
  new_value jsonb,
  created_at timestamptz NOT NULL,
  created_by uuid
);

COMMENT ON TABLE audit_template.view_change IS 'View, not stored. Concept: Change (Audit). Each value that differs between a version and the one before it, with who made the version and when. Worked out by comparing the two versions (decision, 15 Dec).';
COMMENT ON COLUMN audit_template.view_change.previous_value IS 'What the value was in the version before. Personal fields such as name and email are not shown (Pablo, 11 Dec).';
