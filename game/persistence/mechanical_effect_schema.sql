-- M05 effect instances in the authoritative campaign database.
-- World revisions order state writes. Only an authoritative clock advances duration.
CREATE TABLE mechanical_effects(
    id TEXT PRIMARY KEY NOT NULL,
    source_actor_id TEXT NOT NULL REFERENCES actors(id),
    source_request_id TEXT NOT NULL REFERENCES gameplay_requests(request_id),
    record_key TEXT NOT NULL CHECK(length(record_key) BETWEEN 5 AND 200),
    started_revision INTEGER NOT NULL CHECK(typeof(started_revision)='integer' AND started_revision>=0),
    concentration INTEGER NOT NULL CHECK(concentration IN (0,1)),
    deadline_kind TEXT NOT NULL CHECK(deadline_kind IN ('manual','world_time','turn_start','turn_end','round_start')),
    deadline_second INTEGER CHECK(deadline_second IS NULL OR (typeof(deadline_second)='integer' AND deadline_second>=0)),
    encounter_id TEXT REFERENCES encounters(id),
    boundary_actor_id TEXT REFERENCES actors(id),
    deadline_round INTEGER CHECK(deadline_round IS NULL OR (typeof(deadline_round)='integer' AND deadline_round>=1)),
    ended_revision INTEGER CHECK(ended_revision IS NULL OR (typeof(ended_revision)='integer' AND ended_revision>=started_revision)),
    end_reason TEXT CHECK(end_reason IN ('expired','replaced','concentration_lost','dismissed','source_lost','dispelled','encounter_exit','rest')),
    CHECK((ended_revision IS NULL)=(end_reason IS NULL)),
    CHECK(
        (deadline_kind='manual' AND deadline_second IS NULL AND encounter_id IS NULL AND boundary_actor_id IS NULL AND deadline_round IS NULL)
        OR (deadline_kind='world_time' AND deadline_second IS NOT NULL AND encounter_id IS NULL AND boundary_actor_id IS NULL AND deadline_round IS NULL)
        OR (deadline_kind='round_start' AND deadline_second IS NULL AND encounter_id IS NOT NULL AND boundary_actor_id IS NULL AND deadline_round IS NOT NULL)
        OR (deadline_kind IN ('turn_start','turn_end') AND deadline_second IS NULL AND encounter_id IS NOT NULL AND boundary_actor_id IS NOT NULL AND deadline_round IS NOT NULL)
    )
);

CREATE UNIQUE INDEX mechanical_active_concentration ON mechanical_effects(source_actor_id)
WHERE concentration=1 AND ended_revision IS NULL;

CREATE INDEX mechanical_effect_deadline ON mechanical_effects(deadline_kind,deadline_second,encounter_id,deadline_round,boundary_actor_id)
WHERE ended_revision IS NULL;

CREATE TABLE mechanical_effect_targets(
    effect_id TEXT NOT NULL REFERENCES mechanical_effects(id),
    target_actor_id TEXT NOT NULL REFERENCES actors(id),
    ended_revision INTEGER CHECK(ended_revision IS NULL OR (typeof(ended_revision)='integer' AND ended_revision>=0)),
    end_reason TEXT CHECK(end_reason IN ('successful_save','target_lost','dispelled','cured','encounter_exit','rest')),
    CHECK((ended_revision IS NULL)=(end_reason IS NULL)),
    PRIMARY KEY(effect_id,target_actor_id)
);

CREATE INDEX mechanical_active_effect_targets ON mechanical_effect_targets(target_actor_id,effect_id)
WHERE ended_revision IS NULL;

CREATE TABLE mechanical_effect_conditions(
    effect_id TEXT NOT NULL,
    target_actor_id TEXT NOT NULL,
    condition_id TEXT NOT NULL CHECK(condition_id IN (
        'blinded','charmed','deafened','frightened','grappled','incapacitated','invisible',
        'paralyzed','petrified','poisoned','prone','restrained','stunned','unconscious'
    )),
    PRIMARY KEY(effect_id,target_actor_id,condition_id),
    FOREIGN KEY(effect_id,target_actor_id) REFERENCES mechanical_effect_targets(effect_id,target_actor_id)
);

-- Multiple instances retain their identities even when a condition applies once.
CREATE VIEW mechanical_active_conditions AS
SELECT DISTINCT c.target_actor_id,c.condition_id
FROM mechanical_effect_conditions c
JOIN mechanical_effect_targets t ON t.effect_id=c.effect_id AND t.target_actor_id=c.target_actor_id
JOIN mechanical_effects e ON e.id=c.effect_id
WHERE t.ended_revision IS NULL AND e.ended_revision IS NULL;
