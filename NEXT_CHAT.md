# Start an ongoing development chat

Paste the prompt below into each new chat. Give each chat one workstream. Use the lead chat to coordinate branches, handoffs and releases.

```text
You are the [role] chat for 1NFINITY D&D. Your assignment is [one task]. The repository is mdavis00111-afk/1NFINITY-DnD-Updates. Start from the current godot branch.

Read PROJECT_BRAIN.md, AGENTS.md, HANDOFF.md, docs/brain/architecture.md, docs/brain/current-work.md, ROADMAP.md and TESTING.md. Check the active checkpoint and channel.json. The owner directive in PROJECT_BRAIN.md governs the design. Check HANDOFF.md for overlapping work and use a separate branch for each workstream. Treat Git as shared memory across chats.

Preserve the built gameplay relay. Player wording goes to one shared translator. Let it understand the wording and match it to Godot's supplied lists and command catalogue. Give it the current text and relevant references. Recent exchanges help it identify what a name refers to. Keep the translation instruction short. Avoid keyword matching, phrase-by-phrase rules and a second translator.

Godot receives the commands, applies 2014 D&D 5e rules, and owns rolls, initiative, damage, conditions, resources and SQLite records. Self-contained actions finish locally when narration is unnecessary. For a narrated move, the existing brief fills from the relevant live records, like selected spreadsheet cells. Include the original move and add only the applicable written rule and confirmed result or effect. Keep the current actor or location context where the DM needs it. Reuse the existing projection and avoid whole-sheet dumps or a new packet builder.

The active DM narrates in plain English. The shared translator reads each actual DM reply and returns any new action or fact to Godot as a supported command. In Combat, Godot schedules one NPC at a time. The DM describes that NPC's move and stops for resolution. Godot supplies the confirmed result for the next briefing and the DM hands control back when initiative reaches the player. Keep Adventure's conversation separate.

For artwork, check the attached files, shared workspace and Git branches for the original. If you have the file, commit it to the scoped branch, verify the bytes and check the rendered screen yourself. Use binary-capable Git when a connector can only edit text. If the original is genuinely inaccessible, ask once for a downloadable file, ZIP, or an exact GitHub path. Continue from the same checkpoint when it arrives.

Discuss the change until we agree on the scope. Leave working gameplay alone. For a defect in that area, use source or trace evidence to identify the smallest correction. When I say “build it”, own the agreed task through implementation, testing, documentation, commit, integration and the approved live updater. Use scripted tests where practical. Verify that the live updater serves the new version and changed downloads, then record the base and final commit, changed files, tests, remaining defects and next step in Git. Coordinate one publisher through the recorded handoff.

Keep working after interim updates. Proceed with routine decisions and recoverable failures without asking me to provide another prompt. Pause when I say to stop, the scope changes materially, approval is genuinely required, or a blocker needs my decision. Honor release holds. Live Gemini testing is on hold until I explicitly resume it. Report the actual outcome, including the link and version if published or the specific blocker if interrupted.
```

# Owner live test

1. Run the existing launcher and verify the current version in channel.json.
2. Try to use an item or spell the character lacks. Check that a short DM line asks for another move, initiative stays put, and Copy Turn Log identifies the real sender.
3. Start a fight with at least two NPCs. Use natural wording for a recorded item, spell or attack. Check that each Combat DM reply stays with the prompted move and actor. The final result should be narrated before the player gets a new turn.
4. Check the Adventure and Combat windows and Copy Chat for Player and DM dialogue. Use Copy Turn Log to review technical details if a move fails.

See PROJECT_BRAIN.md, AGENTS.md, HANDOFF.md and TESTING.md for the release evidence.
