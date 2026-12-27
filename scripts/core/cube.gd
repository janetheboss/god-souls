class_name Cube
extends RefCounted
## The Altar of Powers. The power of a legendary (LegendData.ITEMS), unlocked there for good with shards, is his without the item: three at a
## time, one of a weapon, one of a piece of armour, one of a jewel. Chosen in the lobby, they hold for the whole run and cannot be changed in it.
## In the save: "cube": {"own": {item id: 1}, "on": {class: {place: item id}}}.

const COST := 400
const PLACES: Dictionary = {"weapon": ["Weapon", ["weapon"]], "armor": ["Armour", ["head", "shoulders", "torso", "arm", "pants", "legs"]], "jewel": ["Jewel", ["ring", "amulet"]]}

static func place_of(id: String) -> String:
	var kind := (RelicsData.get_def(id).kind as String).trim_suffix("_l").trim_suffix("_r")
	return PLACES.keys().filter(func(p: String) -> bool: return kind in PLACES[p][1])[0]

## Legendaries only: a set's power is in wearing it.
static func may(id: String) -> bool:
	return RelicsData.great(id) and RelicsData.get_def(id).set == "" and not LegendData.of_item(id).is_empty()

## Every power this class could unlock.
static func all_for(cls: String) -> Array:
	return RelicsData.all().keys().filter(func(id: String) -> bool: return may(id) and RelicsData.class_of(id) in ["", cls])

static func has(save: Dictionary, id: String) -> bool:
	return (save.cube.own as Dictionary).has(id)

static func on(save: Dictionary, cls: String) -> Dictionary:
	return (save.cube.on as Dictionary).get(cls, {}) as Dictionary

## Pays for a power. It is chosen at once if its place is free.
static func unlock(save: Dictionary, cls: String, id: String) -> bool:
	if not may(id) or has(save, id) or (save.shards as int) < COST: return false
	save.shards = (save.shards as int) - COST
	save.cube.own[id] = 1
	if not on(save, cls).has(place_of(id)): choose(save, cls, id)
	return true

## Lays an unlocked power in its place; the one that lies there is put back.
static func choose(save: Dictionary, cls: String, id: String) -> void:
	if not has(save, id) or not RelicsData.class_of(id) in ["", cls]: return
	if not (save.cube.on as Dictionary).has(cls): save.cube.on[cls] = {}
	var mine: Dictionary = save.cube.on[cls]
	if mine.get(place_of(id), "") == id: mine.erase(place_of(id))
	else: mine[place_of(id)] = id

# --- transmuting ---------------------------------------------------------------------------------------------------
## What else the altar does: a thing is laid in and paid for, and another comes out. price: shards, times the bonus of the thing's level; more than what may come
## out is worth broken down, on the average, so that nobody can live on it (tests/test_chest.gd).
const RECIPES: Dictionary = {
	"reforge": {"name": "Reforge", "price": 60, "takes": "a legendary or a piece of a set", "say": "Made anew, as if it had just fallen: other stats, other luck, and it may come out ancient or primal. It stays where it is worn."},
	"raise": {"name": "Raise to a legendary", "price": 45, "takes": "an epic thing", "say": "An epic thing becomes a legendary or a piece of a set of the same kind, for the class you have chosen."},
	"another": {"name": "Another piece of its set", "price": 45, "takes": "a piece of a set", "say": "A piece of a set becomes another piece of the same set: one you do not have yet, as long as there is one."}}

static func price(recipe: String, it: Dictionary) -> int:
	return roundi((RECIPES[recipe].price as int) * RiftData.shard_mult(ItemData.level(it)))

## held: what is worn or part of a build (Chest.kept). That would be gone: it can only be reforged.
static func takes(recipe: String, it: Dictionary, held: Dictionary) -> bool:
	var d := RelicsData.get_def(it.id as String)
	match recipe:
		"reforge": return RelicsData.great(it.id as String)
		"raise": return d.rarity == "epic" and not held.has(it.uid)
		"another": return d.set != "" and not held.has(it.uid)
	return false

## What may come out: ids.
static func out_of(save: Dictionary, recipe: String, it: Dictionary, cls: String) -> Array:
	var d := RelicsData.get_def(it.id as String)
	if recipe == "raise":
		var bare := func(kind: String) -> String: return kind.trim_suffix("_l").trim_suffix("_r")
		var whose := RelicsData.class_of(it.id as String)
		var like := RelicsData.pool(whose if whose != "" else cls).filter(func(id: String) -> bool: return bare.call(RelicsData.get_def(id).kind) == bare.call(d.kind))
		var same := like.filter(func(id: String) -> bool: return RelicsData.get_def(id).weapon == d.weapon)
		return same if not same.is_empty() else like
	if recipe == "another":
		var had := Chest.ids(save)
		var rest := RelicsData.pieces(d.set as String).filter(func(id: String) -> bool: return id != it.id)
		var missing := rest.filter(func(id: String) -> bool: return not had.has(id))
		return missing if not missing.is_empty() else rest
	return [it.id]

## Paid and done. The uid of what came out, "" if it could not be.
static func transmute(save: Dictionary, recipe: String, uid: String, cls: String, rng: RandomNumberGenerator) -> String:
	var it := Chest.get_item(save, uid)
	if it.is_empty() or not takes(recipe, it, Chest.kept(save)) or (save.shards as int) < price(recipe, it): return ""
	save.shards = (save.shards as int) - price(recipe, it)
	var from := out_of(save, recipe, it, cls)
	var level := ItemData.level(it)
	var fresh := ItemData.roll(rng, from[rng.randi() % from.size()] as String, level, 0, ItemData.rank_roll(rng, level))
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
	if raw is Dictionary:
		for p in raw: if (cube.own as Dictionary).has(str(raw[p])) and place_of(str(raw[p])) == str(p) and RelicsData.class_of(str(raw[p])) in ["", cls]: out[str(p)] = str(raw[p])
	return out
