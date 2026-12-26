-- CRVA, logical model, draft (27 Dec 2026). Written as PostgreSQL. See README.md.
-- A city's assessment of how climate hazards could harm it. Built from concepts/crva.yaml, and it follows the CRVA map in
-- site/concepts.c4. Comments name the concept each table comes from. The examples in the comments are made up and come from
-- concepts/crva-example.yaml. OPEN marks what is not decided.
--
-- How it fits together:
--   Lists              hazard, receptor, risk_pathway and indicator: the shared words everything else picks from.
--   What is assessed   risk: one hazard that could harm one receptor, under one scenario. Every result points to a risk.
--   Inputs             risk_indicator and hazard_case. Sourced, so cities can share them. risk_indicator_risk says which
--                      risks each indicator is about.
--   Results            impact, index_score and rating: one table for each way of assessing. They are different things, an
--                      amount of harm, a position among places and an opinion, and are never averaged.
--   Conclusion         risk_level: what the city decides, and risk_level_evidence: the results it is based on.
-- The place is on each result and each level, not on the risk, because one index covers many places.
--
-- These tables hold clean values only. What a document says in its own words, with its page and quote, belongs to the step
-- that loads it. The DS keeps finished index scores and does not calculate them, so there are no weights here.
-- Ids that point to another system (city record, Reference data, user account) have no foreign key. The one exception is
-- release_id, which points to the release tables in audit-sourcing.sql.

CREATE SCHEMA IF NOT EXISTS crva;

-- ── Lists ──────────────────────────────────────────────────
-- Taxonomies with their own table, because their values carry properties other tables need. The values are in taxonomies/.

CREATE TABLE crva.hazard (
  id text PRIMARY KEY,
  name text NOT NULL,
  meaning text,
  hazard_category text NOT NULL,
  temporal_profile text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE crva.hazard IS 'Taxonomy: Hazard. One row is one climate hazard, such as Coastal Flood. From the Common CRVA Taxonomy. Its 36 values are in taxonomies/shared/hazard.csv.';
COMMENT ON COLUMN crva.hazard.id IS 'The hazard in lowercase, words joined by hyphens, such as coastal-flood.';
COMMENT ON COLUMN crva.hazard.meaning IS 'Empty for the two hazards the Common CRVA Taxonomy does not define yet.';
COMMENT ON COLUMN crva.hazard.hazard_category IS 'Taxonomy: Hazard category, the group it belongs to, such as Heat or Flooding.';
COMMENT ON COLUMN crva.hazard.temporal_profile IS 'Taxonomy: Temporal profile, how it behaves over time. It says which kind of hazard case to expect: Episodic hazards have events, and Progressive or Sustained ones have lasting changes. Values: Episodic, Progressive or Sustained, Mixed.';

CREATE TABLE crva.receptor (
  id text PRIMARY KEY,
  name text NOT NULL,
  meaning text,
  receptor_family text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE crva.receptor IS 'Taxonomy: Receptor. One row is one kind of person, thing or system that could be harmed, such as Buildings and Housing. From the Common CRVA Taxonomy. Its 25 values are in taxonomies/shared/receptor.csv.';
COMMENT ON COLUMN crva.receptor.id IS 'The receptor in lowercase, words joined by hyphens, such as buildings-and-housing.';
COMMENT ON COLUMN crva.receptor.receptor_family IS 'Taxonomy: Receptor family, the group it belongs to, such as Built Environment.';

CREATE TABLE crva.risk_pathway (
  id text PRIMARY KEY,
  name text NOT NULL,
  meaning text,
  hazard text NOT NULL REFERENCES crva.hazard (id),
  receptor text NOT NULL REFERENCES crva.receptor (id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (hazard, receptor)
);

COMMENT ON TABLE crva.risk_pathway IS 'Taxonomy: Risk pathway. One row is one hazard and one receptor it could harm. It says the harm is possible, not how likely or how bad. From the Common CRVA Taxonomy. Its 734 values are in taxonomies/shared/risk_pathway.csv.';
COMMENT ON COLUMN crva.risk_pathway.id IS 'The two ids together, such as coastal-flood--buildings-and-housing.';
COMMENT ON COLUMN crva.risk_pathway.meaning IS 'Why the harm is possible.';

CREATE TABLE crva.indicator (
  id text PRIMARY KEY,
  name text NOT NULL,
  meaning text NOT NULL,
  unit text,
  hazard_attribute text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE crva.indicator IS 'Taxonomy: Indicator. One row is one thing that can be measured, such as Flood depth, defined once for every city. The same shape as reference.indicator, which holds the ones more than one app uses. Values: OPEN, from Maureen''s pilot list (open-36), so there is no file yet.';
COMMENT ON COLUMN crva.indicator.id IS 'The indicator in lowercase, words joined by hyphens, such as flood-depth.';
COMMENT ON COLUMN crva.indicator.unit IS 'Taxonomy: Unit, the one its values are in, such as m.';
COMMENT ON COLUMN crva.indicator.hazard_attribute IS 'Taxonomy: Hazard attribute, what a hazard indicator says about the hazard. Empty for exposure and vulnerability indicators. Values: Probability, Frequency, Intensity, Duration, Scale.';

-- ── What is assessed ───────────────────────────────────────

CREATE TABLE crva.assessment (
  id uuid PRIMARY KEY,
  city_record_id uuid NOT NULL,
  title text NOT NULL,
  period_start date NOT NULL,
  period_end date NOT NULL,
  city_indicator_id uuid,
  city_boundary_id uuid NOT NULL,
  lifecycle_state text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (period_end >= period_start)
);

COMMENT ON TABLE crva.assessment IS 'Versioned. Concept: CRVA. One row is one city''s CRVA. Everything else a city records here belongs to it, and Report reads its locked version. Its versions are in assessment_version.';
COMMENT ON COLUMN crva.assessment.city_record_id IS 'Concept: City record (System). No foreign key: owned by core-identity.';
COMMENT ON COLUMN crva.assessment.title IS 'The name of the CRVA.';
COMMENT ON COLUMN crva.assessment.period_start IS 'The span the CRVA is for, such as 2025 to 2030, as an inventory has. Not the same as a scenario''s period, which can be much later, such as 2100.';
COMMENT ON COLUMN crva.assessment.city_indicator_id IS 'The population it uses: one version in reference.city_indicator, pinned so a later version does not change it. No foreign key: owned by Reference data.';
COMMENT ON COLUMN crva.assessment.city_boundary_id IS 'The boundary it covers: one version in reference.city_boundary, pinned. No foreign key: owned by Reference data.';
COMMENT ON COLUMN crva.assessment.lifecycle_state IS 'Taxonomy: Lifecycle state (Audit). Values: Draft, Ready to Report.';

CREATE TABLE crva.assessment_version (
  id uuid PRIMARY KEY,
  assessment_id uuid NOT NULL REFERENCES crva.assessment (id),
  version_number integer NOT NULL,
  version_reason text NOT NULL,
  is_locked boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid,
  UNIQUE (assessment_id, version_number)
);

COMMENT ON TABLE crva.assessment_version IS 'Versioned. Concept: Version (Audit), for an assessment, in the shape of audit-versioning.sql. Every edit makes a version. Marking it Ready to Report makes a locked version, which Report pulls.';
COMMENT ON COLUMN crva.assessment_version.version_reason IS 'Taxonomy: Version reason. Values: City data, Import, Load, Recalculation, Handover.';
COMMENT ON COLUMN crva.assessment_version.created_by IS 'The user account that made it, when a person did. No foreign key: owned by core-identity.';

CREATE TABLE crva.scenario (
  id uuid PRIMARY KEY,
  assessment_id uuid NOT NULL REFERENCES crva.assessment (id),
  name text NOT NULL,
  period_start date NOT NULL,
  period_end date NOT NULL,
  hazard_state text NOT NULL,
  exposure_state text NOT NULL,
  vulnerability_state text NOT NULL,
  emissions_scenario text,
  UNIQUE (assessment_id, name),
  CHECK (period_end >= period_start)
);

COMMENT ON TABLE crva.scenario IS 'Versioned, with the assessment. Concept: Scenario. One row is one situation a risk is assessed in, today or in a possible future. An event happens within a scenario and is not part of it, so a scenario has no probability. It never assumes a new action.';
COMMENT ON COLUMN crva.scenario.name IS 'A short name, such as Today, or 2100, sea 1 m higher.';
COMMENT ON COLUMN crva.scenario.period_start IS 'The span it is for, such as 2025, or 2041 to 2070.';
COMMENT ON COLUMN crva.scenario.hazard_state IS 'Whether the hazard is as today or projected. Values: Today, Projected.';
COMMENT ON COLUMN crva.scenario.exposure_state IS 'Whether the people, buildings and other receptors are as today or projected. Values: Today, Projected.';
COMMENT ON COLUMN crva.scenario.vulnerability_state IS 'Whether the vulnerability is as today or projected. Values: Today, Projected.';
COMMENT ON COLUMN crva.scenario.emissions_scenario IS 'The reason the climate changes, such as SSP2-4.5. Empty for today, or when none is given.';

CREATE TABLE crva.risk (
  id uuid PRIMARY KEY,
  scenario_id uuid NOT NULL REFERENCES crva.scenario (id),
  risk_pathway text NOT NULL REFERENCES crva.risk_pathway (id),
  UNIQUE (scenario_id, risk_pathway)
);

COMMENT ON TABLE crva.risk IS 'Versioned, with the assessment. Concept: Risk to assess. One row is one hazard that could harm one receptor, under one scenario, such as coastal flood affecting buildings, today. It holds no numbers. Results from different ways of assessing are about the same risk when they point to the same row. Its assessment is the scenario''s.';
COMMENT ON COLUMN crva.risk.risk_pathway IS 'Taxonomy: Risk pathway, one hazard and one receptor, such as coastal-flood--buildings-and-housing.';

-- ── Inputs ─────────────────────────────────────────────────

CREATE TABLE crva.hazard_case (
  id uuid PRIMARY KEY,
  name text NOT NULL,
  kind text NOT NULL,
  hazard text NOT NULL REFERENCES crva.hazard (id),
  release_id uuid NOT NULL REFERENCES reference.dataset_release (id),
  loaded_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (release_id, name)
);

COMMENT ON TABLE crva.hazard_case IS 'Sourced. Concept: Hazard case. One row is one event, or one lasting change, that an impact estimate is run for, such as a 1% coastal flood. How strong and how likely it is are risk indicators that point to it.';
COMMENT ON COLUMN crva.hazard_case.name IS 'A short name, such as 1% coastal flood.';
COMMENT ON COLUMN crva.hazard_case.kind IS 'Whether it is one event or a lasting change. The hazard''s temporal_profile says which to expect. Values: Event, Sustained condition.';
COMMENT ON COLUMN crva.hazard_case.hazard IS 'Taxonomy: Hazard, such as coastal-flood.';

CREATE TABLE crva.risk_indicator (
  id uuid PRIMARY KEY,
  indicator text NOT NULL REFERENCES crva.indicator (id),
  risk_component text NOT NULL,
  value numeric NOT NULL,
  unit text NOT NULL,
  location_id uuid NOT NULL,
  period_start date NOT NULL,
  period_end date NOT NULL,
  is_projected boolean NOT NULL,
  emissions_scenario text,
  hazard_case_id uuid REFERENCES crva.hazard_case (id),
  release_id uuid NOT NULL REFERENCES reference.dataset_release (id),
  loaded_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE NULLS NOT DISTINCT (release_id, indicator, location_id, period_start, period_end, emissions_scenario, hazard_case_id),
  CHECK (period_end >= period_start),
  CHECK (is_projected OR emissions_scenario IS NULL)
);

COMMENT ON TABLE crva.risk_indicator IS 'Sourced. Concept: Risk indicator, and its kinds: Hazard indicator, Exposure indicator and Vulnerability indicator. One row is one number for one indicator, in one place and period, such as flood depth: 1 m in Harbour. Stored once: an impact estimate and an index can use the same row. An Exposed amount is an exposure indicator with its hazard case filled in, such as 1,000 buildings in the area of a 1% flood.';
COMMENT ON COLUMN crva.risk_indicator.indicator IS 'Taxonomy: Indicator, what is measured, such as flood-depth.';
COMMENT ON COLUMN crva.risk_indicator.risk_component IS 'Taxonomy: Risk component, which kind of indicator it is. Values used here: Hazard, Exposure, Sensitivity, Coping capacity, Adaptive capacity. The last three are the parts of vulnerability; Vulnerability is used when the part is not known.';
COMMENT ON COLUMN crva.risk_indicator.unit IS 'Taxonomy: Unit, such as m, % or buildings.';
COMMENT ON COLUMN crva.risk_indicator.location_id IS 'The place, from reference.location. No foreign key: owned by Reference data.';
COMMENT ON COLUMN crva.risk_indicator.period_start IS 'The span the value is about.';
COMMENT ON COLUMN crva.risk_indicator.is_projected IS 'Whether it is projected and not measured.';
COMMENT ON COLUMN crva.risk_indicator.emissions_scenario IS 'For a projected value, the emissions scenario behind it, such as SSP2-4.5, so two projections for the same year are not mixed up. Empty when it is measured, or when none is given.';
COMMENT ON COLUMN crva.risk_indicator.hazard_case_id IS 'The hazard case it depends on, such as the depth of one flood, or the buildings in its area. Empty when it does not depend on one, such as the age of buildings.';

CREATE TABLE crva.risk_indicator_risk (
  risk_indicator_id uuid NOT NULL REFERENCES crva.risk_indicator (id),
  risk_id uuid NOT NULL REFERENCES crva.risk (id),
  PRIMARY KEY (risk_indicator_id, risk_id)
);

COMMENT ON TABLE crva.risk_indicator_risk IS 'Versioned, with the assessment. One row says that one risk indicator is about one risk, such as 1,000 buildings in the flood area, about coastal flood affecting buildings today. Every risk indicator in an assessment has at least one, so it always has a hazard, a receptor and a scenario, even when no impact or index uses it. One indicator can be about several risks. A number whose risk or scenario is not known stays in the processing step.';

-- ── Impact estimate: what would happen, and how bad ────────

CREATE TABLE crva.impact (
  id uuid PRIMARY KEY,
  risk_id uuid NOT NULL REFERENCES crva.risk (id),
  hazard_case_id uuid NOT NULL REFERENCES crva.hazard_case (id),
  location_id uuid NOT NULL,
  harm text NOT NULL,
  value numeric NOT NULL,
  unit text NOT NULL,
  exposed_amount_id uuid REFERENCES crva.risk_indicator (id),
  vulnerability_basis text,
  is_recorded boolean,
  origin text NOT NULL,
  release_id uuid REFERENCES reference.dataset_release (id),
  review_state text NOT NULL,
  UNIQUE NULLS NOT DISTINCT (risk_id, hazard_case_id, location_id, harm, release_id)
);

COMMENT ON TABLE crva.impact IS 'Versioned, with the assessment. Concept: Impact. One row is one kind of harm, from one hazard case, in one place, such as 400 damaged buildings. It is a function of how strong the hazard is, what it reaches and the potential for damage, so none of them is counted again. The probability is not in it: see view_estimated_risk.';
COMMENT ON COLUMN crva.impact.hazard_case_id IS 'The event or lasting change that does the harm.';
COMMENT ON COLUMN crva.impact.location_id IS 'The place, from reference.location. No foreign key: owned by Reference data.';
COMMENT ON COLUMN crva.impact.harm IS 'The kind of harm, such as Damaged buildings.';
COMMENT ON COLUMN crva.impact.unit IS 'Taxonomy: Unit, such as buildings.';
COMMENT ON COLUMN crva.impact.exposed_amount_id IS 'Concept: Exposed amount. The exposure indicator that counts what the hazard case reaches, such as 1,000 buildings. Empty when the source does not give it.';
COMMENT ON COLUMN crva.impact.vulnerability_basis IS 'Concept: Vulnerability. The potential for damage: what says how badly things are harmed, such as a damage curve, 40% damaged at 1 m. In words, not a number to combine. Empty when the source does not say.';
COMMENT ON COLUMN crva.impact.is_recorded IS 'True when the harm really happened, such as 30 deaths in a past heatwave. False when it is estimated. Empty when the source does not say.';
COMMENT ON COLUMN crva.impact.origin IS 'Taxonomy: Origin (Audit). Values: Entered, Loaded, Extracted, Calculated, Copied.';
COMMENT ON COLUMN crva.impact.release_id IS 'The document, national system or dataset it came from. Empty when the city names none.';
COMMENT ON COLUMN crva.impact.review_state IS 'Taxonomy: Review state (Audit). Values: Suggested, Accepted.';

CREATE TABLE crva.view_estimated_risk (
  impact_id uuid PRIMARY KEY REFERENCES crva.impact (id),
  harm text NOT NULL,
  value numeric NOT NULL,
  unit text NOT NULL,
  probability numeric NOT NULL,
  probability_unit text NOT NULL
);

COMMENT ON TABLE crva.view_estimated_risk IS 'View. Concept: Estimated risk. One row is one impact with the probability of its hazard case, such as 400 damaged buildings, 1% chance a year. Worked out from impact and the probability indicator of the same hazard case, and not stored. Recorded harm is not in it, as it already happened, and neither is an impact whose hazard case has no probability.';
COMMENT ON COLUMN crva.view_estimated_risk.probability IS 'From the risk indicator of the same hazard case whose hazard_attribute is Probability.';

-- ── Comparative index: where it is worse, and why ──────────

CREATE TABLE crva.index_score (
  id uuid PRIMARY KEY,
  risk_id uuid NOT NULL REFERENCES crva.risk (id),
  location_id uuid NOT NULL,
  risk_component text NOT NULL,
  score numeric NOT NULL,
  scale text NOT NULL,
  compared_with text NOT NULL,
  origin text NOT NULL,
  release_id uuid REFERENCES reference.dataset_release (id),
  review_state text NOT NULL,
  UNIQUE NULLS NOT DISTINCT (risk_id, location_id, risk_component, release_id)
);

COMMENT ON TABLE crva.index_score IS 'Versioned, with the assessment. Concepts: Hazard index, Exposure index, Vulnerability index and Comparative risk. One row is one score for one place, for one part of a risk or the whole of it, such as 0.92 for Harbour. It only means something next to the other places in the same index. It is not an amount of harm or a probability. Only the scores a source gives are kept: some give the final score alone.';
COMMENT ON COLUMN crva.index_score.location_id IS 'The place, from reference.location. No foreign key: owned by Reference data.';
COMMENT ON COLUMN crva.index_score.risk_component IS 'Taxonomy: Risk component, which score it is. Values used here: Hazard, Exposure, Vulnerability, and Risk for the comparative risk, the final score.';
COMMENT ON COLUMN crva.index_score.scale IS 'What the lowest and highest scores mean, such as 0 is the lowest district and 1 the highest.';
COMMENT ON COLUMN crva.index_score.compared_with IS 'The places it is compared with, such as the three districts of the city.';
COMMENT ON COLUMN crva.index_score.origin IS 'Taxonomy: Origin (Audit). Values: Entered, Loaded, Extracted, Calculated, Copied.';
COMMENT ON COLUMN crva.index_score.release_id IS 'The document, national system or dataset it came from. Empty when the city names none.';
COMMENT ON COLUMN crva.index_score.review_state IS 'Taxonomy: Review state (Audit). Values: Suggested, Accepted.';

CREATE TABLE crva.index_score_indicator (
  index_score_id uuid NOT NULL REFERENCES crva.index_score (id),
  risk_indicator_id uuid NOT NULL REFERENCES crva.risk_indicator (id),
  PRIMARY KEY (index_score_id, risk_indicator_id)
);

COMMENT ON TABLE crva.index_score_indicator IS 'Versioned, with its score. One row is one risk indicator that goes into one score, such as flood depth in the hazard index. It shows what a score is made of. No weights. Empty when the source does not list its indicators.';

-- ── Judged rating: what people think, using written criteria ──

CREATE TABLE crva.rating (
  id uuid PRIMARY KEY,
  risk_id uuid NOT NULL REFERENCES crva.risk (id),
  location_id uuid NOT NULL,
  rated_part text NOT NULL,
  level text NOT NULL,
  scale text NOT NULL,
  reason text,
  origin text NOT NULL,
  release_id uuid REFERENCES reference.dataset_release (id),
  review_state text NOT NULL,
  UNIQUE NULLS NOT DISTINCT (risk_id, location_id, rated_part, release_id)
);

COMMENT ON TABLE crva.rating IS 'Versioned, with the assessment. Concepts: Probability rating, Exposure rating, Impact rating and Judged risk. One row is one level that people chose, for one part of a risk or the whole of it, in one place, such as impact: 4 out of 5. Most methods rate two parts and combine them. It has no hazard case and no indicators.';
COMMENT ON COLUMN crva.rating.location_id IS 'The place, from reference.location. No foreign key: owned by Reference data.';
COMMENT ON COLUMN crva.rating.rated_part IS 'Values: Probability, Exposure, Impact, and Risk for the judged risk, the combined rating.';
COMMENT ON COLUMN crva.rating.level IS 'The level on the source''s own scale, a number or a word, such as 4 or Medium.';
COMMENT ON COLUMN crva.rating.scale IS 'What the levels mean, such as 1 is very small and 5 is extreme.';
COMMENT ON COLUMN crva.rating.reason IS 'Why it was chosen. Empty when it is not given.';
COMMENT ON COLUMN crva.rating.origin IS 'Taxonomy: Origin (Audit). Values: Entered, Loaded, Extracted, Calculated, Copied.';
COMMENT ON COLUMN crva.rating.release_id IS 'The document it came from. Empty when the city names none.';
COMMENT ON COLUMN crva.rating.review_state IS 'Taxonomy: Review state (Audit). Values: Suggested, Accepted.';

-- ── Conclusion ─────────────────────────────────────────────

CREATE TABLE crva.risk_level (
  id uuid PRIMARY KEY,
  risk_id uuid NOT NULL REFERENCES crva.risk (id),
  location_id uuid NOT NULL,
  level text NOT NULL,
  reason text NOT NULL,
  origin text NOT NULL,
  release_id uuid REFERENCES reference.dataset_release (id),
  review_state text NOT NULL,
  UNIQUE (risk_id, location_id)
);

COMMENT ON TABLE crva.risk_level IS 'Versioned, with the assessment. Concept: Risk level. One row is the level a city gives one risk, in one place, with a reason, such as High for Harbour. The one answer every city has, whichever way it assessed.';
COMMENT ON COLUMN crva.risk_level.location_id IS 'The place, from reference.location: usually the whole city, and it can be smaller, such as a district. No foreign key: owned by Reference data.';
COMMENT ON COLUMN crva.risk_level.level IS 'Taxonomy: Risk level. Values: OPEN, the scale and what each level means (open-33).';
COMMENT ON COLUMN crva.risk_level.reason IS 'Why the city chose it, such as 400 damaged buildings, and Harbour is the worst district.';
COMMENT ON COLUMN crva.risk_level.origin IS 'Taxonomy: Origin (Audit). Values: Entered, Loaded, Extracted, Calculated, Copied.';
COMMENT ON COLUMN crva.risk_level.release_id IS 'The document it came from, such as a published CRVA. Empty when the city sets it here.';
COMMENT ON COLUMN crva.risk_level.review_state IS 'Taxonomy: Review state (Audit). Values: Suggested, Accepted.';

CREATE TABLE crva.risk_level_evidence (
  id uuid PRIMARY KEY,
  risk_level_id uuid NOT NULL REFERENCES crva.risk_level (id),
  impact_id uuid REFERENCES crva.impact (id),
  index_score_id uuid REFERENCES crva.index_score (id),
  rating_id uuid REFERENCES crva.rating (id),
  UNIQUE NULLS NOT DISTINCT (risk_level_id, impact_id, index_score_id, rating_id),
  CHECK (num_nonnulls(impact_id, index_score_id, rating_id) = 1)
);

COMMENT ON TABLE crva.risk_level_evidence IS 'Versioned, with its risk level. One row is one result a risk level is based on: an impact, an index score or a rating, exactly one. The result is about the same risk as the level. A level can have none, when the city gives only a reason.';
