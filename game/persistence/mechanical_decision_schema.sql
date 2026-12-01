-- The campaign owns decision windows and the verified continuation input.
CREATE TABLE mechanical_decisions(
    id TEXT PRIMARY KEY NOT NULL,
    request_id TEXT NOT NULL REFERENCES gameplay_requests(request_id),
    command_ordinal INTEGER NOT NULL CHECK(typeof(command_ordinal)='integer' AND command_ordinal BETWEEN 1 AND 10000),
    window_key TEXT NOT NULL CHECK(length(window_key) BETWEEN 1 AND 200),
    kind TEXT NOT NULL CHECK(kind IN ('ability_check','saving_throw','reaction','choice')),
    acting_actor_id TEXT NOT NULL REFERENCES actors(id),
    choosing_actor_id TEXT NOT NULL REFERENCES actors(id),
    opened_revision INTEGER NOT NULL CHECK(typeof(opened_revision)='integer' AND opened_revision>=0),
    continuation_json TEXT NOT NULL CHECK(json_valid(continuation_json)),
    settled_revision INTEGER CHECK(settled_revision IS NULL OR (typeof(settled_revision)='integer' AND settled_revision>opened_revision)),
    selected_option TEXT,
    result_json TEXT CHECK(result_json IS NULL OR json_valid(result_json)),
    CHECK((settled_revision IS NULL)=(selected_option IS NULL) AND (settled_revision IS NULL)=(result_json IS NULL)),
    UNIQUE(request_id,command_ordinal,window_key)
);
CREATE UNIQUE INDEX mechanical_one_pending_decision ON mechanical_decisions(request_id) WHERE settled_revision IS NULL;
