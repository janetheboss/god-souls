class_name RunState
extends RefCounted
## Run-only data. Discarded at run end except shards (converted to persistent currency).

var weapon_id: String = "sword"
var floor_i: int = 0
var room_i: int = 0
var shards: int = 0
var kills: int = 0
var owned: Dictionary = {}     ## upgrade id -> stacks
var weapon_upgrades: int = 0   ## weapon-specific picks; drives weapon form (0..7)
var plan: Array = []           ## 5 room defs of current floor
var seed: int = 0

func form_index() -> int:
	return clampi(weapon_upgrades, 0, 7)

func can_take(id: String) -> bool:
	return not UpgradesData.get_def(id).is_empty() and (owned.get(id, 0) as int) < UpgradesData.max_stacks(id)

## Applies an upgrade to mods; returns false if illegal (wrong weapon / maxed).
func apply_upgrade(id: String, player: Player) -> bool:
	var d := UpgradesData.get_def(id)
	if d.is_empty() or not can_take(id):
		return false
	if d.weapon != "" and d.weapon != weapon_id:
		return false
	owned[id] = (owned.get(id, 0) as int) + 1
	player.mods.add_all(d.mods as Dictionary)
	if d.weapon != "":
		weapon_upgrades += 1
		player.weapons.form_index = form_index()
	player.apply_mods()
	return true

func shard_total() -> int:
	return shards
