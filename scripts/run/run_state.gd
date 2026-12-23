class_name RunState
extends RefCounted
## Run-only data. Discarded at run end except shards (converted to persistent currency).

var weapon_id: String = "sword"
var level: int = 0             ## rift level: 0 = the normal dungeon, 1-150 = enhanced
var floor_i: int = 0           ## which floor of the run (0-based)
var shards: int = 0
var kills: int = 0
var relics: Dictionary = {}    ## slot -> relic id (RelicsData.SLOTS)
var levels: Dictionary = {}    ## relic id -> its item level
var seed: int = 0
var _applied: Dictionary = {}  ## the relic + set-bonus stats currently added to the player's mods

## The weapon's form (its art, name and aura) follows the rarity of the weapon relic.
func form_index() -> int:
	return RelicsData.FORM_OF.get(RelicsData.get_def(relics.get("weapon", "")).get("rarity", ""), 0) as int

## Slots this relic could go in, empty ones first (rings and arms have two).
func slots_for(id: String) -> Array[String]:
	var d := RelicsData.get_def(id)
	if d.is_empty():
		return []
	var out := RelicsData.slots_for(d.kind as String)
	out.sort_custom(func(a: String, b: String) -> bool: return not relics.has(a) and relics.has(b))
	return out

## The slot a pick goes to when nobody chooses: an empty one, else the one holding the weaker relic.
func auto_slot(id: String) -> String:
	var ss := slots_for(id)
	if ss.is_empty():
		return ""
	var best := ss[0]
	for s in ss:
		if not relics.has(s):
			return s
		if _rank(s) < _rank(best):
			best = s
	return best

func _rank(slot: String) -> int:
	return RelicsData.RARITY_RANK.get(RelicsData.get_def(relics.get(slot, "")).get("rarity", ""), -1) as int

func can_take(id: String) -> bool:
	var d := RelicsData.get_def(id)
	return not d.is_empty() and (d.weapon == "" or d.weapon == weapon_id) and not relics.values().has(id)

## Found again: worth taking only when its level beats the one worn.
func improves(id: String, lvl: int) -> bool:
	return relics.values().has(id) and lvl > int(levels.get(id, 0))

## Puts a relic in a slot (replacing what was there) and re-applies all relic and set stats. False if illegal.
func equip(id: String, player: Player, slot: String = "", lvl: int = 0) -> bool:
	if improves(id, lvl):
		levels[id] = lvl
		refresh(player)
		return true
	if not can_take(id):
		return false
	if slot == "":
		slot = auto_slot(id)
	if not slots_for(id).has(slot):
		return false
	relics[slot] = id
	levels[id] = lvl
	refresh(player)
	return true

func refresh(player: Player) -> void:
	for k in _applied:
		player.mods.add(k, -(_applied[k] as float))
	_applied = RelicsData.set_mods(relics)
	for s in relics:
		var m := RiftData.item_mods(relics[s] as String, int(levels.get(relics[s], 0)))
		for k in m:
			_applied[k] = (_applied.get(k, 0.0) as float) + (m[k] as float)
	player.mods.add_all(_applied)
	player.weapons.form_index = form_index()
	player.apply_mods()
	player.relics = relics.duplicate()

func shard_total() -> int:
	return shards
