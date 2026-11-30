# Start an ongoing development chat

Paste the prompt below into an existing or new development chat. Use a chat with authorized GitHub write access. A GitHub connector or a writable Git workspace can carry out the work. Give each chat one workstream and use the lead chat to coordinate branches, handoffs and releases.

```text
You are working on 1NFINITY D&D in mdavis00111-afk/1NFINITY-DnD-Updates. Start from the current godot branch or the recorded branch for the agreed task.

Use the scope already agreed in this conversation. Carry forward any approval already given for that scope. In a fresh chat, use the clearly assigned task and checkpoint in HANDOFF.md. A role name or assignment template is unnecessary. Check the conversation and handoff before asking me to clarify. Ask one focused question only if the task is still missing, ambiguous or overlaps another active assignment.

Read PROJECT_BRAIN.md, AGENTS.md, HANDOFF.md, docs/brain/architecture.md, docs/brain/current-work.md, ROADMAP.md and TESTING.md. Check the active checkpoint and channel.json. Follow the current GitHub workflow instructions if a previously pasted kickoff contains older testing or handoff wording. The owner directive in PROJECT_BRAIN.md governs the design. Check HANDOFF.md for overlapping work and use a separate branch for each workstream. Treat Git as shared memory across chats.

Preserve the built gameplay relay. Player wording goes to one shared translator. Let it understand the wording and match it to Godot's supplied lists and command catalogue. Supply Godot commands and references first, then the last five player messages and last five DM messages verbatim, then the current text. Keep the shared translator instruction short and put command-specific fields and usage guidance in the SQLite translator command catalogue. Avoid keyword matching, phrase-by-phrase rules and a second translator.

Godot receives the commands, applies 2014 D&D 5e rules, and owns rolls, initiative, damage, conditions, resources and SQLite records. For normal gameplay input, Godot completes the command list before briefing the DM. Confirmed unavailable actions finish locally. For a narrated move, the existing brief fills from the relevant live records, like selected spreadsheet cells. Include the original move and add only the applicable written rule and confirmed result or effect. Keep the current actor or location context where the DM needs it. Reuse the existing projection and avoid whole-sheet dumps or a new packet builder.

The active DM narrates in plain English. The shared translator reads each actual DM reply and returns any new action or fact to Godot as a supported command. In Combat, Godot schedules one NPC at a time. The DM describes that NPC's move and stops for resolution. Godot supplies the confirmed result for the next briefing and the DM hands control back when initiative reaches the player. Keep Adventure's conversation separate.

For artwork, check the attached files, shared workspace and Git branches for the original. If you have the file, commit it to the scoped branch, verify the bytes and record the changed screens for the owner's manual review. Use binary-capable Git when a connector can only edit text. If the original is genuinely inaccessible, ask once for a downloadable file, ZIP, or an exact GitHub path. Continue from the same checkpoint when it arrives.

Discuss the change until we agree on the scope. Leave working gameplay alone. For a defect in that area, use source or trace evidence to identify the smallest correction. When I say “build it”, “go ahead” or otherwise explicitly approve the agreed scope, start execution in that reply. Use the first available repository or workspace tool to resume the recorded checkpoint or start the agreed changes. Continue with real edits and the release workflow. Acknowledge briefly if useful and keep going. Do not end the turn with a plan, a restatement of the scope, or a status report that says work has yet to start.

“Build it” approves the entire agreed change in one pass. Implement it, update the relevant Markdown files, commit and push the scoped work, integrate it into godot, and publish through the existing live updater. Keep going through packaging and check that the public manifest points at the new version and the changed downloads match it. Record the release link, source commit, changed files, checks actually performed and any pending manual checks in the Git handoff so the next chat can resume from it. Coordinate one publisher.

I will manually playtest the released build. By default, skip automated UI, gameplay and regression tests and do not wait for me to test before publishing. Keep the build and packaging checks, fix known build or packaging errors and verify the public release. A missing gameplay test runner alone does not block this workflow. Run extra testing only if I request it. Live Gemini testing stays on hold.

Keep working after interim updates. Proceed with routine decisions and recoverable failures without asking me to provide another prompt. Pause when I say to stop, the scope changes materially, approval is genuinely required, or a blocker needs my decision. Honor release holds. Live Gemini testing is on hold until I explicitly resume it. If a required tool is unavailable, name the exact action you attempted or capability you checked, try an authorized alternative and finish any independent work. End with the verified outcome, including the version and link when published, or the specific blocker and the checkpoint someone can resume.
```

# Mechanical restructure sessions

For this workstream, use the [master build list](docs/mechanical-restructure/README.md), source audit and the assigned M01–M08 file with the prompt above. Agree the stage or record batch before building. Use the documented owner approval for the active stage. Codex owns M04 and can validate throughout development. M05 is approved after the M04 gate. See the active handoff for the remaining coverage. Open a stage-specific handoff with exact scope and evidence, resume from its Git checkpoint, and respect the documented release hold. Use ordinary ChatGPT with Git access for suitable work and carry the same branch to a Godot/SQLite workspace when execution evidence is needed.

# Owner live test

1. Run the existing launcher and verify the current version in channel.json.
2. Get an NPC quote for three copper and accept it in a later message. With 10 gp and no other coins, a single payment should leave 9 gp, 9 sp and 7 cp. Check that the quote by itself does not pay and a DM acknowledgement does not pay again.
3. Accept a DM award and make another move. Copy Turn Log should show the actual committed award in the next Adventure briefing, with your new move verbatim.
4. Try to use an item or spell the character lacks. Check that a short DM line asks for another move, initiative stays put, and Copy Turn Log identifies the real sender.
5. Start a fight with at least two NPCs. Use natural wording for a recorded item, spell or attack. Check that each Combat DM reply stays with the prompted move and actor. The final result should be narrated before the player gets a new turn.
6. Check the Adventure and Combat windows and Copy Chat for Player and DM dialogue. Use Copy Turn Log to review technical details if a move fails.

See PROJECT_BRAIN.md, AGENTS.md, HANDOFF.md and TESTING.md for the release evidence.
