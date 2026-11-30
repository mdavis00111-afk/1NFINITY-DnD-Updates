# Owner live test for 0.0.51

1. Run the existing launcher and verify v0.0.51. Start a fight with ordinary language and confirm it in YOU vs THEM.
2. Enter a generic attack with a weapon equipped. Try an explicitly unarmed strike on a later turn. Check that Godot settles the attack and advances to the next combatant without End Turn.
3. Check the NPC's narrated move. Its verified roll and any HP change should reach the GUI. In Copy Turn Log, check that the Combat DM sees the original action, the verified result and the associated combatants.
4. Deliberately wait through a turn while still being pursued. Then try to break contact. An established escape should open Withdraw and let the original Adventure DM resume the campaign.

See PROJECT_BRAIN.md, HANDOFF.md and TESTING.md for the release evidence.
