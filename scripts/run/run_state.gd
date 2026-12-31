class_name RunState
extends RefCounted
## Run-only data. Discarded at run end except shards (converted to persistent currency).

var cls: String = "knight"
var level: int = 0             ## rift level: 0 = a normal rift, 1-150 = a keystone rift
var terms: Array = []          ## the demon's terms accepted for this rift (WagerData)
var tier: int = 0              ## how hard a normal rift burns (TierData); 0 in a keystone rift
var falls: int = 0             ## how often he has fallen in this run
var keys: int = 0              ## keystones it has given him
var progress: float = 0.0      ## how full the bar was when he came to this floor
var won: bool = false          ## the guardian is dead: the rift is closed, and what it pays is his
var used: Dictionary = {}      ## floor -> what of its surprises he has used: "demon", "curse", "hoard" (Surprises)
var bet: Dictionary = {}       ## his bet with the demon (BetsData), {}: none
var paid: bool = false         ## the Debtor of this floor has lost something to him: he is here only once
var floor_i: int = 0           ## which floor of the run (0-based)
var shards: int = 0
var _clock2: float = Twin.of(0.0)
var touched: bool = false          ## somebody else has changed it (Referee)
var clock: float = 0.0:            ## seconds spent of a keystone rift's time (RiftData.TIME)
	set(v):
		if not Twin.fits(clock, _clock2): touched = true      # changed since the game last wrote it
		clock = v
		_clock2 = Twin.of(v)
var goal: float = 0.0              ## his class's best time at this level, to be beaten (Ladder); 0: none
var kills: int = 0
var relics: Dictionary = {}    ## slot -> relic id (RelicsData.SLOTS)
var items: Dictionary = {}     ## slot -> the copy he wears there (ItemData)
var cube: Array = []           ## the powers of the altar upon him: legendaries' ids (Cube), the same for the whole run
var seed: int = 0
var deals: Dictionary = RiftData.guess({})      ## what he deals in a second to one foe, as the last elites and the last boss felt it
var _applied: Dictionary = {}  ## the relic + set-bonus stats currently added to the player's mods

func seen() -> Dictionary:
	return RelicsData.with_joker(relics, cube)

## The weapon's form (its art, name and aura) follows the weapon relic.
func form_index() -> int:
	return RelicsData.form_of(relics.get("weapon", "") as String)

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

func _rank(slot: String) -> float:
	return worth(relics[slot] as String, items.get(slot, 0), relics) if relics.has(slot) else -1.0

## How much a thing is worth wearing beside `on`, in one number: what has a power before what has none, a set that is coming together first.
static func worth(id: String, copy: Variant, on: Dictionary) -> float:
	var d := RelicsData.get_def(id)
	if id == RelicsData.JOKER: return 9.0
	var base := 1.0
	if d.set != "": base += RelicsData.set_count(on, d.set as String)
	return base + 0.3 * ItemData.rank_of(copy) + 0.001 * ItemData.luck_of(copy)

## Would he be better off with it? (The bot asks; a player sees both and chooses.)
func wants(id: String, copy: Variant) -> bool:
	if not RelicsData.class_of(id) in ["", cls]: return false
	var sl: String = relics.find_key(id) if relics.values().has(id) else auto_slot(id)
	if sl == "" or spoils(id): return false
	var with := relics.duplicate()
	with[sl] = id
	return not relics.has(sl) or worth(id, copy, with) > _rank(sl)

## Would putting this on by itself break up a set that is coming together? (The bot asks; a player sees both and chooses.)
func spoils(id: String) -> bool:
	var d := RelicsData.get_def(relics.get(auto_slot(id), "") as String)
	return not d.is_empty() and d.set != "" and d.set != RelicsData.get_def(id).set and RelicsData.set_size(d.set as String) > 2

func can_take(id: String) -> bool:
	var d := RelicsData.get_def(id)
	return not d.is_empty() and RelicsData.class_of(id) in ["", cls] and not relics.values().has(id)

## Puts a relic in a slot (replacing what was there) and re-applies all relic and set stats. `copy`: this copy of it (ItemData;
## a bare number is a plain copy, null just the relic). Worn already, the copy is swapped where it sits. False if illegal.
func equip(id: String, player: Player, slot: String = "", copy: Variant = null) -> bool:
	if relics.values().has(id):      # one of a kind: worn once
		if copy == null:
			return false
		items[relics.find_key(id)] = ItemData.of(copy, id)
		refresh(player)
		return true
	if not can_take(id):
		return false
	if slot == "":
		slot = auto_slot(id)
	if not slots_for(id).has(slot):
		return false
	relics[slot] = id
	items[slot] = ItemData.of(copy, id)
	refresh(player)
	return true

func swap_hands(player: Player) -> void:
	for on in [relics, items]: Chest.hands(on)
	refresh(player)

func take_off(slot: String, player: Player) -> void:
	relics.erase(slot)
	items.erase(slot)
	refresh(player)

## All the stats these things give: each its own, and what the sets among them add. altar: the powers that go with him.
static func stats_of(on: Dictionary, of: Dictionary, altar: Array) -> Dictionary:
	var out := RelicsData.set_mods(RelicsData.with_joker(on, altar))
	var rise := RelicsData.rise(on, of, altar)
	if rise > 0.0: out["rise"] = rise
	for s in on:
		var m := ItemData.total(on[s] as String, of.get(s, 0))
		for k in m: out[k] = (out.get(k, 0.0) as float) + (m[k] as float)
	return out

## What he is, in three numbers: how hard his spells strike, how much he withstands, how well he heals.
static func numbers(m: Modifiers) -> Array:
	return [(1.0 + m.total("damage")) * (1.0 + m.total("might")) * (1.0 + m.total("attack_speed") * 0.5) * (1.0 + m.total("crit") * (1.0 + m.total("crit_dmg"))) * (1.0 + m.total("skill_dmg")),
		(1.0 + m.total("max_health")) / m.through(),
		(1.0 + m.total("heal_recv")) * (1.0 + 10.0 * m.total("lifesteal") + 0.3 * m.total("potion_heal") + 0.3 * m.total("potion_cd"))]

## What would change in those three with this on, as shares ("" where it would go, else that slot). He puts nothing on for it: it is worked out on a copy of his
## stats. Stats only: what a legendary or a set does beyond them, its card says. [] with nobody there to compare with.
var hero: Player = null
func would(copy: Dictionary, slot: String = "") -> Array:
	var id: String = copy.id
	if not is_instance_valid(hero) or not RelicsData.class_of(id) in ["", cls]: return []
	if slot == "": slot = relics.find_key(id) if relics.values().has(id) else auto_slot(id)
	if slot == "": return []
	var on := relics.merged({slot: id}, true)
	var of := items.merged({slot: copy}, true)
	var m := hero.mods.copy()
	m.set_layer("relics", stats_of(on, of, cube))
	var much := dream(on, of)
	m.set_layer("legend_a_morpheus/0", {"might": much} if much > 0.0 else {})
	var now := numbers(hero.mods)
	var then := numbers(m)
	return range(3).map(func(i: int) -> float: return (then[i] as float) / (now[i] as float) - 1.0)

func refresh(player: Player) -> void:
	hero = player
	_applied = stats_of(relics, items, cube)
	player.mods.set_layer("relics", _applied)
	player.weapons.form_index = form_index()
	var held := RelicsData.get_def(relics.get("weapon", "") as String)
	var arm: String = held.weapon if not held.is_empty() else ClassData.get_def(cls).arm
	if player.weapons.weapon_id != arm: player.weapons.hold(arm)
	var powers := LegendData.worn(seen())
	for id in cube:      # the same names as if it were worn: worn as well, it works once
		for i in LegendData.of_item(id).size(): powers["%s/%d" % [id, i]] = LegendData.of_item(id)[i]
	for k in powers:
		if not powers[k].has("dream"): continue
		var much := dream()
		powers[k] = {"dream": powers[k].dream, "now": much, "mods": {"might": much}}
	player.legend.wear(powers)
	var life := player.health.current   # changing clothes heals nobody (a hero at full stays at full)
	var whole := life >= player.health.max_health
	player.apply_mods()
	player.health.current = player.health.max_health if whole else minf(life, player.health.max_health)
	player.health.changed.emit(player.health.current, player.health.max_health)
	player.relics = seen().duplicate()
	player._dress()

## What the Dream of Morpheus is worth, worn or at the altar: each thing he wears, by its rank, pieces of sets as well; nothing while any set gives him anything.
func dream(on: Dictionary = relics, of: Dictionary = items) -> float:
	if not cube.has("a_morpheus") and not on.values().has("a_morpheus"): return 0.0
	var all := RelicsData.with_joker(on, cube)
	if RelicsData.SETS.keys().any(func(sid: String) -> bool: return RelicsData.set_count(all, sid) >= 2): return 0.0
	var each: Array = LegendData.of_item("a_morpheus")[0].dream
	return on.keys().reduce(func(a: float, sl: String) -> float: return a + (each[ItemData.rank_of(of.get(sl, 0))] as float), 0.0)

func shard_total() -> int:
	return shards
