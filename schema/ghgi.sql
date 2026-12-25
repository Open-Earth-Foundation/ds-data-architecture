-- GHGI, logical model, draft (15 Dec 2026). Written as PostgreSQL. See README.md.
-- A city's greenhouse gas inventory, following the GPC. Built from the GHGI concept model sheet (14 Dec)
-- and the decisions of 15 Dec. Comments name the concept each table comes from. OPEN marks what is not decided.
--
-- This file has the standards the calculations use (parameters, emission factors and global warming potentials, sourced
-- from third-party data through Data Products, and the methods), the
-- inventory and what it holds (inventory, the parameters it uses, line, activity data, notation key and emission).
-- Methods are a taxonomy with their own table. Completeness and totals are views at the end.
--
-- An inventory is versioned: inventory_version has the shape of audit-versioning.sql. Every row in this file
-- belongs to one or more of the inventory's versions. How rows are tied to versions is a physical choice.
-- Ids that point to another system (city record, Reference data, user account) have no foreign key. The one
-- exception is release_id, which points to the release tables in audit-sourcing.sql, as in reference.sql, so the
-- GHGI diagram draws publisher, dataset and release with it.

CREATE SCHEMA IF NOT EXISTS ghgi;

-- ── Standards ──────────────────────────────────────────────

CREATE TABLE ghgi.parameter (
  id uuid PRIMARY KEY,
  parameter_type text NOT NULL,
  value numeric NOT NULL,
  unit text NOT NULL,
  gpc_reference_number text,
  location_id uuid NOT NULL,
  period_start date,
  period_end date,
  greenhouse_gas text,
  carbon_type text,
  data_quality text,
  release_id uuid NOT NULL REFERENCES reference.dataset_release (id),
  loaded_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE ghgi.parameter IS 'Sourced. Concept: Parameter. A published value a method uses, such as a net calorific value or an emission factor, for a place and a period, from one release. Held by Data Products: every release is kept side by side and never overwritten, so an inventory that used a value can always find it. An emission factor is a parameter of type Emission factor, with its gas filled. Emission factors share this table rather than a subtype table of their own, as every parameter has the same shape (decision, 16 Dec; the GHGI sheet has Emission factor as a subtype of Parameter).';
COMMENT ON COLUMN ghgi.parameter.parameter_type IS 'Taxonomy: Parameter type, such as Emission factor or Net calorific value. Values: OPEN, from the GHGI sheet''s Parameter type list.';
COMMENT ON COLUMN ghgi.parameter.unit IS 'Taxonomy: Unit, such as kg CO2 per TJ.';
COMMENT ON COLUMN ghgi.parameter.gpc_reference_number IS 'Taxonomy: GPC reference number. The line the value is for, such as II.1.1 for a diesel methane factor in road transport. A value for several lines is one row per line, since each line can have its own value (decision, 16 Dec). Empty when it applies to any line, such as a fuel''s net calorific value.';
COMMENT ON COLUMN ghgi.parameter.location_id IS 'The place the value applies to, from reference.location, such as a country for a national factor. Its spatial granularity is used to pick the most local factor. No foreign key: owned by Reference data.';
COMMENT ON COLUMN ghgi.parameter.period_start IS 'The span the value is valid for. Empty when it does not depend on time.';
COMMENT ON COLUMN ghgi.parameter.greenhouse_gas IS 'Taxonomy: Greenhouse gas. For an emission factor: the gas it gives. Empty for other parameters, and for a factor given only in CO2e. Values: CO2, CH4, N2O, HFCs, PFCs, SF6, NF3.';
COMMENT ON COLUMN ghgi.parameter.carbon_type IS 'Taxonomy: Carbon type. For an emission factor of CO2 or CH4. Values: Fossil, Biogenic.';
COMMENT ON COLUMN ghgi.parameter.data_quality IS 'Taxonomy: Data quality (the GPC''s High, Medium, Low scale), for an emission factor. Values: High, Medium, Low.';

CREATE TABLE ghgi.parameter_dimension (
  parameter_id uuid NOT NULL REFERENCES ghgi.parameter (id),
  dimension text NOT NULL,
  value text NOT NULL,
  PRIMARY KEY (parameter_id, dimension, value)
);

COMMENT ON TABLE ghgi.parameter_dimension IS 'Sourced, with its parameter. Parameter Has Activity dimension: the dimension values the parameter applies to, such as fuel type: natural gas. The same shape as activity_data_dimension, so a factor can be matched to an activity. A dimension with no row means the parameter applies to every value of it.';
COMMENT ON COLUMN ghgi.parameter_dimension.dimension IS 'The dimension, one of the taxonomies in taxonomies/dimensions.csv, such as fuel-type.';
COMMENT ON COLUMN ghgi.parameter_dimension.value IS 'A value id from that dimension''s taxonomy, such as natural-gas.';

CREATE TABLE ghgi.global_warming_potential (
  id uuid PRIMARY KEY,
  gwp_set text NOT NULL,
  greenhouse_gas text NOT NULL,
  carbon_type text,
  time_horizon text NOT NULL,
  value numeric NOT NULL,
  release_id uuid NOT NULL REFERENCES reference.dataset_release (id),
  loaded_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE NULLS NOT DISTINCT (gwp_set, greenhouse_gas, carbon_type, time_horizon, release_id)
);

COMMENT ON TABLE ghgi.global_warming_potential IS 'Sourced. Concept: Global warming potential. How much one tonne of a gas warms the atmosphere compared with one tonne of CO2, as an IPCC assessment report publishes it. Held by Data Products. Its own table, not a parameter: a parameter is matched to activities, while an inventory picks one GWP set and it applies to every emission in it (decision, 16 Dec).';
COMMENT ON COLUMN ghgi.global_warming_potential.gwp_set IS 'Taxonomy: GWP set, the assessment report it comes from. The inventory picks one in inventory.gwp_set. Values: SAR, TAR, AR4, AR5, AR6.';
COMMENT ON COLUMN ghgi.global_warming_potential.greenhouse_gas IS 'Taxonomy: Greenhouse gas. Values: CO2, CH4, N2O, HFCs, PFCs, SF6, NF3.';
COMMENT ON COLUMN ghgi.global_warming_potential.carbon_type IS 'Taxonomy: Carbon type. Only where the report gives fossil and biogenic apart, such as CH4 in AR6. Values: Fossil, Biogenic.';
COMMENT ON COLUMN ghgi.global_warming_potential.time_horizon IS 'Taxonomy: GWP time horizon. Values: 20 years, 100 years.';
COMMENT ON COLUMN ghgi.global_warming_potential.value IS 'Tonnes of CO2e per tonne of the gas.';

CREATE TABLE ghgi.method (
  id text PRIMARY KEY,
  name text NOT NULL,
  meaning text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE ghgi.method IS 'Taxonomy: GHGI method. A way of working out emissions, the calculation approach itself, such as fuel combustion: fuel used times an emission factor. One method serves many lines (method_gpc_reference_number), not one method per sector (decision, 16 Dec). A list we keep ourselves, with its own table because each method carries the parameter types it needs (method_parameter_type). The city picks one for each line and does not change the method itself (decision, 16 Dec; the GHGI sheet has GHGI method as a concept). Its values will be in taxonomies/, reworked from CityCatalyst''s.';
COMMENT ON COLUMN ghgi.method.id IS 'The method in lowercase, words joined by hyphens, such as fuel-combustion.';

CREATE TABLE ghgi.method_gpc_reference_number (
  method text NOT NULL REFERENCES ghgi.method (id),
  gpc_reference_number text NOT NULL,
  PRIMARY KEY (method, gpc_reference_number)
);

COMMENT ON TABLE ghgi.method_gpc_reference_number IS 'GHGI method Used on GPC reference number: the lines a method can be used on, such as fuel combustion on I.1.1, I.2.1 and II.1.1. A line can offer more than one method, and the city picks one.';
COMMENT ON COLUMN ghgi.method_gpc_reference_number.gpc_reference_number IS 'Taxonomy: GPC reference number, such as I.1.1.';

CREATE TABLE ghgi.method_parameter_type (
  method text NOT NULL REFERENCES ghgi.method (id),
  parameter_type text NOT NULL,
  PRIMARY KEY (method, parameter_type)
);

COMMENT ON TABLE ghgi.method_parameter_type IS 'GHGI method Has Parameter type: the kinds of parameter the method needs, such as an emission factor and a net calorific value for fuel combustion. The app uses it to know which parameters to find for a line.';
COMMENT ON COLUMN ghgi.method_parameter_type.parameter_type IS 'Taxonomy: Parameter type, such as Emission factor.';

-- ── Inventory ────────────────────────────────────────────

CREATE TABLE ghgi.inventory (
  id uuid PRIMARY KEY,
  city_record_id uuid NOT NULL,
  period_start date NOT NULL,
  period_end date NOT NULL,
  gwp_set text NOT NULL,
  gpc_reporting_level text,
  crf_reporting_level text,
  city_indicator_id uuid NOT NULL,
  city_boundary_id uuid NOT NULL,
  boundary_against_jurisdiction text NOT NULL,
  protocol text,
  inventory_tool text,
  methodology_change text,
  lifecycle_state text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (city_record_id, period_start, period_end)
);

COMMENT ON TABLE ghgi.inventory IS 'Versioned. Concept: Inventory. A city''s account of the greenhouse gases emitted by activities in or linked to its boundary, for one period, following the GPC. Its versions are in inventory_version. A city has one inventory for each reporting period: its inventories ordered by period are its series, and the previous inventory is the latest earlier one, so it is not stored (decision, 15 Dec).';
COMMENT ON COLUMN ghgi.inventory.city_record_id IS 'Concept: City record (System). No foreign key: owned by core-identity.';
COMMENT ON COLUMN ghgi.inventory.period_start IS 'The span the inventory covers, usually one calendar year. A period is start and end dates on the record, not its own table.';
COMMENT ON COLUMN ghgi.inventory.gwp_set IS 'Taxonomy: GWP set. One set for all the inventory''s emissions, picked when it is made; every emission takes its GWP from it (ghgi.global_warming_potential). Values: SAR, TAR, AR4, AR5, AR6.';
COMMENT ON COLUMN ghgi.inventory.gpc_reporting_level IS 'Taxonomy: GPC reporting level. Empty for a city reporting only to GCoM. Values: BASIC, BASIC+.';
COMMENT ON COLUMN ghgi.inventory.crf_reporting_level IS 'Taxonomy: CRF reporting level. Optional, and stays on the inventory for now. OPEN: C40 and GCoM have not decided that a city picks a CRF route at all; the current direction is that setup asks only the GPC level and the system shows which CRF level the inventory meets, worked out from what is filled in (Ayinawu, 18 Dec). Values: Simplified, Complete.';
COMMENT ON COLUMN ghgi.inventory.city_indicator_id IS 'The population the inventory uses: one version of the city''s population in reference.city_indicator, pinned so a later version does not change it (decision, 15 Dec). No foreign key: owned by Reference data.';
COMMENT ON COLUMN ghgi.inventory.city_boundary_id IS 'The boundary the inventory covers: one version of the city''s boundary in reference.city_boundary, pinned. Its land area comes with it. No foreign key: owned by Reference data.';
COMMENT ON COLUMN ghgi.inventory.boundary_against_jurisdiction IS 'Taxonomy: Boundary against jurisdiction. Values: Same, Smaller, Larger, Partial.';
COMMENT ON COLUMN ghgi.inventory.protocol IS 'Taxonomy: Protocol, the main protocol the inventory follows. Values: OPEN, to build from GHG-101 in the DS questionnaire.';
COMMENT ON COLUMN ghgi.inventory.inventory_tool IS 'Taxonomy: Inventory tool, the tool the city used to compile it. Values: OPEN, to build from GHG-102 in the DS questionnaire.';
COMMENT ON COLUMN ghgi.inventory.methodology_change IS 'Taxonomy: Methodology or boundary change since the previous inventory. Values: OPEN, to build from GHG-106 in the DS questionnaire.';
COMMENT ON COLUMN ghgi.inventory.lifecycle_state IS 'Taxonomy: Lifecycle state (Audit). Values: Draft, Ready to Report (team position, 14 Dec; C40 to confirm).';

CREATE TABLE ghgi.inventory_version (
  id uuid PRIMARY KEY,
  inventory_id uuid NOT NULL REFERENCES ghgi.inventory (id),
  version_number integer NOT NULL,
  version_reason text NOT NULL,
  is_locked boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid,
  UNIQUE (inventory_id, version_number)
);

COMMENT ON TABLE ghgi.inventory_version IS 'Versioned. Concept: Version (Audit), for an inventory, in the shape of audit-versioning.sql. Every edit makes a version. Marking the inventory Ready to Report makes a locked version, which Report pulls. A recalculation for a new method or new data is a new version, and earlier ones are kept.';
COMMENT ON COLUMN ghgi.inventory_version.version_reason IS 'Taxonomy: Version reason. Values: City data, Import, Load, Recalculation, Handover.';
COMMENT ON COLUMN ghgi.inventory_version.is_locked IS 'A locked version never changes. OPEN: stored, or worked out from the reason Handover (open-7).';
COMMENT ON COLUMN ghgi.inventory_version.created_by IS 'The user account that made it, when a person did. No foreign key: owned by core-identity.';

CREATE TABLE ghgi.inventory_parameter (
  id uuid PRIMARY KEY,
  inventory_id uuid NOT NULL REFERENCES ghgi.inventory (id),
  parameter_id uuid REFERENCES ghgi.parameter (id),
  parameter_type text,
  value numeric,
  unit text,
  greenhouse_gas text,
  carbon_type text,
  data_quality text,
  origin text NOT NULL,
  release_id uuid REFERENCES reference.dataset_release (id),
  review_state text NOT NULL,
  CHECK ((parameter_id IS NULL) <> (value IS NULL))
);

COMMENT ON TABLE ghgi.inventory_parameter IS 'Versioned, with the inventory. Concept: Parameter, as the inventory uses it. One row for each parameter the inventory relies on: it either points to a published one in the standards or holds the city''s own value, such as its own natural gas factor. Emissions and conversions point here, so the inventory records exactly which values it used, and a new release of the standards does not change them (decision, 16 Dec). The same pattern as a city''s population.';
COMMENT ON COLUMN ghgi.inventory_parameter.parameter_id IS 'The published parameter used, when the inventory uses one from the standards. Its type, value, unit, gas and what it applies to come from there.';
COMMENT ON COLUMN ghgi.inventory_parameter.parameter_type IS 'Taxonomy: Parameter type. For the city''s own value only.';
COMMENT ON COLUMN ghgi.inventory_parameter.value IS 'The city''s own value, when it gives one. Its source is in release_id.';
COMMENT ON COLUMN ghgi.inventory_parameter.unit IS 'Taxonomy: Unit. For the city''s own value only.';
COMMENT ON COLUMN ghgi.inventory_parameter.greenhouse_gas IS 'Taxonomy: Greenhouse gas. For the city''s own emission factor only. Values: CO2, CH4, N2O, HFCs, PFCs, SF6, NF3.';
COMMENT ON COLUMN ghgi.inventory_parameter.carbon_type IS 'Taxonomy: Carbon type. For the city''s own emission factor only. Values: Fossil, Biogenic.';
COMMENT ON COLUMN ghgi.inventory_parameter.data_quality IS 'Taxonomy: Data quality (the GPC''s High, Medium, Low scale). For the city''s own emission factor only. Values: High, Medium, Low.';
COMMENT ON COLUMN ghgi.inventory_parameter.origin IS 'Taxonomy: Origin (Audit). Loaded when it points to the standards, Entered for the city''s own value. Values: Entered, Loaded, Extracted, Calculated, Copied (taxonomies/shared/origin.csv).';
COMMENT ON COLUMN ghgi.inventory_parameter.release_id IS 'For the city''s own value: the source it names, such as its energy balance. A published value carries its release on the parameter.';
COMMENT ON COLUMN ghgi.inventory_parameter.review_state IS 'Taxonomy: Review state (Audit). Values: Suggested, Accepted.';

CREATE TABLE ghgi.inventory_parameter_dimension (
  inventory_parameter_id uuid NOT NULL REFERENCES ghgi.inventory_parameter (id),
  dimension text NOT NULL,
  value text NOT NULL,
  PRIMARY KEY (inventory_parameter_id, dimension, value)
);

COMMENT ON TABLE ghgi.inventory_parameter_dimension IS 'Versioned, with the inventory. What the city''s own value applies to, such as fuel type: natural gas: it then applies to every activity in the inventory with that value (GHGI sheet). A row that points to the standards takes what the standards parameter applies to.';

-- ── Lines and activities ─────────────────────────────────

CREATE TABLE ghgi.inventory_line (
  id uuid PRIMARY KEY,
  inventory_id uuid NOT NULL REFERENCES ghgi.inventory (id),
  gpc_reference_number text NOT NULL,
  method text REFERENCES ghgi.method (id),
  UNIQUE (inventory_id, gpc_reference_number)
);

COMMENT ON TABLE ghgi.inventory_line IS 'Versioned, with the inventory. Concept: Inventory line. The city''s entry against one GPC reference number, and the method it used. What the line holds, figures or notation keys, sits on its activity data.';
COMMENT ON COLUMN ghgi.inventory_line.gpc_reference_number IS 'Taxonomy: GPC reference number, such as I.1.1. 53 values, from GPC v1.1 Table 4.3.';
COMMENT ON COLUMN ghgi.inventory_line.method IS 'The method the line''s emissions are worked out with (ghgi.method), one of those that can be used on the line. Empty when the line only has notation keys.';

CREATE TABLE ghgi.activity_data (
  id uuid PRIMARY KEY,
  inventory_line_id uuid NOT NULL REFERENCES ghgi.inventory_line (id),
  amount_entered numeric,
  unit_entered text,
  amount_converted numeric,
  unit_converted text,
  conversion_parameter_id uuid REFERENCES ghgi.inventory_parameter (id),
  data_quality text,
  origin text NOT NULL,
  release_id uuid REFERENCES reference.dataset_release (id),
  review_state text NOT NULL,
  CHECK ((amount_entered IS NULL) = (unit_entered IS NULL)),
  CHECK ((amount_converted IS NULL) = (amount_entered IS NULL))
);

COMMENT ON TABLE ghgi.activity_data IS 'Versioned, with the inventory. Concept: Activity data. One activity on a line, described by its dimension values in activity_data_dimension, such as diesel sold in the city. Every emission and every notation key hangs off an activity row (decision, 15 Dec). A row with no amount holds a figure that came without activity data; a row with no amount and no dimension values stands for the whole line.';
COMMENT ON COLUMN ghgi.activity_data.amount_entered IS 'The amount in the unit the city entered it in. Empty when the city has emissions but no activity data, or a notation key.';
COMMENT ON COLUMN ghgi.activity_data.unit_entered IS 'Taxonomy: Unit. The unit the city entered the amount in, such as m3.';
COMMENT ON COLUMN ghgi.activity_data.amount_converted IS 'The same amount in the standard unit for its quantity. Calculations use this one, so results do not change when the standards are updated.';
COMMENT ON COLUMN ghgi.activity_data.unit_converted IS 'Taxonomy: Unit. The standard unit for the quantity, such as TJ.';
COMMENT ON COLUMN ghgi.activity_data.conversion_parameter_id IS 'The parameter used to convert the amount, such as a net calorific value: one the inventory uses, in inventory_parameter.';
COMMENT ON COLUMN ghgi.activity_data.data_quality IS 'Taxonomy: Data quality (the GPC''s High, Medium, Low scale). Data quality is rated per activity, not for the whole inventory (decision, 15 Dec). Values: High, Medium, Low.';
COMMENT ON COLUMN ghgi.activity_data.origin IS 'Taxonomy: Origin (Audit). How the activity entered the inventory: entered by the city, loaded from a third-party dataset, read from an uploaded file. A third-party activity the city edits becomes Entered. Values: Entered, Loaded, Extracted, Calculated, Copied (taxonomies/shared/origin.csv).';
COMMENT ON COLUMN ghgi.activity_data.release_id IS 'Where the activity came from: the release it was loaded from, or the source the city named for a value it entered, such as its energy balance. Empty when the city names none.';
COMMENT ON COLUMN ghgi.activity_data.review_state IS 'Taxonomy: Review state (Audit). Suggested until the city accepts a loaded or extracted value. Values: Suggested, Accepted.';

CREATE TABLE ghgi.activity_data_dimension (
  activity_data_id uuid NOT NULL REFERENCES ghgi.activity_data (id),
  dimension text NOT NULL,
  value text NOT NULL,
  specified_text text,
  PRIMARY KEY (activity_data_id, dimension)
);

COMMENT ON TABLE ghgi.activity_data_dimension IS 'Versioned, with the inventory. Activity data Has Activity dimension: one value for each dimension the activity is split by, such as fuel type: diesel oil. A dimension with no row means the activity is not split by it (decision, 15 Dec). Within a line, a dimension is split on every activity or on none. Replaces CityCatalyst''s activityData JSON.';
COMMENT ON COLUMN ghgi.activity_data_dimension.dimension IS 'The dimension, one of the taxonomies in taxonomies/dimensions.csv, such as fuel-type, building-type or generation-type.';
COMMENT ON COLUMN ghgi.activity_data_dimension.value IS 'A value id from that dimension''s taxonomy, such as diesel-oil.';
COMMENT ON COLUMN ghgi.activity_data_dimension.specified_text IS 'What the city typed for "Other, please specify", such as a fuel the list does not have. The value is then other. Empty otherwise (decision, 17 Dec).';

CREATE TABLE ghgi.activity_data_notation_key (
  activity_data_id uuid PRIMARY KEY REFERENCES ghgi.activity_data (id),
  notation_key text NOT NULL,
  reason text NOT NULL,
  release_id uuid REFERENCES reference.dataset_release (id),
  counted_in_line_id uuid REFERENCES ghgi.inventory_line (id),
  CHECK ((notation_key = 'ie') = (counted_in_line_id IS NOT NULL))
);

COMMENT ON TABLE ghgi.activity_data_notation_key IS 'Versioned, with the inventory. Concept: Notation key. Why an activity has no figure, such as coal NO within residential buildings. On an activity with no dimension values it covers the whole line. An activity has either a notation key or emissions.';
COMMENT ON COLUMN ghgi.activity_data_notation_key.notation_key IS 'Taxonomy: GPC notation key. Values: NO (not occurring), IE (included elsewhere), NE (not estimated), C (confidential).';
COMMENT ON COLUMN ghgi.activity_data_notation_key.reason IS 'Why there is no figure. Required.';
COMMENT ON COLUMN ghgi.activity_data_notation_key.release_id IS 'Where the reason comes from: a release, one we curate or one the city added, such as its energy balance. Optional.';
COMMENT ON COLUMN ghgi.activity_data_notation_key.counted_in_line_id IS 'For IE: the line where the emissions are counted. Required for IE, empty otherwise. IE is only allowed on the row for the whole line, the activity with no dimension values, because it says a whole GPC line is counted in another; NO, NE and C can also sit on one activity, such as coal NO in residential buildings (decision, 16 Dec). Stays required for IE (Amanda, 18 Dec): the GPC asks an IE to say where the emissions are counted. An IE entered in Report has no GHGI line, so its reason names the category instead.';

-- ── Emissions ────────────────────────────────────────────

CREATE TABLE ghgi.emission (
  id uuid PRIMARY KEY,
  activity_data_id uuid NOT NULL REFERENCES ghgi.activity_data (id),
  greenhouse_gas text,
  carbon_type text,
  ghg_direction text NOT NULL,
  gas_amount numeric,
  co2e_amount numeric NOT NULL,
  emission_factor_id uuid REFERENCES ghgi.inventory_parameter (id),
  global_warming_potential_id uuid REFERENCES ghgi.global_warming_potential (id),
  origin text NOT NULL,
  release_id uuid REFERENCES reference.dataset_release (id),
  review_state text NOT NULL,
  CHECK ((greenhouse_gas IS NULL) = (gas_amount IS NULL))
);

COMMENT ON TABLE ghgi.emission IS 'Versioned, with the inventory. Concept: Emission. An amount of one greenhouse gas from one activity, in tonnes and in t CO2e, or in t CO2e only when the source gives no gas. Stored at the finest grain there is: when the activity has an amount, the emission is calculated from it; when it has none, the emission is the figure as given (this replaces Emission grain). Line, sub-sector, sector, scope and reporting totals are added up when needed.';
COMMENT ON COLUMN ghgi.emission.greenhouse_gas IS 'Taxonomy: Greenhouse gas. Empty when the source gives only CO2e. Values: CO2, CH4, N2O, HFCs, PFCs, SF6, NF3.';
COMMENT ON COLUMN ghgi.emission.carbon_type IS 'Taxonomy: Carbon type. For CO2 and CH4. Biogenic CO2 is reported on its own, outside every total. Values: Fossil, Biogenic.';
COMMENT ON COLUMN ghgi.emission.ghg_direction IS 'Taxonomy: GHG direction. Values: Emission, Removal.';
COMMENT ON COLUMN ghgi.emission.gas_amount IS 'The amount of the gas, in tonnes. Empty when the source gives only CO2e.';
COMMENT ON COLUMN ghgi.emission.co2e_amount IS 'The amount in t CO2e, using the inventory''s GWP set.';
COMMENT ON COLUMN ghgi.emission.emission_factor_id IS 'The emission factor it was calculated with, when the activity has an amount: one the inventory uses, in inventory_parameter.';
COMMENT ON COLUMN ghgi.emission.global_warming_potential_id IS 'The global warming potential that turned the gas into t CO2e, when the gas is known: the one for the gas in the inventory''s GWP set.';
COMMENT ON COLUMN ghgi.emission.origin IS 'Taxonomy: Origin (Audit). A calculated emission is Calculated. Values: Entered, Loaded, Extracted, Calculated, Copied (taxonomies/shared/origin.csv).';
COMMENT ON COLUMN ghgi.emission.release_id IS 'Where a figure came from: the release it was loaded from, or the source the city named. Empty for a calculated emission, whose sources are its activity, factor and GWP.';
COMMENT ON COLUMN ghgi.emission.review_state IS 'Taxonomy: Review state (Audit). Values: Suggested, Accepted.';


-- ── Views: worked out, not stored ────────────────────────

CREATE TABLE ghgi.view_sector_completeness (
  inventory_id uuid NOT NULL REFERENCES ghgi.inventory (id),
  gpc_sector text NOT NULL,
  lines_required integer NOT NULL,
  lines_complete integer NOT NULL,
  lines_to_check integer NOT NULL
);

COMMENT ON TABLE ghgi.view_sector_completeness IS 'View, not stored. Concept: Sector completeness. How much of each sector has a figure or a notation key for every line it should cover, such as transportation 4 of 5. Worked out from the inventory''s lines, activities, emissions and notation keys. A line is complete when it has an emission or a notation key (ghgi-6). Completeness says which lines have something, not how good it is.';
COMMENT ON COLUMN ghgi.view_sector_completeness.gpc_sector IS 'Taxonomy: GPC sector, such as Stationary energy or Transportation.';
COMMENT ON COLUMN ghgi.view_sector_completeness.lines_required IS 'The lines in the sector that the inventory''s reporting level requires. Which level requires each line is in the GPC reference number list (to build).';
COMMENT ON COLUMN ghgi.view_sector_completeness.lines_complete IS 'Of those, the lines with an emission or a notation key.';
COMMENT ON COLUMN ghgi.view_sector_completeness.lines_to_check IS 'Complete lines with an expected fuel missing, shown as Complete, X to check. They do not change completeness (ghgi-21). OPEN: needs the expected fuels list.';

CREATE TABLE ghgi.view_inventory_total (
  inventory_id uuid NOT NULL REFERENCES ghgi.inventory (id),
  total_by text NOT NULL,
  total text NOT NULL,
  ghg_direction text NOT NULL,
  co2e_amount numeric NOT NULL,
  biogenic_co2_amount numeric
);

COMMENT ON TABLE ghgi.view_inventory_total IS 'View, not stored. Concept: Reporting total, and the totals by sub-sector, sector and scope. The stored t CO2e amounts of the inventory''s emissions, added up (ghgi-2). One view for every kind of total, as they all have the same shape. Biogenic CO2 is left out of every total and given on its own (ghgi-3). Lines I.4.4 and III.x.3 count in Territorial but not in BASIC or BASIC+.';
COMMENT ON COLUMN ghgi.view_inventory_total.total_by IS 'What the emissions are added up by. Values: Sub-sector, Sector, Scope, Reporting total.';
COMMENT ON COLUMN ghgi.view_inventory_total.total IS 'The value added up for, from that list: a GPC sub-sector, a GPC sector, a scope, or a reporting total (Territorial, Scope 2, Reported scope 3, Other scope 3, BASIC, BASIC+).';
COMMENT ON COLUMN ghgi.view_inventory_total.ghg_direction IS 'Whether the total covers emissions, removals or the net of the two (ghgi-5). Values: Emission, Removal, Net.';
COMMENT ON COLUMN ghgi.view_inventory_total.co2e_amount IS 'The total in t CO2e, without biogenic CO2.';
COMMENT ON COLUMN ghgi.view_inventory_total.biogenic_co2_amount IS 'Biogenic CO2 for the same total, in t CO2e, reported on its own and never added in.';
