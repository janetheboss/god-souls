class_name Cube
extends RefCounted
## The Altar of Powers. The power of a legendary (LegendData.ITEMS), unlocked there for good with shards, is his without the item: any three at a
## time, of whatever sort: three weapons, three jewels, one of each. Chosen in the lobby, they hold for the whole run and cannot be changed in it.
## In the save: "cube": {"own": {item id: 1}, "on": {class: {place: item id}}}.

const COST := 400
const PLACES: Array[String] = ["1", "2", "3"]
## What sort of thing a power is of: to find it by.
const SORTS: Dictionary = {"weapon": ["Weapon", ["weapon"]], "armor": ["Armour", ["head", "shoulders", "torso", "arm", "pants", "legs"]], "jewel": ["Jewel", ["ring", "amulet"]]}

static func sort_of(id: String) -> String:
	var kind := (RelicsData.get_def(id).kind as String).trim_suffix("_l").trim_suffix("_r")
	return SORTS.keys().filter(func(p: String) -> bool: return kind in SORTS[p][1])[0]

## Legendaries only: a set's power is in wearing it.
static func may(id: String) -> bool:
	return not RelicsData.get_def(id).is_empty() and RelicsData.get_def(id).set == "" and not LegendData.of_item(id).is_empty()

## Every power this class could unlock.
static func all_for(cls: String) -> Array:
	return RelicsData.all().keys().filter(func(id: String) -> bool: return may(id) and RelicsData.class_of(id) in ["", cls])

static func has(save: Dictionary, id: String) -> bool:
	return (save.cube.own as Dictionary).has(id)

static func on(save: Dictionary, cls: String) -> Dictionary:
	return (save.cube.on as Dictionary).get(cls, {}) as Dictionary

## Pays for a power. It is chosen at once if a place is free.
static func unlock(save: Dictionary, cls: String, id: String, place: String = "") -> bool:
	if not may(id) or has(save, id) or (save.shards as int) < COST: return false
	save.shards = (save.shards as int) - COST
	save.cube.own[id] = 1
	choose(save, cls, id, place)
	return true

## Lays an unlocked power in the first free place; one that lies there already is put back. False if nothing came of it: all three are taken, and which of them goes he must say.
## place: that very one, whatever lies there; if it lies in another already, the two change places.
static func choose(save: Dictionary, cls: String, id: String, place: String = "") -> bool:
	if not has(save, id) or not RelicsData.class_of(id) in ["", cls]: return false
	if not (save.cube.on as Dictionary).has(cls): save.cube.on[cls] = {}
	var mine: Dictionary = save.cube.on[cls]
	var free := PLACES.filter(func(p: String) -> bool: return not mine.has(p))
	var was: String = mine.find_key(id) if mine.values().has(id) else ""
	if place in PLACES and was != place:
		if was != "" and mine.has(place): mine[was] = mine[place]
		elif was != "": mine.erase(was)
		mine[place] = id
	elif was != "": mine.erase(was)
	elif free.is_empty(): return false
	else: mine[free[0]] = id
	return true

## The same powers, whichever lies where?
static func same(a: Dictionary, b: Dictionary) -> bool: return a.size() == b.size() and a.values().all(func(id: String) -> bool: return b.values().has(id))

# --- transmuting ---------------------------------------------------------------------------------------------------
## What else the altar does: a thing is laid in and paid for, and another comes out. price: shards, times the bonus of the deepest rift he has closed, for ancient and primal ones come out as often as there; more than what may come
## out is worth broken down, on the average, so that nobody can live on it (tests/test_chest.gd).
const RECIPES: Dictionary = {
	"reforge": {"name": "Reforge", "price": 60, "takes": "a legendary or a piece of a set", "say": "Made anew, as if it had just fallen: other stats, other luck, and it may come out ancient or primal. It stays where it is worn."},
	"other": {"name": "Another of its kind", "price": 45, "takes": "a legendary", "say": "A legendary becomes another legendary of the same kind, for the class you have chosen: one you do not have yet, as long as there is one."},
	"another": {"name": "Another piece of its set", "price": 45, "takes": "a piece of a set", "say": "A piece of a set becomes another piece of the same set: one you do not have yet, as long as there is one."}}

static func price(recipe: String, level: int) -> int:
	return roundi((RECIPES[recipe].price as int) * RiftData.shard_mult(level))

## held: what is worn or part of a build (Chest.kept). That would be gone: it can only be reforged.
static func takes(recipe: String, it: Dictionary, held: Dictionary) -> bool:
	var d := RelicsData.get_def(it.id as String)
	match recipe:
		"reforge": return true
		"other": return d.set == "" and not held.has(it.uid)
		"another": return d.set != "" and not held.has(it.uid)
	return false

## What may come out: ids.
static func out_of(save: Dictionary, recipe: String, it: Dictionary, cls: String) -> Array:
	var d := RelicsData.get_def(it.id as String)
	if recipe == "reforge": return [it.id]
	var rest: Array = RelicsData.pieces(d.set as String)
	if recipe == "other":
		var bare := func(kind: String) -> String: return kind.trim_suffix("_l").trim_suffix("_r")
		rest = RelicsData.pool(cls).filter(func(id: String) -> bool: return RelicsData.get_def(id).set == "" and bare.call(RelicsData.get_def(id).kind) == bare.call(d.kind))
	rest = rest.filter(func(id: String) -> bool: return id != it.id)
	var had := Chest.ids(save)
	var missing := rest.filter(func(id: String) -> bool: return not had.has(id))
	return missing if not missing.is_empty() else rest

## Paid and done. The uid of what came out, "" if it could not be.
static func transmute(save: Dictionary, recipe: String, uid: String, cls: String, rng: RandomNumberGenerator) -> String:
	var it := Chest.get_item(save, uid)
	var level := WagerData.blind_level(save)
	if it.is_empty() or not takes(recipe, it, Chest.kept(save)) or (save.shards as int) < price(recipe, level): return ""
	save.shards = (save.shards as int) - price(recipe, level)
	var from := out_of(save, recipe, it, cls)
	var fresh := ItemData.roll(rng, from[rng.randi() % from.size()] as String, 0, ItemData.rank_roll(rng, level))
	if recipe != "reforge":
		(save.items as Dictionary).erase(uid)
		return Chest.put(save, fresh)
	for k in it.keys(): if k != "uid": it.erase(k)      # the same thing still: he wears it, and his builds know it, by its uid
	it.merge(fresh)
	return uid

## Out of a save, whatever stands in it.
static func clean(raw: Variant) -> Dictionary:
	var out := {"own": {}, "on": {}}
	if not raw is Dictionary: return out
	if raw.get("own") is Dictionary: for id in raw.own: if may(str(id)): out.own[str(id)] = 1
	if raw.get("on") is Dictionary:
		for cls in raw.on: if ClassData.CLASSES.has(cls): out.on[cls] = clean_on(out, cls as String, raw.on[cls])
	return out

static func clean_on(cube: Dictionary, cls: String, raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary: return out
	var fine := func(id: String) -> bool: return (cube.own as Dictionary).has(id) and RelicsData.class_of(id) in ["", cls] and not out.values().has(id)
	for p in PLACES: if raw.has(p) and fine.call(str(raw[p])): out[p] = str(raw[p])
	for p in SORTS:      # from when each sort had a place of its own
		var free := PLACES.filter(func(q: String) -> bool: return not out.has(q))
		if raw.has(p) and fine.call(str(raw[p])) and not free.is_empty(): out[free[0]] = str(raw[p])
	return out
