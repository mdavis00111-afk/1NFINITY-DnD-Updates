# 1NFINITY D&D — Changelog
Live channel: `godot`. See [channel.json](channel.json) for the current release manifest.

## 0.0.61 owner playtest

- Executes agreed local coin payments before narration, with change from the existing purse.
- Carries verified inbound results into the next Adventure brief and includes applicable written rules from the settled command list.
- Uses SQLite records for currency exchange, supported healing and ration effects, and selected character and NPC generation defaults.

## 0.0.57 owner playtest

- Displays the full purse on player screens and makes change for verified local payments at the 2014 rates.
- Keeps insufficient payments from blocking later actions and recovers fight lineups whose deferred NPC references are missing.

## 0.0.55 owner playtest

- Opens Campaign Manager and Character Manager directly from Start Quest and places the fullscreen switch in the opening screen's top-right corner.
- Preserves unfinished New Campaign fields when adding a character, and selects the new character once it is ready.
- Groups prompt and rules tools under Developer and links API Settings to Google AI Studio.

## 0.0.53 owner playtest

- Makes the Combat DM brief explicit about the current player move or scheduled NPC action. Godot supplies the confirmed results for narration before the next move.

## 0.0.52 owner playtest

- Groups live item, weapon, skill and spell references by combatant for translation.
- Shows player text and DM dialogue across Adventure and Combat, including brief availability replies. Detailed traces remain in Copy Turn Log.
- Carries each NPC's verified result through the initiative sequence and narrates the last result before returning control to the player.

## 0.0.51 owner playtest

- Uses the shared translator to relay combat actions. Godot selects the equipped weapon or an unarmed strike for a generic attack, settles the roll and HP, and advances initiative.
- Gives the Combat DM a shorter brief with the original move and the confirmed outcome. An explicit wait can advance the turn and an established escape opens Withdraw.

## 0.0.50 owner playtest

- Uses the supplied YOU vs THEM artwork with live rosters, portraits, and Add Participant and Roll New on either side.
- Opens the dedicated combat interface after confirmation, with initiative, the active turn and the latest verified roll.
- Displays the original Victory and Withdraw artwork without window chrome and retains the original Death screen.

## 0.0.49 owner playtest

- Adds a pre-fight YOU vs THEM screen. Review and edit either side, then confirm the lineup to roll initiative.

## 0.0.48 owner playtest

- Prepares story-only NPCs for initiative in verified encounters. A saved fight blocked on missing Dexterity can resume through Turn / Retry while keeping the NPC's existing identity.

## 0.0.47 owner playtest

- Uses JSON mode for actionable DM return translation and mapping to address empty combat commands and the mapper's rejected schema. Godot validates proposed commands and map facts.
- Closes the equipment picker before opening the slot dialog.

## 0.0.46 owner playtest

- Simplifies the Adventure return schema after Gemini rejected the first ale turn. The saved turn remains recoverable through Turn / Retry.
- Gives both directions of the translator up to five verbatim player and DM exchanges and a compact set of command and geography references.
- Sends fuller briefings at location arrival and combat entry, with shorter routine Adventure and Combat prompts.

## 0.0.45 owner playtest

- Adds 500 classified portraits from the five original sheets, with local matching and existing custom portrait priority.
- Fits portraits in their displays and lets the compact player frame shorten for wider art.
- Asks the Adventure DM to flag an actual fight, name the participants and pause for the combat handover.

## 0.0.44 owner playtest

- Bounded prior-turn context helps the shared translator resolve current references, including accepted quoted payments.
- An independent Gemini mapper charts the starting region and newly disclosed geography. Godot saves the chart and confirms travel before briefing the Adventure DM on arrival or return.
- Evidence-backed waits advance the clock. Established object interactions, scoped coin transfers and new Guard encounter entry reuse the existing mechanics.

## 0.0.43 owner playtest

- Gameplay Gemini HTTP 404 and server errors trigger up to three resends, ten seconds apart. **Try again** resumes the saved turn if all resends fail.
- Improved the gameplay header, dice controls, equipment and spell-slot insets, inventory captions, and party portrait and name fit.

## 0.0.42 owner playtest

- Shortened the editable Adventure and Combat DM defaults and supplied the selected audience guidance once.
- Removed past conversation from the shared translator requests. Adventure and Combat retain their separate narrator histories.
- Forwarded uncertain and contextual actions, including shoves, to the active DM. Confirmed inventory, spell and resource denials still finish locally.
- Kept the original DM reply when return translation yields no valid operations. Persisted supported map facts and audited uncertain proposals.

## 0.0.41 owner playtest

- Shared Adventure and Combat translation, encounter-only combat history, and Adventure continuation from verified results.
- Copy Chat and Copy Turn Log in the in-game menu alongside the existing Copy Log.
- Approved Game Over, Victory/Recovered Loot and Retreat artwork with the current game data and controls.
- Uploaded default portraits and a local Add Portrait editor with drag, zoom, live preview, and saved crop. Existing custom portraits are retained.

## 0.0.39 corrective alpha

Alpha 0.0.39 is live on godot through publication commit `a79339933b81c8be9e7e7bb97f38cd6c9646b587`. The public updater manifest pins source `34a157f48df66d8c1bf6ad177c88f92906d6f046`. Verified all 410 Git blobs, both served version stamps and the manifest at the updater URL. [Packaging run](https://github.com/mdavis00111-afk/1NFINITY-DnD-Updates/actions/runs/46247384653)

- Adventure and Combat DMs use separate editable guidance and narrative histories. Adventure resumes from verified aftermath after combat.
- DM requests use live location, NPC and written-rule context. Location history refreshes on arrival, return, significant changes and every 15 Adventure requests.
- Godot executes and records typed mechanics across multiple requests, returning verified rolls and effects before final narration. Recovery preserves committed results.
- Automatic NPC turns, contextual travel, and persisted death and recovery share the existing campaign records and updater.

## 0.0.37 Windows playtest

- Read a campaign novel that Gemini writes from the committed adventure in the background.
- Pick up from Where You Left Off, browse the novel by chapter, and export it as Markdown.
- Provide bounded novel excerpts on matching world-subject lookups.

## 0.0.36 Windows playtest

- Persistent SQLite worker, pinned rules and shared settings caches, retained screens and gameplay tabs, and bounded Copy log performance timings.
- The DM export reads confirmed character, inventory, equipment and recent memory from the campaign projection used by the GUI.

## 0.0.35 Windows playtest

- Published the gameplay GUI redesign with a compact Menu, smaller character HUD, expanded conversation, multiline composer, nine information tabs and a pinned party display.
- Packaged source `a5b2b4168779303bdfbbe5f583302e3008b1d855`. Publication commit `ea215398be444a002b8a301d71343c0e16b86a05`. Windows acceptance and the separate latency investigation remain open.

## 0.0.34 Windows playtest

- Present saved DM prose in the open campaign before deferred world work and avoid rebuilding unrelated panels for narration-only updates.
- Reuse confirmed views for journal-only updates. Turn Retry handles a silent transport, an unapplied reply or a failed post-commit readback.
- Include the installed version and latest safe validation details when copying the log.

## 0.0.33 Windows playtest

- Separate Gemini's narration, check and mechanical request forms. Accept literal empty mechanical placeholders alongside otherwise valid prose and send mixed substantive replies to guarded Retry.

## 0.0.32 Windows playtest

- Simplify the Gemini narration response schema, report sanitized transport failures, and recover the original saved input through Retry.
- Reduce duplicate campaign and turn reads. Wrap update notes in a scrollable box.
- Add Copy log in the top-right corner and Esc to return to the main menu while preserving campaign drafts.

## 0.0.22 Windows playtest
- Fixed 70% centered sheet with left portrait roster and bottom-left controls; remove zoom controls.
- Simplified identity fields, lighter surfaces, default sample portrait, pre-roll cards, compact searchable dropdowns and bounded tips.
- AI fills six validated prose-only fields; existing Godot dice and save mechanics unchanged.
- Owner authorized playtest; runtime testing blocked by Windows-only engine in Linux. Existing updater gates retained. See TESTING.md; channel.json pins release source.

## 0.0.21 Windows playtest

This playtest covers the reconstructed creator and character sheet. Linux checks passed. Windows visual fidelity, the production SQLite adapter, upgrade and rollback remain open. The channel manifest records the immutable source commit.

- Reconstruct the four character creation stages and searchable choice dialog. Add a portrait sheet viewer with fit-width, zoom, reset, and two-axis scrolling. Normalize integral scores when resuming a JSON-backed draft so rolled characters can be finalized.
- Archive approved GUI references, document authorized private reference retrieval, and add reproducible Linux smoke checks for creator and sheet behavior.
- Establish ROADMAP.md, CHANGELOG.md and TESTING.md; update PROJECT_BRAIN.md. Documentation only; no game version change.

| Release | Source / manifest | Published scope |
|---|---|---|
| 0.0.20 | 58463c24 / 4270b376 | Automatic SQLite reference batch import; 18 NPC and 8 creature core-stat records. |
| 0.0.19 | 4973fc35 / 82ccea58 | Compact character layouts and local book page search. |
| 0.0.18 | b582b68b / 628ba141 | Full character sheet, creator polish, model discovery and local asset library. |
| 0.0.14 | f394630e / fd98d713 | SQLite character creator, Gemini descriptions, player migration and compressed rules DB. |
| 0.0.13 | 32669ee2 / 9c44f6b8 | Creator header and deferred fullscreen layout correction. |
| 0.0.12 | 38daec36 / aea38458 | Imported background texture fix. |
| 0.0.11 | dc450c6f / c25c3c2f | Four-stage creator, persistent records, rules pane and italic typography. |
| 0.0.10 | 7fbc5421 / cc2c4b66 | Recovery startup and edition-separated reference browser. |
| 0.0.9 | 51764f9b / 6bebd342 | Hall artwork, player navigation, rules lookup and draft sheet. |
| 0.0.8 | c1b9104e / 13c2de0a | Approved specimen bitmap font. |
| 0.0.7 | cb8002b3 / 042748cc | Menu typography and illuminated hover control. |
| 0.0.6 | abf09436 / c40804fe | Painted castle artwork and ornate logo. |
| 0.0.5 | a86c827c / 84617f76 | Menu layout correction. |
| 0.0.4 | f882c823 / 0b34dcb4 | Menu navigation, shared theme and separate screens. |
| 0.0.3 | 011d51c5 / f76c157e | Visual update test; subsequent root updater commits f1e58a61, c10b7905, ef7ecce5 addressed folder locks and active pointer. |
| 0.0.2 | e8f38e60 / f3bfef88 | One-page foundation and updater. |

Only releases visible in the inspected branch history are listed; skipped version numbers are not inferred. For future releases record version, source commit, scope, migrations, known limitations and verification evidence; link TESTING.md. Manifest publication follows complete source commit. Documentation-only changes do not increment version.

## 0.0.23 — Windows playtest
- Character management polish and one-click Random character creation in the normal creator, with bounded retries, Godot dice and validation; no automatic save.
- Campaign manager with six starting scenarios, isolated SQLite campaign records, roster thumbnails, log synopsis, resume and recoverable deletion.
- Three editable maturity profiles, adult confirmation, editable Storyteller brief, validated optional AI-generated opening scene and persistent local NPCs/facts. No gameplay turn controller.
- Scoped RAW/proficiency, stale-write, malformed AI response and profile compatibility fixes. QA SQL-level six-fixture tests passed; Godot/Windows/live API tests still outstanding. Owner-authorized playtest; updater gates retained.

## 0.0.24 — Windows gameplay GUI playtest
- Three-column reference-based gameplay workspace with campaign-local HUD, equipment, inventory, spell/skill displays, committed DM log, scenery, reference shortcuts, manual Godot dice and navigation.
- Campaign creation/resume/settings return and opening request lifecycle, normalized read-only SQL projection, RAW display corrections and structured Gemini opening responses; no turn controller yet.
- New gameplay art and QA corrections; seven independent SQL fixture checks passed twice; five PNGs independently retrieved and hash/CRC checked. Godot/Windows visual and runtime verification pending. Owner-authorized playtest, existing updater preserved; back up user data separately.


### Alpha 0.0.27 packaging
Owner authorized live testing instead of mandatory GitHub gameplay regression. Latest Linux baseline 12/14; semantic corrections unverified; GUI owner-managed. No claim of native or live acceptance. Packaging only.


### Alpha 0.0.29 packaging
Owner authorized live testing instead of mandatory GitHub gameplay regression. Latest Linux baseline 12/14; semantic corrections unverified; GUI owner-managed. No claim of native or live acceptance. Packaging only.


### Alpha 0.0.30 packaging
Owner authorized live testing instead of mandatory GitHub gameplay regression. Latest Linux baseline 12/14; semantic corrections unverified; GUI owner-managed. No claim of native or live acceptance. Packaging only.


### Alpha 0.0.31 packaging
Owner authorized live testing instead of mandatory GitHub gameplay regression. Latest Linux baseline 12/14; semantic corrections unverified; GUI owner-managed. No claim of native or live acceptance. Packaging only.


### Alpha 0.0.32 packaging
Owner authorized live testing instead of mandatory GitHub gameplay regression. Latest Linux baseline 12/14; semantic corrections unverified; GUI owner-managed. No claim of native or live acceptance. Packaging only.


### Alpha 0.0.33 packaging
Owner authorized live testing instead of mandatory GitHub gameplay regression. Latest Linux baseline 12/14; semantic corrections unverified; GUI owner-managed. No claim of native or live acceptance. Packaging only.


### Alpha 0.0.34 packaging
Owner authorized live testing instead of mandatory GitHub gameplay regression. Latest Linux baseline 12/14; semantic corrections unverified; GUI owner-managed. No claim of native or live acceptance. Packaging only.


### Alpha 0.0.35 packaging
Owner authorized live testing instead of mandatory GitHub gameplay regression. Latest Linux baseline 12/14; semantic corrections unverified; GUI owner-managed. No claim of native or live acceptance. Packaging only.

## Historical v0.0.35 candidate notes

Owner authorized publication through the existing alpha packager. Candidate `1945dbb56c4c4b32b2592ec5dd2a072cb198b196` has exactly five game-file modifications versus the live v0.0.34 manifest (three GUI scripts, two test fixtures); no added or removed game paths, 397 total. Static source check: balanced delimiters and strings, no duplicate function names or conflict markers, all literal preload/load dependencies found, fifteen intent/inspection/transcript functions unchanged. The previous full Brain archive retains exact blob 666bdacf7b7780732ea7b557ed7bd777ffe8cb6a. Native syntax parser, Godot runtime, Windows installation and visual acceptance were not run. The packager owns version stamps and final blob verification. Separate performance diagnostics remain unmerged and live godot was unchanged at integration review.


### Alpha 0.0.36 packaging
See TESTING.md for candidate validation. Windows installation and live acceptance remain owner tests.


### Alpha 0.0.37 packaging
See TESTING.md for candidate validation. Windows installation and live acceptance remain owner tests.


### Alpha 0.0.38 packaging
See TESTING.md for candidate validation. Windows installation and live acceptance remain owner tests.
