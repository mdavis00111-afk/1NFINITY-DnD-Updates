PRAGMA foreign_keys = ON;
PRAGMA user_version = 4;
CREATE TABLE bundle_meta (
  key TEXT PRIMARY KEY NOT NULL,
  value TEXT NOT NULL
) WITHOUT ROWID;
CREATE TABLE rule_source (
  source_key TEXT PRIMARY KEY NOT NULL,
  ruleset TEXT NOT NULL,
  source_revision TEXT NOT NULL,
  category TEXT NOT NULL,
  canonical_id TEXT NOT NULL,
  locator TEXT NOT NULL,
  distribution TEXT NOT NULL CHECK (distribution IN ('public-link','private-pointer')),
  UNIQUE (ruleset, source_revision, category, canonical_id)
) WITHOUT ROWID;
CREATE TABLE record (
  record_key TEXT PRIMARY KEY NOT NULL,
  ruleset TEXT NOT NULL,
  category TEXT NOT NULL,
  canonical_id TEXT NOT NULL,
  revision INTEGER NOT NULL CHECK (revision > 0),
  name TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('action','generation','condition','modifier','reference')),
  coverage TEXT NOT NULL CHECK (coverage IN ('executable','contextual','blocked')),
  primary_raw_key TEXT NOT NULL REFERENCES rule_source(source_key),
  inputs_json TEXT NOT NULL CHECK (json_valid(inputs_json) AND json_type(inputs_json) = 'object'),
  requires_json TEXT NOT NULL CHECK (json_valid(requires_json) AND json_type(requires_json) = 'array'),
  capabilities_json TEXT NOT NULL CHECK (json_valid(capabilities_json) AND json_type(capabilities_json) = 'array'),
  active INTEGER NOT NULL CHECK (active IN (0,1)),
  UNIQUE (ruleset, category, canonical_id, revision)
) WITHOUT ROWID;
CREATE UNIQUE INDEX one_active_revision ON record(ruleset, category, canonical_id) WHERE active = 1;
CREATE TABLE record_rule (
  record_key TEXT NOT NULL REFERENCES record(record_key),
  source_key TEXT NOT NULL REFERENCES rule_source(source_key),
  PRIMARY KEY (record_key, source_key)
) WITHOUT ROWID;
CREATE TABLE operation (
  record_key TEXT NOT NULL REFERENCES record(record_key),
  ordinal INTEGER NOT NULL CHECK (ordinal > 0),
  opcode TEXT NOT NULL,
  opcode_version INTEGER NOT NULL CHECK (opcode_version > 0),
  params_json TEXT NOT NULL CHECK (json_valid(params_json) AND json_type(params_json) = 'object'),
  when_json TEXT NOT NULL DEFAULT 'true' CHECK (json_valid(when_json)),
  output_key TEXT,
  PRIMARY KEY (record_key, ordinal),
  UNIQUE (record_key, output_key)
) WITHOUT ROWID;
CREATE TABLE receipt_field (
  record_key TEXT NOT NULL REFERENCES record(record_key),
  field TEXT NOT NULL,
  selector_json TEXT NOT NULL CHECK (json_valid(selector_json) AND json_type(selector_json) = 'object'),
  visibility TEXT NOT NULL CHECK (visibility IN ('table','local')),
  PRIMARY KEY (record_key, field)
) WITHOUT ROWID;

CREATE TABLE item_presentation (
  ruleset TEXT NOT NULL,
  catalog_revision TEXT NOT NULL,
  catalog_category TEXT NOT NULL
    CHECK (catalog_category IN ('equipment','magic-items')),
  catalog_id TEXT NOT NULL,
  icon_ref TEXT CHECK (icon_ref IS NULL OR length(trim(icon_ref)) > 0),
  PRIMARY KEY (ruleset, catalog_revision, catalog_category, catalog_id)
) WITHOUT ROWID;

CREATE TABLE equipment_profile (
  record_key TEXT PRIMARY KEY NOT NULL REFERENCES record(record_key),
  parameters_json TEXT NOT NULL CHECK (json_valid(parameters_json) AND json_type(parameters_json) = 'object')
) WITHOUT ROWID;

CREATE TABLE attack_parameter (
  family TEXT PRIMARY KEY NOT NULL,
  record_key TEXT NOT NULL REFERENCES record(record_key),
  parameters_json TEXT NOT NULL CHECK (json_valid(parameters_json) AND json_type(parameters_json) = 'object')
) WITHOUT ROWID;
