-- Audit: sourcing, logical model, draft (15 Dec 2026). Written as PostgreSQL. See README.md.
-- Where a sourced value comes from: publisher, dataset and dataset release. Written once here and drawn
-- on both schema diagrams. Built from the Audit concept model sheet (14 Dec) and the global API's
-- dataset_release. OPEN marks what is not decided.

CREATE SCHEMA IF NOT EXISTS reference;

CREATE TABLE reference.publisher (
  id uuid PRIMARY KEY,
  name text NOT NULL
);

COMMENT ON TABLE reference.publisher IS 'Concept: Publisher (Audit). The organisation that issues a dataset, such as Climate TRACE or a national statistics office. OEF is the publisher of what it builds from other releases.';

CREATE TABLE reference.dataset (
  id uuid PRIMARY KEY,
  publisher_id uuid NOT NULL REFERENCES reference.publisher (id),
  name text NOT NULL
);

COMMENT ON TABLE reference.dataset IS 'Concept: Dataset (Audit). One series of data from one publisher, such as Climate TRACE on-road transport emissions. Holds only what never changes: what can change between releases is on the release (decision, 15 Dec).';

CREATE TABLE reference.dataset_release (
  id uuid PRIMARY KEY,
  dataset_id uuid NOT NULL REFERENCES reference.dataset (id),
  version_label text,
  source_url text,
  data_classification text NOT NULL,
  released_at date,
  retrieved_at timestamptz,
  release_notes_url text,
  source_type text,
  spatial_granularity text,
  licence text,
  methodology_url text,
  UNIQUE (dataset_id, version_label)
);

COMMENT ON TABLE reference.dataset_release IS 'Concept: Dataset release (Audit). One edition of a dataset, whoever provides it: a release OEF curates in the global API, or a source a city names for its own values, such as its energy balance. Every value points to a release the same way, by release_id. For a city''s source only the dataset (with its publisher), the data classification and what the city knows are filled; the curation columns, from retrieved_at on, are filled for releases OEF curates (decision, 16 Dec). Never changed once added: new or corrected data arrives as a new release, with new rows.';
COMMENT ON COLUMN reference.dataset_release.version_label IS 'The release as the publisher names it, such as 2024 or v2. Required for a release OEF curates, optional for a city''s source.';
COMMENT ON COLUMN reference.dataset_release.source_url IS 'Where the release can be found, such as its download page.';
COMMENT ON COLUMN reference.dataset_release.data_classification IS 'Taxonomy: Data classification. Who may see the release''s values and how far they may be shared, which decides how the apps show, export and report them. Set by the publisher; a city sets it for a source of its own. One classification only: where a country''s rules say the data must be stored is for the global API (decision, 15 Dec). Meanings in taxonomies/shared/data-classification.csv. Values: Public, Restricted, Private, Confidential.';
COMMENT ON COLUMN reference.dataset_release.released_at IS 'When the publisher released it.';
COMMENT ON COLUMN reference.dataset_release.retrieved_at IS 'When the DS retrieved the release (the Audit sheet''s Access date). Tells a city how current a value is. Required for a release OEF curates.';
COMMENT ON COLUMN reference.dataset_release.release_notes_url IS 'What changed since the last release of the same dataset.';
COMMENT ON COLUMN reference.dataset_release.source_type IS 'Taxonomy: Source type. What kind of data the release holds. Required for a release OEF curates. The Audit sheet has it on the dataset; it is on the release because it can change between releases. Values: Official statistics, Modelled estimate, City-reported, Standard.';
COMMENT ON COLUMN reference.dataset_release.spatial_granularity IS 'Taxonomy: Spatial granularity. The level the release publishes at. Required for a release OEF curates. The Audit sheet has it on the dataset. Values: City, Subnational, Country, World region, Global, Custom boundary, Point, Grid cell.';
COMMENT ON COLUMN reference.dataset_release.licence IS 'Concept: Licence. Its SPDX identifier where one exists, such as CC-BY-4.0. A value is used and shown only as its release''s licence allows (Audit sheet, Licences). OPEN: a column or its own table (open-9).';
COMMENT ON COLUMN reference.dataset_release.methodology_url IS 'For a release OEF builds: a link to the documentation of the methodology that built it, at the exact version used. The documentation is linked, not stored. A new methodology version makes a new release.';
