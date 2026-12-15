-- Audit: sourcing, logical model, draft (15 Dec 2026). Written as PostgreSQL. See README.md.
-- Where a sourced value comes from: publisher, dataset and dataset release. Written once here and drawn
-- on both schema diagrams. Built from the Audit concept model sheet (14 Dec) and the global API's
-- dataset_release. OPEN marks what is not decided.

CREATE SCHEMA IF NOT EXISTS reference;

CREATE TABLE reference.publisher (
  id uuid PRIMARY KEY,
  name text NOT NULL,
  url text
);

COMMENT ON TABLE reference.publisher IS 'Concept: Publisher (Audit). The organisation that issues a dataset, such as Climate TRACE or a national statistics office. OEF is the publisher of what it builds from other releases.';

CREATE TABLE reference.dataset (
  id uuid PRIMARY KEY,
  publisher_id uuid NOT NULL REFERENCES reference.publisher (id),
  name text NOT NULL,
  url text
);

COMMENT ON TABLE reference.dataset IS 'Concept: Dataset (Audit). One series of data from one publisher, such as Climate TRACE on-road transport emissions. Holds only what never changes: what can change between releases is on the release (decision, 15 Dec).';
COMMENT ON COLUMN reference.dataset.url IS 'The dataset''s home page at the publisher.';

CREATE TABLE reference.dataset_release (
  id uuid PRIMARY KEY,
  dataset_id uuid NOT NULL REFERENCES reference.dataset (id),
  version_label text NOT NULL,
  released_at date,
  retrieved_at timestamptz NOT NULL,
  source_url text,
  release_notes_url text,
  source_type text NOT NULL,
  spatial_granularity text NOT NULL,
  data_classification text NOT NULL,
  national_classification text,
  licence text,
  upstream_release_id uuid REFERENCES reference.dataset_release (id),
  methodology_url text,
  UNIQUE (dataset_id, version_label)
);

COMMENT ON TABLE reference.dataset_release IS 'Concept: Dataset release (Audit). One release of a dataset, as the DS received it, with what was true of it at that release. Never changed once loaded: new or corrected data arrives as a new release, with new rows. Follows the global API''s dataset_release.';
COMMENT ON COLUMN reference.dataset_release.version_label IS 'The release as the publisher names it, such as 2024 or v2.';
COMMENT ON COLUMN reference.dataset_release.retrieved_at IS 'When the DS retrieved the release.';
COMMENT ON COLUMN reference.dataset_release.source_url IS 'Where this release was downloaded from.';
COMMENT ON COLUMN reference.dataset_release.release_notes_url IS 'What changed since the last release of the same dataset.';
COMMENT ON COLUMN reference.dataset_release.source_type IS 'Taxonomy: Source type. What kind of data the release holds. Values: Official statistics, Modelled estimate, City-reported, Standard.';
COMMENT ON COLUMN reference.dataset_release.spatial_granularity IS 'Taxonomy: Spatial granularity. The level the release publishes at. Values: City, Subnational, Country, World region, Global, Custom boundary, Point, Grid cell.';
COMMENT ON COLUMN reference.dataset_release.data_classification IS 'Taxonomy: Data classification. Who may see the values. Set by the publisher. Values: Public, Restricted, Private, Confidential.';
COMMENT ON COLUMN reference.dataset_release.national_classification IS 'Taxonomy: National classification. Where the publisher''s country rules let the data be kept, such as the Philippines EO 119 tiers. Empty when no such rule applies. Values: Top Secret/Secret, Confidential, Restricted, Open (the Philippines EO 119 tiers).';
COMMENT ON COLUMN reference.dataset_release.licence IS 'Concept: Licence. Its SPDX identifier where one exists, such as CC-BY-4.0. OPEN: a column or its own table.';
COMMENT ON COLUMN reference.dataset_release.upstream_release_id IS 'For a release OEF builds from another publisher''s release: the release it was built from. A new upstream release or a new methodology version each make a new release.';
COMMENT ON COLUMN reference.dataset_release.methodology_url IS 'For a release OEF builds: a link to the documentation of the methodology that built it, at the exact version used, such as a tagged page in a repository. The documentation is linked, not stored.';
