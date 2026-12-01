CREATE TABLE mechanical_effect_repeat_saves(
    effect_id TEXT NOT NULL,
    target_actor_id TEXT NOT NULL,
    phase TEXT NOT NULL CHECK(phase IN ('turn_start','turn_end')),
    ability TEXT NOT NULL CHECK(ability IN ('str','dex','con','int','wis','cha')),
    dc INTEGER NOT NULL CHECK(typeof(dc)='integer' AND dc>=0),
    PRIMARY KEY(effect_id,target_actor_id,phase),
    FOREIGN KEY(effect_id,target_actor_id) REFERENCES mechanical_effect_targets(effect_id,target_actor_id)
);
CREATE INDEX mechanical_repeat_save_actor ON mechanical_effect_repeat_saves(target_actor_id,phase);
