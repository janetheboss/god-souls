class_name Chest
extends RefCounted
## Everything he owns, and what he makes of it, all in the save: "items": uid -> ItemData copy; "worn": class -> {slot: uid}, what each class
## goes down in; "builds": the wardrobe, [{"name", "class", "worn": {slot: uid}, "cube": {place: power}, "bar": [four spells], "pick": {spell: enhancement}}].
## An item is in one place only, the chest; classes and builds point at it, so one ring may serve them all.

const ROOM := 2000                ## past this many, plain things turn to shards as they are found (great ones always fit)
const BUILDS := 40
const NAME_LEN := 28

## What he has at least one of: id -> true.
static func ids(save: Dictionary) -> Dictionary:
	var out := {}
	for it in (save.items as Dictionary).values(): out[it.id] = true
	return out

static func full(save: Dictionary) -> bool:
	return (save.items as Dictionary).size() >= ROOM

## Puts an item in. Its uid, a name nothing else in the chest has.
static func put(save: Dictionary, it: Dictionary) -> String:
	var n := int(save.get("next", 1))
	while (save.items as Dictionary).has(str(n)): n += 1
	save["next"] = n + 1
	it["uid"] = str(n)
	(save.items as Dictionary)[str(n)] = it
	return str(n)

static func get_item(save: Dictionary, uid: Variant) -> Dictionary:
	return (save.items as Dictionary).get(str(uid), {}) as Dictionary

static func worn(save: Dictionary, cls: String) -> Dictionary:
	return (save.worn as Dictionary).get(cls, {}) as Dictionary

## All of it at once, as in a run, with the altar's powers.
static func state(save: Dictionary, cls: String) -> RunState:
	var rs := RunState.new()
	rs.cls = cls
	for sl in worn(save, cls):
		var it := get_item(save, worn(save, cls)[sl])
		if it.is_empty(): continue
		rs.relics[sl] = it.id
		rs.items[sl] = it
	rs.cube = Cube.on(save, cls).values()
	return rs

## Can this class wear it there? on: what it wears already ({slot: uid}). Of a thing with a name one is enough.
static func fits(save: Dictionary, cls: String, uid: String, slot: String, on: Dictionary) -> bool:
	var it := get_item(save, uid)
	if it.is_empty() or not RelicsData.class_of(it.id as String) in ["", cls] or not RelicsData.slots_for(RelicsData.get_def(it.id as String).kind as String).has(slot): return false
	return on.keys().all(func(sl: String) -> bool: return sl == slot or on[sl] != uid and (not RelicsData.great(it.id as String) or get_item(save, on[sl]).get("id", "") != it.id))

## The free place for it, else "" (all are taken: he must say which).
static func free_slot(save: Dictionary, cls: String, uid: String) -> String:
	var on := worn(save, cls)
	for sl in RelicsData.slots_for(RelicsData.get_def(get_item(save, uid).id as String).kind as String):
		if not on.has(sl) and fits(save, cls, uid, sl, on): return sl
	return ""

## The places it could go for something that is there now.
static func taken_slots(save: Dictionary, cls: String, uid: String) -> Array:
	return RelicsData.slots_for(RelicsData.get_def(get_item(save, uid).id as String).kind as String).filter(func(sl: String) -> bool: return worn(save, cls).has(sl) and fits(save, cls, uid, sl, worn(save, cls)))

static func wear(save: Dictionary, cls: String, uid: String, slot: String) -> bool:
	if not fits(save, cls, uid, slot, worn(save, cls)): return false
	if not (save.worn as Dictionary).has(cls): save.worn[cls] = {}
	save.worn[cls][slot] = uid
	return true

static func take_off(save: Dictionary, cls: String, slot: String) -> void:
	worn(save, cls).erase(slot)

# --- breaking things down ------------------------------------------------------------------------------------------
## Who holds it back: the classes that wear it and the builds it is part of. [] = nobody.
static func held_by(save: Dictionary, uid: String) -> Array:
	var out: Array = []
	for cls in save.worn: if (save.worn[cls] as Dictionary).values().has(uid): out.append("worn by the " + (ClassData.get_def(cls as String).name as String))
	for b in save.builds: if (b.worn as Dictionary).values().has(uid): out.append("part of \"%s\"" % b.name)
	return out

## All that is held back: uid -> true.
static func kept(save: Dictionary) -> Dictionary:
	var out := {}
	for cls in save.worn: for u in (save.worn[cls] as Dictionary).values(): out[u] = true
	for b in save.builds: for u in (b.worn as Dictionary).values(): out[u] = true
	return out

## What he has twice: of every kind of thing the best copy stays, and whatever is worn or part of a build. The rest of them, uids.
static func doubles(save: Dictionary) -> Array:
	var of := {}
	for uid in save.items:
		var id: String = save.items[uid].id
		if not of.has(id): of[id] = []
		(of[id] as Array).append(uid)
	var held := kept(save)
	var out: Array = []
	for id in of:
		var them: Array = of[id]
		if them.size() < 2: continue
		var worth := {}
		for uid in them: worth[uid] = [ItemData.strength(save.items[uid] as Dictionary), ItemData.luck_of(save.items[uid]), int(held.has(uid))]
		them.sort_custom(func(a: String, b: String) -> bool: return worth[a] > worth[b])
		out.append_array(them.slice(1).filter(func(uid: String) -> bool: return not held.has(uid)))
	return out

## Breaks them down for shards; what is worn or part of a build stays. [how many, shards].
static func break_down(save: Dictionary, uids: Array) -> Array:
	var n := 0
	var sum := 0
	var kept := kept(save)
	for uid in uids:
		if kept.has(uid) or not (save.items as Dictionary).has(uid): continue
		sum += ItemData.shards(save.items[uid] as Dictionary)
		n += 1
		(save.items as Dictionary).erase(uid)
	save.shards = (save.shards as int) + sum
	return [n, sum]

# --- the wardrobe --------------------------------------------------------------------------------------------------
## What a class wears and casts now, as a build.
static func build_of(save: Dictionary, cls: String, name: String) -> Dictionary:
	var tree := GemData.of(save, cls)
	return {"name": name.strip_edges().left(NAME_LEN), "class": cls, "worn": worn(save, cls).duplicate(), "cube": Cube.on(save, cls).duplicate(), "bar": (tree.bar as Array).duplicate(), "pick": (tree.pick as Dictionary).duplicate()}

## at -1: a new one; else in the place of that one. False when the wardrobe is full.
static func save_build(save: Dictionary, name: String, at: int = -1) -> bool:
	var all: Array = save.builds
	if at < 0 and all.size() >= BUILDS: return false
	if name.strip_edges() == "": name = "%s %d" % [ClassData.get_def(save["class"] as String).name, all.size() + 1]
	var b := build_of(save, save["class"] as String, name)
	if at < 0: all.append(b)
	else: all[at] = b
	return true

## Class, items, powers of the altar, spells and enhancements, all at once. An enhancement not learned (any more) is left out, an item that is gone leaves its place empty.
static func wear_build(save: Dictionary, at: int) -> void:
	var b := clean_build(save, (save.builds as Array)[at] as Dictionary)
	var cls: String = b["class"]
	save["class"] = cls
	save.worn[cls] = (b.worn as Dictionary).duplicate()
	save.cube.on[cls] = (b.cube as Dictionary).duplicate()
	var tree := GemData.of(save, cls)
	tree["bar"] = (b.bar as Array).duplicate()
	tree["pick"] = {}
	for s in b.pick: if GemData.has(tree, s as String, int(b.pick[s])): tree.pick[s] = int(b.pick[s])

## A build out of a save, whatever stands in it: only what there is and what fits. {} when it is none at all.
static func clean_build(save: Dictionary, raw: Variant) -> Dictionary:
	if not raw is Dictionary or not ClassData.CLASSES.has(str(raw.get("class", ""))): return {}
	var cls: String = raw["class"]
	var tree := GemData.clean(cls, {"bar": raw.get("bar")})
	var pick := {}
	if raw.get("pick") is Dictionary:
		for s in raw.pick:
			var id := SkillsData.now_called(str(s))
			if not SkillsData.spell(cls, id).is_empty() and int(raw.pick[s]) >= 0 and int(raw.pick[s]) < SkillsData.RUNES: pick[id] = int(raw.pick[s])
	return {"name": str(raw.get("name", "Build")).left(NAME_LEN), "class": cls, "worn": clean_worn(save, cls, raw.get("worn")), "cube": Cube.clean_on(save.cube as Dictionary, cls, raw.get("cube")), "bar": tree.bar, "pick": pick}

## {slot: uid} out of a save: what he owns, where it goes, nothing twice.
static func clean_worn(save: Dictionary, cls: String, raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for sl in raw: if fits(save, cls, str(raw[sl]), str(sl), out): out[str(sl)] = str(raw[sl])
	return out

# --- looking for something -----------------------------------------------------------------------------------------
const SORTS: Array[String] = ["Newest first", "Best first", "Highest level", "By name", "By place"]

## want: {"text", "rarities": [], "ranks": [], "kind": "" or a kind, "cls": "" or a class, "sort": 0-4}. The uids that fit, in order. from: only these.
static func find(save: Dictionary, want: Dictionary, from: Variant = null) -> Array:
	var words: PackedStringArray = (want.get("text", "") as String).to_lower().split(" ", false)
	var rar: Array = want.get("rarities", [])
	var ranks: Array = want.get("ranks", [])
	var kind: String = want.get("kind", "")
	var cls: String = want.get("cls", "")
	var out: Array = (from if from is Array else (save.items as Dictionary).keys()).filter(func(uid: String) -> bool:
		var it := get_item(save, uid)
		if it.is_empty(): return false
		var d := RelicsData.get_def(it.id as String)
		if not rar.is_empty() and not d.rarity in rar: return false
		if not ranks.is_empty() and not ItemData.rank_of(it) in ranks: return false
		if kind != "" and (d.kind as String).trim_suffix("_l").trim_suffix("_r") != kind: return false
		if cls != "" and not RelicsData.class_of(it.id as String) in ["", cls]: return false
		if words.is_empty(): return true
		var says := text_of(it)
		return Array(words).all(func(w: String) -> bool: return says.contains(w)))
	var key := {}      # what it is sorted by, worked out once
	var by := int(want.get("sort", 0))
	for uid in out:
		var it := get_item(save, uid)
		var d := RelicsData.get_def(it.id as String)
		match by:
			0: key[uid] = [-int(uid)]
			1: key[uid] = [-ItemData.rank_of(it), -mini(RelicsData.RARITY_RANK[d.rarity] as int, 3), -int(it.level), -ItemData.luck_of(it), -int(uid)]
			2: key[uid] = [-int(it.level), -mini(RelicsData.RARITY_RANK[d.rarity] as int, 3), -int(uid)]
			3: key[uid] = [d.name, -ItemData.rank_of(it), -int(uid)]
			_: key[uid] = [RelicsData.KIND_NAME.keys().find(d.kind), d.weapon, -(RelicsData.RARITY_RANK[d.rarity] as int), d.set, d.name, -int(uid)]
	out.sort_custom(func(a: String, b: String) -> bool: return key[a] < key[b])
	return out

static var _says: Dictionary = {}      ## what the search reads of an item, by what it is and what was rolled on it
static func text_of(it: Dictionary) -> String:
	var key := "%s %s %s %s %s" % [it.id, it.lines, it.get("made", ""), it.get("rank", 0), it.level]
	if not _says.has(key):
		if _says.size() > ROOM * 2: _says.clear()
		var d := RelicsData.get_def(it.id as String)
		var cls := RelicsData.class_of(it.id as String)
		_says[key] = " ".join([ItemData.title(it), ItemData.sort_of(it), RelicsData.SETS[d.set].name if d.set != "" else "", ClassData.get_def(cls).name if cls != "" else "", "level %d" % it.level,
			RelicsData.describe(ItemData.total(it.id as String, it)), ". ".join(LegendData.item_text(it.id as String)), LegendData.tier_text(d.set as String, 0) if d.set != "" else "", d.myth, "sealed" if it.sealed else ""]).to_lower()
	return _says[key]

## Does a build answer to these words: its name, its class, its spells, its items?
static func build_says(save: Dictionary, b: Dictionary) -> String:
	return " ".join([b.name, ClassData.get_def(b["class"] as String).name] + (b.bar as Array).map(func(s: String) -> String: return SkillsData.find(s).get("name", ""))
		+ (b.get("cube", {}) as Dictionary).values().map(func(id: String) -> String: return RelicsData.get_def(id).name) + (b.worn as Dictionary).values().map(func(u: String) -> String: return text_of(get_item(save, u)) if not get_item(save, u).is_empty() else "")).to_lower()
