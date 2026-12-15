-- Reference data, logical model, draft (15 Dec 2026). Written as PostgreSQL. See README.md.
-- The places, and the facts about them, that every app describes its data against. Built from the Reference Data and Audit concept model sheets (14 Dec)
-- and the decisions of 15 Dec. Comments name the concept each table comes from. OPEN marks what is not decided.
--
-- Each table follows one of the audit types in audit-versioning.sql, sourced or versioned, or is a list we keep
-- ourselves, with only created_at and updated_at.

CREATE SCHEMA IF NOT EXISTS reference;

-- ── Places ───────────────────────────────────────────────

CREATE TABLE reference.location (
  id uuid PRIMARY KEY,
  name text NOT NULL,
  spatial_granularity text NOT NULL,
  parent_location_id uuid REFERENCES reference.location (id),
  coordinate point,
  geonames_id text UNIQUE,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE reference.location IS 'Concept: Location. A list we keep ourselves: the DS''s own list of places, one id per place, at a level such as a city, a country or a grid cell (decision, 15 Dec). Its shape is in location_boundary, what each source calls it in location_identifier, and the networks a city belongs to in location_membership. A new source adds identifiers, not locations. A city is a location with spatial granularity city: there is no separate city table.';
COMMENT ON COLUMN reference.location.spatial_granularity IS 'Taxonomy: Spatial granularity. Values: City, Subnational, Country, World region, Global, Custom boundary, Point, Grid cell.';
COMMENT ON COLUMN reference.location.parent_location_id IS 'The location at the next administrative level up.';
COMMENT ON COLUMN reference.location.coordinate IS 'Latitude and longitude, for a point or a grid cell.';
COMMENT ON COLUMN reference.location.geonames_id IS 'The location''s GeoNames id: how the DS knows which place it is. It links the official city record and its copies (SYS-R01, SYS-R02). Empty for a place GeoNames does not have, such as a grid cell.';

CREATE TABLE reference.location_identifier (
  id uuid PRIMARY KEY,
  location_id uuid NOT NULL REFERENCES reference.location (id),
  code text NOT NULL,
  name text,
  release_id uuid NOT NULL REFERENCES reference.dataset_release (id),
  loaded_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (location_id, release_id)
);

COMMENT ON TABLE reference.location_identifier IS 'Concept: Location identifier. Sourced: what one source calls a location, from one release, such as its CDP or CRM id, a national boundary agency''s code, or the name a historical CDP record uses (decision, 15 Dec). The release''s dataset says whose identifier it is. At most one per location per release. The GeoNames id is on the location, and a network''s id for a city is on its membership.';
COMMENT ON COLUMN reference.location_identifier.code IS 'The identifier as the source writes it.';
COMMENT ON COLUMN reference.location_identifier.name IS 'The name the source gives the place, when it gives one.';

CREATE TABLE reference.location_membership (
  id uuid PRIMARY KEY,
  location_id uuid NOT NULL REFERENCES reference.location (id),
  network text NOT NULL,
  network_city_id text,
  joined_on date,
  left_on date,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE reference.location_membership IS 'Concept: Network membership. That a city belongs to a network, such as C40 or GCoM, from when to when, with the network''s own id for it. A city can join or leave a network, so membership is more than an id (decision, 15 Dec). OPEN: whether it is loaded from each network''s register or entered by an Organisation Administrator (SYS-R07), and whether it lives here or in core-identity.';
COMMENT ON COLUMN reference.location_membership.network IS 'Taxonomy: Network, such as C40 or GCoM. Values: C40, GCoM.';
COMMENT ON COLUMN reference.location_membership.network_city_id IS 'The network''s own id for the city, such as its GCoM id. GCoM issues GCoM ids in its own system; the DS reads them (SYS-R07).';
COMMENT ON COLUMN reference.location_membership.joined_on IS 'When the city joined the network.';
COMMENT ON COLUMN reference.location_membership.left_on IS 'When the city left the network. Empty while it is a member.';

CREATE TABLE reference.location_boundary (
  id uuid PRIMARY KEY,
  location_id uuid NOT NULL REFERENCES reference.location (id),
  geometry text NOT NULL,
  land_area numeric NOT NULL,
  land_area_unit text NOT NULL,
  release_id uuid NOT NULL REFERENCES reference.dataset_release (id),
  loaded_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE reference.location_boundary IS 'Concept: Boundary. Sourced: the outline of a location from one release, kept beside outlines from other releases. Land area is kept here, not as an indicator, as it changes with the outline. The outline a city uses is chosen in city_boundary.';
COMMENT ON COLUMN reference.location_boundary.geometry IS 'The outline as map geometry. Stored as PostGIS geometry; text here so the diagram tool can read it.';
COMMENT ON COLUMN reference.location_boundary.land_area_unit IS 'Unit of land_area, such as km2.';

CREATE TABLE reference.city_boundary (
  id uuid PRIMARY KEY,
  city_record_id uuid NOT NULL,
  location_boundary_id uuid REFERENCES reference.location_boundary (id),
  geometry text,
  land_area numeric,
  land_area_unit text,
  version_number integer NOT NULL,
  version_reason text NOT NULL,
  made_at timestamptz NOT NULL,
  made_by uuid,
  origin text NOT NULL,
  release_id uuid REFERENCES reference.dataset_release (id),
  review_state text NOT NULL,
  UNIQUE (city_record_id, version_number),
  CHECK ((location_boundary_id IS NULL) <> (geometry IS NULL))
);

COMMENT ON TABLE reference.city_boundary IS 'Versioned. Concept: City boundary. The outline a city uses, shared by every app. Each row is one version: a change adds a row, and the highest version number is current. A row either points to a sourced outline or holds the one the city gave. One value per version, so the row is the version, with no separate version table (decision, 15 Dec). Apps pin to a row id, so a later version does not change what an inventory used. Never deleted.';
COMMENT ON COLUMN reference.city_boundary.city_record_id IS 'Concept: City record (System). No foreign key: owned by core-identity.';
COMMENT ON COLUMN reference.city_boundary.version_reason IS 'Taxonomy: Version reason, such as Load or City data. Values: City data, Import, Load, Recalculation, Handover.';
COMMENT ON COLUMN reference.city_boundary.made_by IS 'The user account that made the version, when a person did. No foreign key: owned by core-identity.';
COMMENT ON COLUMN reference.city_boundary.location_boundary_id IS 'The sourced outline chosen, when the city uses one.';
COMMENT ON COLUMN reference.city_boundary.geometry IS 'The outline the city gave, when it gives its own. Stored as PostGIS geometry; text here so the diagram tool can read it.';
COMMENT ON COLUMN reference.city_boundary.land_area IS 'The land area of the city''s own outline. Empty when the row points to a sourced outline, which has its own.';
COMMENT ON COLUMN reference.city_boundary.origin IS 'Taxonomy: Origin. Loaded when the row points to a sourced outline, Entered when the city gave its own. Values: Loaded, Entered.';
COMMENT ON COLUMN reference.city_boundary.release_id IS 'The release the sourced outline came from. Empty for the city''s own outline.';
COMMENT ON COLUMN reference.city_boundary.review_state IS 'Taxonomy: Review state. Suggested until the city accepts a loaded outline; Accepted for one it gave. Values: Suggested, Accepted.';

-- ── Indicators, such as population ───────────────────────

CREATE TABLE reference.indicator (
  id text PRIMARY KEY,
  name text NOT NULL,
  meaning text NOT NULL,
  unit text,
  measured_as text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE reference.indicator IS 'Taxonomy: Reference indicators. The indicators about a place that more than one app uses, such as population (decision, 15 Dec). A list we keep ourselves, with its own table because each indicator carries properties the values need. Its values, and the apps that use each one, are in taxonomies/reference-indicator.csv. An indicator only one app uses stays in that app.';
COMMENT ON COLUMN reference.indicator.id IS 'The indicator in lowercase, words joined by hyphens, such as population.';
COMMENT ON COLUMN reference.indicator.unit IS 'The unit its values are in, such as people. OPEN: the currency for GDP.';
COMMENT ON COLUMN reference.indicator.measured_as IS 'How to read the period on its values: at a point in time, such as population, or over a period, such as GDP. Values: At a point in time, Over a period.';

CREATE TABLE reference.indicator_value (
  id uuid PRIMARY KEY,
  indicator text NOT NULL REFERENCES reference.indicator (id),
  location_id uuid NOT NULL REFERENCES reference.location (id),
  period_start date,
  period_end date,
  value numeric NOT NULL,
  unit text NOT NULL,
  release_id uuid NOT NULL REFERENCES reference.dataset_release (id),
  loaded_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (indicator, location_id, period_start, period_end, release_id)
);

COMMENT ON TABLE reference.indicator_value IS 'Concept: Indicator value. Sourced: one value of one indicator, for one location and period, from one release. A new release adds rows and never replaces them, so a value an app has used stays available.';
COMMENT ON COLUMN reference.indicator_value.indicator IS 'The indicator the value is for. Land area is on location_boundary instead.';
COMMENT ON COLUMN reference.indicator_value.period_start IS 'The span the value is about. Empty for a value that does not depend on time. A period is start and end dates on the record, not its own table.';
COMMENT ON COLUMN reference.indicator_value.unit IS 'Such as people. OPEN: the currency for GDP.';

CREATE TABLE reference.city_indicator (
  id uuid PRIMARY KEY,
  city_record_id uuid NOT NULL,
  indicator text NOT NULL REFERENCES reference.indicator (id),
  period_start date,
  period_end date,
  indicator_value_id uuid REFERENCES reference.indicator_value (id),
  value numeric,
  unit text,
  version_number integer NOT NULL,
  version_reason text NOT NULL,
  made_at timestamptz NOT NULL,
  made_by uuid,
  origin text NOT NULL,
  release_id uuid REFERENCES reference.dataset_release (id),
  review_state text NOT NULL,
  UNIQUE (city_record_id, indicator, period_start, period_end, version_number),
  CHECK ((indicator_value_id IS NULL) <> (value IS NULL))
);

COMMENT ON TABLE reference.city_indicator IS 'Versioned. Concept: City indicator. The value a city uses for one indicator and period, such as its 2024 population, shared by every app. Each row is one version: a change adds a row, and the highest version number is current. A row either points to a sourced value or holds the city''s own figure. One value per version, so the row is the version, with no separate version table (decision, 15 Dec). Apps pin to a row id, so a later version does not change what an inventory used (Stefania''s rule, 8 Dec). Never deleted. OPEN: the name (city indicator or selected indicator).';
COMMENT ON COLUMN reference.city_indicator.city_record_id IS 'Concept: City record (System). No foreign key: owned by core-identity.';
COMMENT ON COLUMN reference.city_indicator.indicator IS 'The indicator the value is for.';
COMMENT ON COLUMN reference.city_indicator.version_reason IS 'Taxonomy: Version reason, such as Load or City data. Values: City data, Import, Load, Recalculation, Handover.';
COMMENT ON COLUMN reference.city_indicator.made_by IS 'The user account that made the version, when a person did. No foreign key: owned by core-identity.';
COMMENT ON COLUMN reference.city_indicator.indicator_value_id IS 'The sourced value chosen, when the city uses one.';
COMMENT ON COLUMN reference.city_indicator.value IS 'The city''s own figure, when it gives one. OPEN: whether a city figure also records its publisher and dataset, as the Audit sheet asks.';
COMMENT ON COLUMN reference.city_indicator.origin IS 'Taxonomy: Origin. Loaded when the row points to a sourced value, Entered when the city gave its own. Values: Loaded, Entered.';
COMMENT ON COLUMN reference.city_indicator.release_id IS 'The release the sourced value came from. Empty for the city''s own figure.';
COMMENT ON COLUMN reference.city_indicator.review_state IS 'Taxonomy: Review state. Suggested until the city accepts a loaded value; Accepted for one it gave. Values: Suggested, Accepted.';

COMMENT ON COLUMN reference.location_identifier.loaded_at IS 'When the row was loaded.';
COMMENT ON COLUMN reference.location_boundary.loaded_at IS 'When the row was loaded.';
COMMENT ON COLUMN reference.indicator_value.loaded_at IS 'When the row was loaded.';
