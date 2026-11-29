# Architecture and guardrails

## AUTHORITATIVE GLOBAL GAMEPLAY CONTRACT — OWNER DIRECTIVE
This supersedes all conflicting historical design notes and applies to EVERY gameplay system, not just combat. Do not reinterpret this boundary in later sessions.

1. Original player input goes to the game-side AI, which isolates the required Godot lookup requests. It does not adjudicate.
2. Godot retrieves written rules and authoritative data from SQL, verifies requested possession and availability, rejects confirmed invalid actions before DM dispatch, and attaches only necessary rules and facts to the original input. No inventory dumps or redundant verification by the DM.
3. The AI DM interprets the action, applies the supplied rules, makes contextual gameplay decisions and narrates. Every valid natural-language action goes through the DM; do not create a separate Godot adjudication path.
4. Inbound AI extracts relevant typed Godot commands from DM replies. Godot validates command shape, authority, current state and transaction integrity, performs requested dice rolls, retrieves data and records changes. Return actual results to AI for further adjudication or narration. Never invent or overwrite results. No raw AI SQL or arbitrary code execution.
5. Godot is a lookup, dice, UI and persistence layer, not a game decision-maker. Use reusable operations for inventory, currency, spells, slots, HP, damage, healing, conditions, resources, NPCs, world, quests, movement, time, XP and every other gameplay system. Do not build a separate hardcoded interpretation or effect engine for each spell or item. Existing deterministic arithmetic and integrity checks remain.
6. Godot stores initiative and controls turn sequencing, stopping for player input. AI chooses actions and contextual rulings. Godot tracks XP and applies written level thresholds, presents applicable level-up choices and records selected changes; it does not choose character options or invent XP awards.
7. Preserve existing UI, saves, campaign continuity and updater. Original 2014 5e RAW remains the rules basis. No Python runtime.
8. This is the target architecture, NOT a claim of completed implementation. Existing typed handlers remain until safely replaced. Generic mechanical operations, inbound extraction coverage, remaining literal shortcuts, NPC ownership, eligibility edge cases and turn completion require implementation and verification. Do not claim publication or tests without evidence.

Current verified development base: 64940b00fc2881222d372b731189a0cb4b3c3a6a; published 0.0.38, development 0.0.39. This checkpoint changes documentation only; no runtime or SQL tests executed.


## Binding owner architecture — supersedes all earlier conflicting designs
- Game-side inbound Rules-Check AI reads the original player input and isolates the SQL lookups and eligibility queries Godot must perform. It does not decide the outcome.
- Godot retrieves written 2014 rules and authoritative records, validates requested access, and attaches only relevant results to the original input. Invalid requests are returned to the player before DM dispatch when established.
- DM interprets the original input using the supplied rules and context, makes all gameplay rulings and narrates. Do not send inventory dumps or ask the DM to reverify engine facts.
- Inbound AI translates DM replies into registered typed Godot commands. A structured DM operation envelope may implement this role without an extra provider call; never dispatch raw prose or invent synonym lists. If the DM requires a roll, Godot rolls and returns the verified result; DM uses it to decide and narrate. Repeat as needed without duplicating effects.
- Godot is the SQL librarian, dice service and authoritative record keeper: read, add, remove and update inventory, spells, HP, resources, conditions, world records and XP. It does not select game actions, adjudicate context, choose targets or invent outcomes. Validate identity, availability, bounds, revision and transaction integrity; no arbitrary AI SQL.
- XP awards are AI-directed and recorded by Godot. At a rules-defined level threshold Godot retrieves the applicable progression rules, presents required selections, and records selected changes. No invented choices or automatic narrative decisions.
- Combat uses the same pipeline. Godot maintains opening initiative and tells the DM the active actor; AI chooses NPC actions and adjudicates player actions. Stop for player input. Narration never overrides verified state.
- Prefer reusable typed dice and record operations over per-spell hardcoding. Preserve existing working handlers until equivalent shared operations are validated. Existing limited handlers are not proof of general spell support.
- Current implementation is partial: generic effect execution, multi-step roll/result continuation, NPC ownership, full eligibility and progression integration require verification or implementation. Do not claim completion from prompt changes.

Godot 4.7.2 owns deterministic mechanics, dice, UI and authoritative state. SQLite stores rules and persistent state. Original 2014 D&D 5e RAW supplemented by 2018 Basic Rules. Gemini Rules-Check interprets actions; Gemini Narration narrates verified outcomes only. No Python runtime dependency. Preserve approved GUI, saves, campaigns, settings and portraits. Publish via existing updater; validate syntax, dependencies, SQL and release hashes. Owner performs live Windows acceptance; never claim unexecuted tests passed.
