# M01 shared translator command contract

## Catalogue row

Keep the single shared translator and SQLite catalogue. The proposed row key is `(catalogue_revision, scope, command_id)`. Scope distinguishes applicable player/DM and Adventure/Combat projections. Godot's typed registry remains the execution allowlist. M07 converts rows and verifies projection compatibility. M02 may validate the format in isolation.

| Part | Fields | Authority |
| --- | --- | --- |
| A — Command | Registered ID, operation or lookup mode, callable scopes, ordered typed arguments and response field binding | Godot registry and SQLite projection. Godot binds trusted fields such as source event, sequence identity and generation key after translation. |
| B — Additional requirements | Required argument, allowed input sources, precedence, completion rule when missing | Current message first. Current references or recent verbatim conversation resolve exact agreements, actors, items and earlier mentions. Missing required facts yield no executable command for that action. |
| C — Special interpretation rules | Named rule and concise scoped instruction, optional input prerequisites | For interpretation only. Reject non-current intent, avoid already settled operations, honor exact offers, distinguish a proposed move from completed narration and exclude invented results. |

A normal projected group preserves the order of applicable commands. Lookups identify subjects only. Execute only command and argument shapes accepted by the local source-specific adapter. Use prior settled command IDs and actor/scene scope to bind references and prevent duplicates. World/story proposals and contextual rulings use registered ingress. No mechanical deltas or internally prepared plans from either AI.

## One provider request, three steps

1. Standing role instruction. Read the supplied commands and current 5e source. Identify useful commands, fill each command's requirements from permitted sources, apply its special interpretation rules and return the completed typed response.
2. Data follows in this order: applicable SQL command catalogue and response format, live reference IDs and source/encounter scope, committed results for deduplication, up to five previous player and five previous DM messages with original text and chronological order, then the current source text and direction. For inbound, the current player's message may be in recent history if it precedes the DM reply. Include it once. The latest five per speaker are the objective when available.
3. Perform identification, required-field completion and exceptional-rule review in the same request. Earlier messages resolve references. Emit no commands for a no-op. Where schema supports a missing-field marker, it carries the missing input only. Godot decides whether it is needed for mechanical execution or ordinary narration. Preserve substantive refusal lines in existing chat projection and keep trace detail available separately.

Use durable, scoped player/DM events. Count actual player and actual DM messages only. Current source text is separate. A player message that ended locally may still be useful context and should count once durable and within the projection. A local response formatted as DM for the GUI is not actual DM history. M07 must audit sources that store these outside currently linked narration, opening/aftermath semantics and restart. Avoid debug text, cross-encounter leakage and generated synopsis. If budget makes full context impossible, trim oldest history first and record omitted entries in diagnostics. Preserve source text and mandatory command data.

## Currency example

A is the registered `currency_transfer` with `from_actor_id`, `to_actor_id` and exact integer counts for `cp/sp/ep/gp/pp`. B requires payer and recipient from validated current references, with exact amount and denomination from the current words or an applicable standing quote in recent conversation. C requires current agreement, excludes price inquiries and proposed transactions, and omits transfers already committed. Adventure inbound may recognize a novel DM award allowed by Godot policy. It may never independently authorize a player debit.

For a quote of 3 cp, a later “I pay him” can return the exact current player-authorized transfer if the source resolves the correct seller and quote. Godot verifies the authorization, scope and purse before payment. With 10 gp only, the existing intended post-payment purse is 9 gp, 9 sp and 7 cp. A DM acknowledgement cannot repeat the debit. See [fixtures](verification.md).
