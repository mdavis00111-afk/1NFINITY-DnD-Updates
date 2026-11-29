# Next task — diagnose and correct the existing translator

Read PROJECT_BRAIN.md, AGENTS.md, HANDOFF.md, docs/brain/architecture.md and current-work.md, ROADMAP.md and TESTING.md directly from live godot. The FINAL ARCHITECTURE directive and shared-translator clarification are binding. Published 0.0.40; no release authorized.

Owner request: independently investigate why the existing translator and Adventure pipeline do not behave like the documented map, then find and implement the smallest justified fix. Do not assume a rewrite or a particular code-level solution. Inspect the actual prompt, supplied command catalogue, schemas, dispatch, Godot validation, routing, packet assembly and existing operations. Determine whether the prompt and artificial restrictions are the cause, and identify any genuine missing capabilities. Reuse working code.

Acceptance: one shared translator, source-tagged outbound/inbound uses, recognized commands only; Godot retrieves/validates/executes and handles direct mechanical success/failure without DM or inbound call. Narrative input gets a Godot-built packet containing original text, relevant existing records and written rules; actual DM output is displayed unchanged and translated by the same translator for Godot updates. No English parsing in Godot, no command envelopes from DM, no redundant calls, no duplicate mutations, no invented RAW.

Verify the Adventure path with actual available tests and representative examples in TESTING.md, including potion present/absent, unsupported gold pickup, dialogue, mixed inputs, spell lookup/availability, DM awards and map updates. Investigate the map failure end to end; report separately if it requires work beyond the translator correction. Preserve combat systems for now; after Adventure is verified, separately address combat handover/isolation.

Use scoped branch and normal coordination; update PROJECT_BRAIN.md and handoff with actual findings, changed files, tests and blockers. Preserve existing GUI, saves, campaigns, portraits, settings and updater. No version bump/channel change or merge for release without approval. Historical evidence is not certification.
