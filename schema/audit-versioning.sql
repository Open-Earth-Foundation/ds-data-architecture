-- Audit: versioning, logical model, draft (15 Dec 2026). Written as PostgreSQL. See README.md.
-- Audit is not a database of its own. It has two parts:
--   sourced    where a value came from. Publisher, dataset and dataset release are in audit-sourcing.sql.
--              Every sourced row carries release_id and loaded_at (see conventions.md).
--   versioned  how a city's work changed. The version table below is the shape every app uses for
--              what it versions, named after it, such as inventory_version. Every versioned row
--              carries origin, review_state, release_id when it was loaded, and its link to a version
--              (see conventions.md).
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
  made_at timestamptz NOT NULL DEFAULT now(),
  made_by uuid,
  UNIQUE (record_id, version_number)
);

COMMENT ON TABLE audit_template.version IS 'Versioned. Concept: Version (Audit). A dated version of one record, such as a city''s inventory, CRVA or CAP. Every edit makes a new version; a milestone such as Ready to Report is a version with its own reason, locked. The version belongs to the whole record: its rows in every table belong to one or more of its versions, and any version can be rebuilt exactly (decision, 15 Dec). How rows are tied to versions, by copying or by version ranges, is a physical choice for each app. Never deleted.';
COMMENT ON COLUMN audit_template.version.record_id IS 'The record this is a version of, such as an inventory.';
COMMENT ON COLUMN audit_template.version.version_reason IS 'Taxonomy: Version reason. Values: City data, Import, Load, Recalculation, Handover.';
COMMENT ON COLUMN audit_template.version.is_locked IS 'A locked version never changes, such as one made with the reason Handover, which Report pulls. OPEN: stored, or worked out from the reason.';
COMMENT ON COLUMN audit_template.version.made_by IS 'The user account that made it, when a person did. No foreign key: owned by core-identity.';

CREATE TABLE audit_template.view_change (
  version_id uuid NOT NULL REFERENCES audit_template.version (id),
  previous_version_id uuid REFERENCES audit_template.version (id),
  table_name text NOT NULL,
  row_id uuid NOT NULL,
  column_name text NOT NULL,
  previous_value jsonb,
  new_value jsonb,
  made_at timestamptz NOT NULL,
  made_by uuid
);

COMMENT ON TABLE audit_template.view_change IS 'View, not stored. Concept: Change (Audit). Each value that differs between a version and the one before it, with who made the version and when. Worked out by comparing the two versions (decision, 15 Dec).';
COMMENT ON COLUMN audit_template.view_change.previous_value IS 'What the value was in the version before. Personal fields such as name and email are not shown (Pablo, 11 Dec).';
