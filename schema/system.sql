-- System and identity, logical model, draft (16 Dec 2026). Written as PostgreSQL. See README.md.
-- The cities, people and organisations in the DS, the roles people hold, and who can see and change each city's work.
-- Built from the System and Identity concept model sheet (15 Dec) and the decisions of 16 Dec. Comments name the
-- concept each table comes from. OPEN marks what is not decided, including what is still Stefania's or C40's call.
--
-- Mapped from the sheet, with three changes that follow the review rules: Application, Role and Permission action
-- are lists (taxonomies), and a role's permissions are a mapping table, like a GHGI method and its parameter types.
-- Everything here is a list we keep: no row is sourced or versioned. Elsewhere the model follows what the sheet has
-- decided (16 Dec). Logging changes to people and access, and keeping a closed account's history, is for core-identity.
--
-- Names and email addresses stay in core-identity and never reach the reporting database (Pablo, 10 and 11 Dec).
-- Other domains point to a city record or a user account by id, with no foreign key. Ids that point to Reference
-- data (location) have no foreign key here either.

CREATE SCHEMA IF NOT EXISTS system;

-- ── Organisations and cities ──────────────────────────────

CREATE TABLE system.organisation (
  id uuid PRIMARY KEY,
  name text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE system.organisation IS 'Concept: Organisation. A list we keep: a body that runs or supports the service, such as a city network (C40, GCoM) or a partner a city has invited. Not the same as a Publisher in Audit, which issues datasets: an organisation here is one whose people use the DS.';

CREATE TABLE system.city_record (
  id uuid PRIMARY KEY,
  location_id uuid NOT NULL,
  is_official boolean NOT NULL DEFAULT false,
  confirmed_by_organisation_id uuid REFERENCES system.organisation (id),
  official_contact_id uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX city_record_one_official ON system.city_record (location_id) WHERE is_official;

COMMENT ON TABLE system.city_record IS 'Concept: City record. A list we keep: the DS''s working record for one city. Several records can point to the same city, and at most one is official, once a representative of the city is verified (SYS-R01 to SYS-R04). A record keeps its id when it is made official. Every app''s work belongs to a city record: other domains point to it by id, with no foreign key.';
COMMENT ON COLUMN system.city_record.location_id IS 'The city, a location at the city level in Reference data. No foreign key.';
COMMENT ON COLUMN system.city_record.is_official IS 'Whether staff marked this record official. At most one official record per city. Until it is official the record is read-only in every app, and only an official record can report, submit and appear in Monitor.';
COMMENT ON COLUMN system.city_record.confirmed_by_organisation_id IS 'The organisation that confirmed the record as official.';
COMMENT ON COLUMN system.city_record.official_contact_id IS 'The nominated official contact for the city.';

CREATE TABLE system.system_project (
  id uuid PRIMARY KEY,
  name text NOT NULL,
  owner_organisation_id uuid NOT NULL REFERENCES system.organisation (id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE system.system_project IS 'Concept: System project. A list we keep: a cohort of city records grouped for a programme or for support, owned by one organisation, such as a Brazil pilot cohort owned by C40. A working group, not a membership.';

CREATE TABLE system.system_project_city_record (
  system_project_id uuid NOT NULL REFERENCES system.system_project (id),
  city_record_id uuid NOT NULL REFERENCES system.city_record (id),
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (system_project_id, city_record_id)
);

COMMENT ON TABLE system.system_project_city_record IS 'The city records in a System project. OPEN (sheet, working assumption): only an official city record can be in more than one System project.';

CREATE TABLE system.network_membership (
  id uuid PRIMARY KEY,
  location_id uuid NOT NULL,
  network_organisation_id uuid NOT NULL REFERENCES system.organisation (id),
  network_city_code text,
  joined_on date,
  left_on date,
  membership_source text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE system.network_membership IS 'Concept: Network membership. A list we keep: a city belonging to a city network, such as C40 or GCoM. It is a fact about the place, so it sits on the location and every city record for that city shares it. One row per city per network, with the dates it joined and left; a city has at most one membership per network at a time (decision, 16 Dec, closes open-12). The membership at the moment of Ready to Report decides which network''s questions the city gets. It gives the network''s staff no access to the city''s drafts.';
COMMENT ON COLUMN system.network_membership.location_id IS 'The city, a location at the city level in Reference data. No foreign key.';
COMMENT ON COLUMN system.network_membership.network_organisation_id IS 'The network.';
COMMENT ON COLUMN system.network_membership.network_city_code IS 'The network''s id for the city, such as its GCoM ID. GCoM keeps issuing GCoM IDs in its own system; the DS reads them (SYS-R07).';
COMMENT ON COLUMN system.network_membership.joined_on IS 'When the city joined the network.';
COMMENT ON COLUMN system.network_membership.left_on IS 'When the city left the network. Empty while it is a member.';
COMMENT ON COLUMN system.network_membership.membership_source IS 'Where the membership came from: Staff entry, entered by network or programme staff, or CRM, taken from the CRM once it is in place. Two values, so kept here rather than as a taxonomy (16 Dec).';

-- ── People ───────────────────────────────────────────────

CREATE TABLE system.user_account (
  id uuid PRIMARY KEY,
  name text NOT NULL,
  email text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE system.user_account IS 'Concept: User account. A list we keep: one registered person in the DS. Roles and sign-in identities point to it. Records of who did something, such as who made a version or submitted a report, point to it by id and never copy a name or an email. A closed account keeps its history: for core-identity.';
COMMENT ON COLUMN system.user_account.name IS 'Kept in core-identity only: never reaches the reporting database (Pablo, 10 Dec).';
COMMENT ON COLUMN system.user_account.email IS 'Kept in core-identity only: never reaches the reporting database (Pablo, 10 Dec).';

CREATE TABLE system.city_contact (
  id uuid PRIMARY KEY,
  location_id uuid NOT NULL,
  name text NOT NULL,
  email text,
  user_account_id uuid REFERENCES system.user_account (id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE system.city_contact IS 'Concept: City contact. A list we keep: a person named as the contact for a city, who can be loaded before they have an account. The official contact is invited as the first City Manager. Being a contact gives no access. Held in core-identity as a pending identity until the person accepts (Pablo, 11 Dec).';
COMMENT ON COLUMN system.city_contact.location_id IS 'The city. No foreign key.';
COMMENT ON COLUMN system.city_contact.name IS 'Kept in core-identity only.';
COMMENT ON COLUMN system.city_contact.email IS 'Kept in core-identity only.';
COMMENT ON COLUMN system.city_contact.user_account_id IS 'The account, once the person registers.';

CREATE TABLE system.sign_in_identity (
  id uuid PRIMARY KEY,
  user_account_id uuid NOT NULL REFERENCES system.user_account (id),
  provider text NOT NULL,
  provider_identity text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (provider, provider_identity)
);

COMMENT ON TABLE system.sign_in_identity IS 'Concept: Sign-in identity. A list we keep: the identity a sign-in provider gives for a user account, such as Okta for staff. It proves who signed in and gives no access to data. Nothing outside core-identity points to it.';

CREATE TABLE system.consent_acceptance (
  id uuid PRIMARY KEY,
  user_account_id uuid NOT NULL REFERENCES system.user_account (id),
  policy text NOT NULL,
  policy_version text NOT NULL,
  accepted_on date NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE system.consent_acceptance IS 'Concept: Consent acceptance. A list we keep, one row for each acceptance and never changed: a user accepted one version of a legal or privacy policy (SYS-R50). The rows are the user''s acceptance history.';
COMMENT ON COLUMN system.consent_acceptance.policy IS 'The policy accepted, such as the terms of use or the privacy policy.';

CREATE TABLE system.city_verification (
  id uuid PRIMARY KEY,
  city_record_id uuid NOT NULL REFERENCES system.city_record (id),
  user_account_id uuid NOT NULL REFERENCES system.user_account (id),
  checked_by_organisation_id uuid NOT NULL REFERENCES system.organisation (id),
  checked_on date NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE system.city_verification IS 'Concept: City verification. A list we keep, never changed once recorded: the check that a person really represents the city they want to manage, such as the GCoM helpdesk checking a future City Manager (SYS-R02, SYS-R03).';
COMMENT ON COLUMN system.city_verification.user_account_id IS 'The person checked.';
COMMENT ON COLUMN system.city_verification.checked_by_organisation_id IS 'The organisation that did the check.';

-- ── Roles and permissions ────────────────────────────────

CREATE TABLE system.role (
  id text PRIMARY KEY,
  name text NOT NULL,
  user_type text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE system.role IS 'Taxonomy: Role. A named responsibility in the service, made of a set of permissions, and given in many scopes. A list we keep, with its own table because each role carries its user type and its permissions. Values in taxonomies/system/role.csv. MVP roles from the roles and permissions MVP proposal (v2, 9 Dec): City Manager, City User, Support Group Manager, Organisation Admin, OEF Admin. Public has no login, so it is a user type, not a role anyone holds.';
COMMENT ON COLUMN system.role.user_type IS 'Taxonomy: User type. Values: City team, City supporter, Network and programme staff, OEF staff, Public. OPEN (sheet): which user type Support Group Manager and Organisation Admin belong to.';

CREATE TABLE system.role_permission (
  role_id text NOT NULL REFERENCES system.role (id),
  permission_action text NOT NULL,
  scope_level text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (role_id, permission_action, scope_level)
);

COMMENT ON TABLE system.role_permission IS 'Concept: Permission. One action a role allows, at one scope level, such as Edit draft at application level. A mapping between lists, like a GHGI method and its parameter types. Roles build on each other (a City Manager can do all a City User can): each role lists all its permissions here, so nothing has to follow a chain. The rows load once the roles and permissions matrix is validated.';
COMMENT ON COLUMN system.role_permission.permission_action IS 'Taxonomy: Permission action. Values: View app, View progress, View draft, Download, Edit draft, Comment on draft (after MVP), Submit, Make public, Restore version, Invite user, Manage users, Verify city, Approve report.';
COMMENT ON COLUMN system.role_permission.scope_level IS 'Taxonomy: Scope level. Values: Organisation, System project, City record, Application, Draft.';

-- ── Access ───────────────────────────────────────────────

CREATE TABLE system.access_scope (
  id uuid PRIMARY KEY,
  organisation_id uuid REFERENCES system.organisation (id),
  system_project_id uuid REFERENCES system.system_project (id),
  city_record_id uuid REFERENCES system.city_record (id),
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (num_nonnulls(organisation_id, system_project_id, city_record_id) = 1)
);

COMMENT ON TABLE system.access_scope IS 'Concept: Access scope. A list we keep: where a role applies, which is exactly one organisation, one System project or one city record. Network and programme staff carry one scope, which view_access_scope_city_record turns into cities, so no long list of cities is needed (Pablo, 10 Dec).';

CREATE TABLE system.view_access_scope_city_record (
  access_scope_id uuid NOT NULL REFERENCES system.access_scope (id),
  city_record_id uuid NOT NULL REFERENCES system.city_record (id)
);

COMMENT ON TABLE system.view_access_scope_city_record IS 'View: the city records an access scope covers. A city record scope covers itself, a System project its city records. OPEN: what an organisation scope covers, the cities in its network memberships, the cities in its System projects, or both.';

CREATE TABLE system.role_assignment (
  id uuid PRIMARY KEY,
  user_account_id uuid NOT NULL REFERENCES system.user_account (id),
  role_id text NOT NULL REFERENCES system.role (id),
  access_scope_id uuid NOT NULL REFERENCES system.access_scope (id),
  acting_for_organisation_id uuid REFERENCES system.organisation (id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_account_id, access_scope_id)
);

COMMENT ON TABLE system.role_assignment IS 'Concept: Role assignment. A list we keep: one user account holding one role in one access scope, such as a City Manager for São Paulo''s city record. One role per person per scope at a time (MVP proposal, v2, 9 Dec). A city can have more than one City Manager. OPEN (sheet): how a Support Group Manager that a City Manager adds to the city is stored; suggested (Ayinawu, 15 Dec) as a Support Group Manager assignment with the city record as its scope, giving View progress.';
COMMENT ON COLUMN system.role_assignment.acting_for_organisation_id IS 'The organisation the person acts for, such as a consultancy a city invited.';

CREATE TABLE system.app_access (
  id uuid PRIMARY KEY,
  role_assignment_id uuid NOT NULL REFERENCES system.role_assignment (id),
  application text NOT NULL,
  given_by uuid NOT NULL REFERENCES system.user_account (id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (role_assignment_id, application)
);

COMMENT ON TABLE system.app_access IS 'Concept: App access. A list we keep: what a City Manager lets one City User do in one app, under that user''s role for the city. A City User changes data only in the apps given here, with no default. What they can do there is in app_access_action.';
COMMENT ON COLUMN system.app_access.application IS 'Taxonomy: Application. Values: GHGI, CRVA, CAP, Report.';
COMMENT ON COLUMN system.app_access.given_by IS 'The City Manager who gave it.';

CREATE TABLE system.app_access_action (
  app_access_id uuid NOT NULL REFERENCES system.app_access (id),
  permission_action text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (app_access_id, permission_action)
);

COMMENT ON TABLE system.app_access_action IS 'What the user can do in the app: one row per permission action, such as View draft and Edit draft.';
COMMENT ON COLUMN system.app_access_action.permission_action IS 'Taxonomy: Permission action. Values: View app, View progress, View draft, Download, Edit draft, Comment on draft (after MVP), Submit, Make public, Restore version, Invite user, Manage users, Verify city, Approve report.';

CREATE TABLE system.draft_access (
  id uuid PRIMARY KEY,
  city_record_id uuid NOT NULL REFERENCES system.city_record (id),
  application text NOT NULL,
  product_id uuid NOT NULL,
  role_assignment_id uuid NOT NULL REFERENCES system.role_assignment (id),
  given_by uuid NOT NULL REFERENCES system.user_account (id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE system.draft_access IS 'Concept: Draft access. A list we keep: a city sharing one product, such as one inventory or one CRVA, with someone outside its team, to view or to view and edit. Given by the City Manager or a City User with access to that app, and withdrawn at any time. It never lets them submit, move work between stages or publish. Without it, that person sees none of the product''s data while it is a draft. What they can do is in draft_access_action.';
COMMENT ON COLUMN system.draft_access.application IS 'Taxonomy: Application. The app the product is in. Values: GHGI, CRVA, CAP, Report.';
COMMENT ON COLUMN system.draft_access.product_id IS 'The product shared, such as an inventory. No foreign key: owned by the app. The share covers one product, not a whole app (MVP proposal, v2, 9 Dec).';
COMMENT ON COLUMN system.draft_access.role_assignment_id IS 'The person given access, through their role assignment, as on the sheet''s Relations tab. OPEN (sheet): whether a person with only a share holds a role in the city; suggested (Ayinawu, 11 Dec): no role, only the share, which would point the share to the user account instead.';
COMMENT ON COLUMN system.draft_access.given_by IS 'The city team member who gave it.';

CREATE TABLE system.draft_access_action (
  draft_access_id uuid NOT NULL REFERENCES system.draft_access (id),
  permission_action text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (draft_access_id, permission_action)
);

COMMENT ON TABLE system.draft_access_action IS 'What the person can do with the product: one row per permission action. At MVP the share is to view (View draft), or to view and edit (View draft and Edit draft); comment comes after MVP.';
COMMENT ON COLUMN system.draft_access_action.permission_action IS 'Taxonomy: Permission action. Values: View app, View progress, View draft, Download, Edit draft, Comment on draft (after MVP), Submit, Make public, Restore version, Invite user, Manage users, Verify city, Approve report.';

CREATE TABLE system.invitation (
  id uuid PRIMARY KEY,
  email text NOT NULL,
  role_id text NOT NULL REFERENCES system.role (id),
  access_scope_id uuid NOT NULL REFERENCES system.access_scope (id),
  sent_by uuid NOT NULL REFERENCES system.user_account (id),
  sent_at timestamptz NOT NULL DEFAULT now(),
  role_assignment_id uuid REFERENCES system.role_assignment (id),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE system.invitation IS 'Concept: Invitation. A list we keep: a request for a person to join the service with an intended role and scope, which can be sent before they have an account. One that is not accepted gives no access. A City Manager choosing a City User''s apps when inviting is part of the invitation (MVP proposal, v2, 9 Dec). OPEN: where the chosen apps are held until the invitation is accepted.';
COMMENT ON COLUMN system.invitation.email IS 'Where the invitation is sent. Kept in core-identity only, as a pending identity until the person accepts (Pablo, 11 Dec).';
COMMENT ON COLUMN system.invitation.role_assignment_id IS 'The role assignment made when the invitation is accepted. Empty until then.';

ALTER TABLE system.city_record ADD FOREIGN KEY (official_contact_id) REFERENCES system.city_contact (id);
