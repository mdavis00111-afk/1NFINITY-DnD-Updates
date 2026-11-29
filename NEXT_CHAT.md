# Next task — restore final owner architecture

Read PROJECT_BRAIN.md, AGENTS.md, HANDOFF.md, docs/brain/architecture.md and current-work.md, ROADMAP.md and TESTING.md from live godot. The FINAL ARCHITECTURE directive is binding regardless of historical instructions. Current published 0.0.40; no new release authorized.

1. Trace the actual Adventure pipeline and registered Godot command catalogue. Restore independent outbound/inbound translators using all applicable supported commands. Godot builds the packet with original input, rules and verified state; DM outputs plain English; show its response unchanged while inbound translates and Godot updates. No English keyword parsing, no DM operation envelopes, no unnecessary AI packet generation. Preserve existing mechanical/SQL handlers and transaction/recovery guards.
2. Verify Adventure independently: dialogue/no-op, potion, spell eligibility and written rules, transactions, rewards, HP/death, retry/replay, persistence and map. Trace reported map failure through disclosure, inbound, SQL coordinates/routes, projection and rendering. Report actual gaps; do not invent RAW.
3. Only after Adventure is verified, address separate Combat DM entry brief, encounter conversation and factual results brief back to Adventure. Shared Godot engine/translators, isolated orchestration. Preserve current combat code during Adventure correction.
4. Record scoped branch, files, tests and blockers; review with owner before publication. Keep existing GUI, campaigns, saves, portraits, settings and updater. No version bump/channel change without approval.

Prior 0.0.39/0.0.40 evidence is historical, not certification of this architecture. Native Windows and live Gemini acceptance outstanding. See TESTING.md.
