# 0.0.43 owner live playtest — independent Codex investigation

Read PROJECT_BRAIN.md and current godot source, HANDOFF.md, AGENTS.md, architecture/current-work, TESTING.md and channel.json first. Review all three logs from this same run:
- [Copy Chat](copy-chat.txt) — selected turns 0–10 and 28–33; private scene omitted.
- [Copy Turn Log](copy-turn-log.txt) — selected original provider request/reply boundaries and settlement/validation evidence from the 86,511-line capture. Capture starts at entry #13188 after 13,187 earlier entries were dropped; it cannot diagnose earlier turns end-to-end. Private history and unrelated save snapshots omitted; game IDs pseudonymized consistently.
- [Copy Log](copy-log.txt) — supplied Windows console and performance records, game IDs pseudonymized.

Owner observations (not a diagnosis):
- Interaction and narration are good, including the selected maturity mode. Preserve the working experience.
- At times I go somewhere and wait, and have to reiterate the action. Likewise opening the door required repeating the intent (chat turns 6–10). May be DM behavior or a Godot lookup issue; not established.
- No combat trigger when I attacked a guard and the other guard drew a weapon and attacked (chat turns 31–33).
- Still no map locations appearing.

Read the three logs together against the actual current implementation. What is not right, why, and what is the fix? Independently trace each failure to its source. Identify any other defects the evidence supports, including mechanics and performance, without assuming prior diagnoses are correct. Distinguish observations from proven causes and limitations. Check what the latest update already addressed to avoid duplicate work. Preserve the owner-approved architecture, NPC behavior, narration and GUI, saves, settings and updater. Do not revive the withdrawn brief or prescribe an architecture rewrite. Return findings and a proposed fix/test scope before implementation; no release or code edits authorized by this evidence handoff.
