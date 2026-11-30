# M04 step 1 — working route inventory

Source baseline: verified M03 `2d97922ff358975f6b3c0c73b089d75f98c73e2f`. Inventory of the five route families required by M04 step 1. Signatures are extracted from source, not runtime test evidence.

## game/persistence/item_catalog.gd

```gdscript
static func weight_state(raw: Variant) -> AttributeState:
func official(category: String,id: String) -> Dictionary:
func official_definition(id: String,category: String = "equipment") -> Dictionary:
func physical_options_valid(options: Variant) -> bool:
func custom_physical_state(data: Dictionary) -> AttributeState:
func physical_options(definition: Dictionary) -> Array:
func exact_official_name(name: String) -> Dictionary:
```

## game/persistence/equipment_store.gd

```gdscript
func reconcile_legacy_slots(id: String,request: Dictionary,local_review: bool = false) -> Dictionary:
func record_party_membership(id: String,request: Dictionary,local_review: bool = false) -> Dictionary:
```

Legacy slot reconciliation records exact hand and grip metadata for already-equipped items. Active assignment is routed through the noncombat store's guarded equipment operation. Party membership is independent of equipment assignment.

## game/persistence/noncombat_store.gd

```gdscript
func weight(pack: Dictionary, actor: Dictionary) -> Variant:
func official(def: Dictionary) -> bool:
func assigned(pack: Dictionary,iid: String) -> bool:
func gear_stats(pack: Dictionary,actor: Dictionary) -> Dictionary:
func same_gear(stats: Dictionary,actor: Dictionary) -> bool:
func apply_gear(actor: Dictionary,stats: Dictionary) -> void:
func equipment_action(id: String,req: Dictionary,clearance: Dictionary) -> Dictionary:
func healing_dice(count: int,sides: int,modifier: int) -> Dictionary:
func roll_actor_d20(id: String, request: Dictionary) -> Dictionary:
```

## game/persistence/gameplay_session.gd

```gdscript
func roll_requested_dice(id: String,request: Dictionary) -> Dictionary:
func _encounter_save(ctx: Dictionary,current: Dictionary,e: Dictionary,message: String) -> Dictionary:
func combat_proficiency(actor: Dictionary, stored_sheet: Variant) -> int:
func encounter_attack(id: String,request: Dictionary) -> Dictionary:
func encounter_resolved_attack(id: String,request: Dictionary,spec: Dictionary) -> Dictionary:
func _apply_encounter_attack(ctx: Dictionary,args: Dictionary,spec: Dictionary,visibility: String,weapon: String="") -> Dictionary:
```

## game/turns/raw_mechanics.gd

```gdscript
static func modifier_for(actor: Dictionary, kind: String, ability: String, skill: Variant, cat) -> Dictionary:
static func roll_context(actor: Dictionary, kind: String, ability: String, advantage: bool, disadvantage: bool) -> Dictionary:
static func roll_receipt(kind: String, mode: String, modifier: int, dc: int) -> Dictionary:
static func roll_valid(roll: Variant, kind: String, mode: String, modifier: int, dc: int) -> bool:
```
