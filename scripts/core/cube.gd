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
