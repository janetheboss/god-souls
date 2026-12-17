class_name ArmorData
extends RefCounted
## Armor: 3 slots x 4 tiers (Common..Legendary). Bought in the Wager Tree's Armor tab, one piece equipped per slot.
## Effects are plain Modifiers stats; `armor` is a damage-reduction fraction applied in Player.hurt.

const SLOTS: Array[String] = ["helm", "chest", "boots"]
const COST: Array[int] = [60, 150, 320, 640]
const PIECES: Dictionary = {
	"helm": [["Rusted Helm", {"max_health": 0.05}], ["Warden's Helm", {"max_health": 0.08}], ["Stormforged Crown", {"max_health": 0.12}], ["Visage of the Demon King", {"max_health": 0.18}]],
	"chest": [["Ashen Cuirass", {"armor": 0.04}], ["Warden's Plate", {"armor": 0.07}], ["Stormforged Mail", {"armor": 0.10}], ["Demon King's Aegis", {"armor": 0.15}]],
	"boots": [["Worn Greaves", {"move_speed": 0.02, "dash_cd": 0.03}], ["Warden's Greaves", {"move_speed": 0.03, "dash_cd": 0.05}], ["Stormforged Treads", {"move_speed": 0.04, "dash_cd": 0.07}], ["Demon King's Stride", {"move_speed": 0.06, "dash_cd": 0.10}]],
}

static func piece_id(slot: String, tier: int) -> String:
	return "%s_%d" % [slot, tier]

static func is_piece(id: String) -> bool:
	var p := id.split("_")
	return p.size() == 2 and PIECES.has(p[0]) and p[1].is_valid_int() and int(p[1]) >= 0 and int(p[1]) < 4

static func slot_of(id: String) -> String:
	return id.split("_")[0]

static func tier_of(id: String) -> int:
	return int(id.split("_")[1])

static func mods_of(id: String) -> Dictionary:
	return ((PIECES[slot_of(id)] as Array)[tier_of(id)] as Array)[1] as Dictionary

static func name_of(id: String) -> String:
	return ((PIECES[slot_of(id)] as Array)[tier_of(id)] as Array)[0] as String

## equipped: {slot: piece id}. Returns {slot: tier} for drawing.
static func gear_tiers(equipped: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for s in equipped:
		if is_piece(equipped[s] as String):
			out[s] = tier_of(equipped[s] as String)
	return out

static func total_mods(equipped: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for s in equipped:
		if is_piece(equipped[s] as String):
			var m := mods_of(equipped[s] as String)
			for k in m:
				out[k] = (out.get(k, 0.0) as float) + (m[k] as float)
	return out
