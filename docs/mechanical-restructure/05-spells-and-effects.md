# M05 — Spells, conditions, duration and concentration

**Depends on** M03. **Approval** per family. **Workstream** shared rules runtime and reviewed spell/condition data.

## Build sequence

1. Inventory spells by requirement family and known source gaps. Start with casting access, timing, rituals, scaling and slot/material components, then attack spells, save effects, conditions, ongoing/concentration spells and more complex triggers. Move the current focused healing slice through the common executor while keeping its verified existing coverage.
2. Implement reusable selection, expression, attack and saving throw operations. Support typed caster/target stats, saving-throw DC, cover or advantage inputs, result-driven branches (including reduced damage), per-target results and deterministic immunity/resistance/vulnerability ordering. Verify upcasting and cantrip scaling separately. Track modifiers from effects rather than accepting a provider's computed amount.
3. Specify condition application/expiry, repeat saves, concentration transitions, damage-triggered checks, limitations, conflicts, stacks and cleanup. Define authoritative turn/round/time boundaries in and outside combat. Persist exact instance, source and target identities and apply expiry once. Plan for leave-encounter, rest and interrupted actions.
4. Implement shared decision continuations for player checks, saves, eligible reactions and other required choices. Confirm acting/choosing actor and trigger window, record remaining effects and action budget, preserve settled outcomes across restart and resume exactly once. Supply these contracts to M07.
5. Author reviewed spell and condition batches using those primitives. Keep evidence and open gaps for ranges, AoE, contextual limitations, materials, summons, persistent objects and special feature interactions. Route source-backed missing decisions openly. Stop on missing RAW or required unavailable facts instead of translating prose into arbitrary writes.

## Deliverables and gate

Versioned record batches, shared clock/effect and decision contracts, migration state if needed and checks for hit/miss, partial saves, concentration loss/replacement, end of initiative, unavailable resources and resume after restart. Catalogue rows advertised as executable require their applicable conditions and costs. Report environment and scope of native/provider verification.
