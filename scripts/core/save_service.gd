class_name SaveService
extends RefCounted
## Versioned JSON save with validation. Tests may override `path`.

static var path: String = "user://demons_wager_save.json"

static func defaults() -> Dictionary:
	var d := {"version": ProgressionData.SAVE_VERSION, "shards": 0, "class": "knight", "gems": {}, "items": {}, "next": 1, "worn": {}, "deals": {}, "builds": [], "cube": {"own": {}, "on": {}}, "keystones": 0, "rift_best": 0, "settings": {"volume": 0.8, "music": 1.0, "sfx": 1.0, "pixel": 1, "pixfix": true, "fps": 0},
		"stats": {"runs": 0, "wins": 0, "deaths": 0, "best_floor": 0, "kills": 0}, "tutorial_seen": false,
		"story": {}, "gifts": [], "taught": [], "paragon": {}, "tier": {}, "ladder": []}
	_begin(d)
	return d

## Nobody goes down with nothing: a class that has never worn anything is given its first three (ClassData.start), and wears them.
static func _begin(d: Dictionary) -> void:
	for cls in ClassData.ORDER:
		if (d.worn as Dictionary).has(cls): continue
		d.worn[cls] = {}
		for id in ClassData.get_def(cls).start:
			var own := (d.items as Dictionary).keys().filter(func(u: String) -> bool: return d.items[u].id == id)
			var uid: String = own[0] if not own.is_empty() else Chest.put(d, ItemData.clean(id as String, 0, true))
			Chest.wear(d, cls, uid, Chest.free_slot(d, cls, uid))

static func exists() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")

## Merge untrusted data over defaults, dropping invalid values.
static func validate(raw: Variant) -> Dictionary:
	var d := defaults()
	if typeof(raw) != TYPE_DICTIONARY:
		return d
	var r: Dictionary = raw
	if (r.get("version", 0) as int) > ProgressionData.SAVE_VERSION:
		return d  # from a newer build: don't guess
	d["shards"] = maxi(int(r.get("shards", 0)), 0)
	d["items"] = {}
	d["worn"] = {}
	d["next"] = 1
	d["builds"] = []
	d["cube"] = Cube.clean(r.get("cube"))
	var who := str(r.get("class", ClassData.ARMS.get(str(r.get("selected_weapon", "")), "knight")))      # who fought with claws is a monk now
	d["class"] = who if ClassData.CLASSES.has(who) else "knight"
	d["keystones"] = maxi(int(r.get("keystones", 0)), 0)
	d["rift_best"] = clampi(int(r.get("rift_best", 0)), 0, RiftData.MAX_LEVEL)
	d["ladder"] = Ladder.clean_all(r.get("ladder"))
	if r.get("gems") is Dictionary:
		for w in r["gems"] as Dictionary:
			var tree: Variant = (r["gems"] as Dictionary)[w]
			if not tree is Dictionary: continue
			if int(r.get("version", 1)) < 6:   # weapons became classes: every shard put into a weapon's tree comes back
				d["shards"] = (d["shards"] as int) + _tree_worth(tree as Dictionary, int(r.get("version", 1)))
			elif ClassData.CLASSES.has(w):
				(d["gems"] as Dictionary)[w] = GemData.clean(w as String, tree)
	var v := int(r.get("version", 1))
	var low := {}         # common, rare and epic things, which are no more: uid -> [what it was, its level]
	var now_is := {}      # before the chest there was one of each, called by what it was: that name -> its uid
	if r.get("items") is Dictionary:
		for key in r["items"] as Dictionary:
			var one: Variant = (r["items"] as Dictionary)[key]
			var id := str(key) if v < 7 else str((one as Dictionary).get("id", "") if one is Dictionary else "")
			if id.begins_with("n_"):
				low[str(key)] = [id, clampi(int((one as Dictionary).get("level", 0)), 0, RiftData.MAX_LEVEL)]
				continue
			if RelicsData.get_def(id).is_empty(): continue
			var it := ItemData.clean(id, one, v < 4)
			if v < 7: now_is[id] = Chest.put(d, it)
			elif str(key).is_valid_int():
				it["uid"] = str(key)
				(d["items"] as Dictionary)[str(key)] = it
		if v >= 7: d["next"] = maxi(int(r.get("next", 1)), 1)
	if not low.is_empty(): _no_low_things(r, d, low)
	if r.get("worn") is Dictionary and v >= 6:
		for w in r["worn"] as Dictionary:
			var on: Variant = (r["worn"] as Dictionary)[w]
			if not ClassData.CLASSES.has(w) or not on is Dictionary: continue
			if v < 7:
				var by_uid := {}
				for sl in on: if now_is.has(str(on[sl])): by_uid[sl] = now_is[str(on[sl])]
				on = by_uid
			(d["worn"] as Dictionary)[w] = Chest.clean_worn(d, w as String, on)
	if r.get("builds") is Array:
		for b in r["builds"] as Array:
			var ok := Chest.clean_build(d, b)
			if not ok.is_empty() and (d["builds"] as Array).size() < Chest.BUILDS: (d["builds"] as Array).append(ok)
	if v < 2:
		_from_v1(r, d)
	_begin(d)
	# the armourer is no more: what was bought from him comes back in shards. Once, for what is written from here on knows of no armour; told in Game.go_hub
	if r.get("armor") is Dictionary and r["armor"].get("owned") is Array:
		var back := {}
		for id in r["armor"]["owned"] as Array:
			var at := str(id).rfind("_")
			if str(id).left(at) in ["helm", "chest", "boots"] and str(id).substr(at + 1) in ["0", "1", "2", "3"]: back[id] = [60, 150, 320, 640][int(str(id).substr(at + 1))]
		var sum: int = back.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
		d["shards"] = (d["shards"] as int) + sum
		if sum > 0: d["paid_back"] = sum
	if r.get("settings") is Dictionary:
		d["settings"] = {"volume": clampf(float((r["settings"] as Dictionary).get("volume", 0.8)), 0.0, 1.0), "music": clampf(float((r["settings"] as Dictionary).get("music", 1.0)), 0.0, 1.0), "fps": clampi(int((r["settings"] as Dictionary).get("fps", 0)), 0, 1), "sfx": clampf(float((r["settings"] as Dictionary).get("sfx", 1.0)), 0.0, 1.0), "pixel": clampi(int((r["settings"] as Dictionary).get("pixel", 1)), 1, 4) if (r["settings"] as Dictionary).get("pixfix", false) else 1, "pixfix": true}
	if r.get("deals") is Dictionary:
		for c in ClassData.ORDER:
			var q: Variant = (r["deals"] as Dictionary).get(c)
			if q is Dictionary and ["elite", "boss"].all(func(k: String) -> bool: return q.get(k) is float and is_finite(q[k] as float) and (q[k] as float) >= 200.0): (d["deals"] as Dictionary)[c] = {"elite": q.elite, "boss": q.boss, "of": q.of if q.get("of") is float and is_finite(q.of as float) and (q.of as float) >= RiftData.GUESS[0] else RiftData.GUESS[0]}
	if r.get("stats") is Dictionary:
		for k in (d["stats"] as Dictionary):
			(d["stats"] as Dictionary)[k] = maxi(int((r["stats"] as Dictionary).get(k, 0)), 0)
	d["tutorial_seen"] = bool(r.get("tutorial_seen", false))
	if r.get("story") is Dictionary:
		for npc in r["story"] as Dictionary:
			if StoryData.CONVOS.has(npc):
				(d["story"] as Dictionary)[npc] = clampi(int((r["story"] as Dictionary)[npc]), 0, (StoryData.CONVOS[npc] as Array).size())
	if r.get("taught") is Array: for c in ClassData.ORDER: if (r["taught"] as Array).has(c): (d["taught"] as Array).append(c)
	d["paragon"] = ParagonData.clean(r.get("paragon"))
	if r.get("tier") is Dictionary: for c in ClassData.ORDER: if TierData.clean(r["tier"].get(c)) >= 0: d["tier"][c] = TierData.clean(r["tier"].get(c))
	var down := _down(r.get("down"))
	if not down.is_empty(): d["down"] = down
	if r.get("gifts") is Array:
		for g in r["gifts"] as Array:
			if g is String and StoryData.GIFTS.has(g) and not (d["gifts"] as Array).has(g):
				(d["gifts"] as Array).append(g)
	return d

## A normal rift he has left, if what stands there is one: he can go on in it (RunController.kept). One from when there were seven floors and a guardian on each is
## cut to the five around where he was, all of them the last one's.
static func _down(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not raw.get("plan") is Array or (raw.plan as Array).size() < RiftData.FLOORS or not ClassData.CLASSES.has(str(raw.get("cls", ""))): return {}
	var at := maxi(int(raw.get("floor", 0)), 0)
	var from := clampi(at - RiftData.FLOORS + 1, 0, (raw.plan as Array).size() - RiftData.FLOORS)
	at = mini(at - from, RiftData.FLOORS - 1)
	var plan := []
	for f in (raw.plan as Array).slice(from, from + RiftData.FLOORS):
		if not f is Dictionary or int(f.get("theme", -1)) < 0 or int(f.theme) >= FloorsData.FLOORS.size() or BossesData.get_def(str(f.get("boss", ""))).is_empty(): return {}
		plan.append({"theme": int(f.theme), "boss": str(f.boss), "level": 0, "depth": plan.size(), "seed": int(f.get("seed", 1))})
	for f in plan: f.boss = plan[-1].boss
	var full: Variant = raw.get("progress")
	var blessed := {}
	if raw.get("blessed") is Dictionary: for k in raw.blessed: if Boons.BLESSINGS.has(k): blessed[k] = clampi(int(raw.blessed[k]), 0, RiftData.FLOORS)
	return {"cls": str(raw.cls), "tier": maxi(TierData.clean(raw.get("tier")), 0), "paid": raw.get("paid") == true, "floor": at, "progress": clampf(full, 0.0, 0.99) if full is float and is_finite(full) else 0.2 * at, "kills": maxi(int(raw.get("kills", 0)), 0), "falls": maxi(int(raw.get("falls", 0)), 0),
		"keys": clampi(int(raw.get("keys", 0)), 0, 9), "blessed": blessed, "found": (raw.found as Array).map(func(u: Variant) -> String: return str(u)) if raw.get("found") is Array else [], "plan": plan}

## What was common, rare or epic is no more (version 8). Where it was worn, or part of a build, lies a legendary of the same kind and level now, under the same uid;
## the rest are the shards they were worth. What became of them he is told once ("news", Game.go_hub).
static func _no_low_things(r: Dictionary, d: Dictionary, low: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = low.size()
	var places := []      # [whose, {slot: uid}] of all that is worn or in a build
	if r.get("worn") is Dictionary: for c in r.worn: if r.worn[c] is Dictionary: places.append([str(c), r.worn[c]])
	if r.get("builds") is Array: for b in r.builds: if b is Dictionary and b.get("worn") is Dictionary: places.append([str(b.get("class", "")), b.worn])
	var whose := {}       # uid -> the classes that wear it: it must fit all of them
	for q in places:
		if ClassData.CLASSES.has(q[0]): for u in (q[1] as Dictionary).values():
			if not whose.has(str(u)): whose[str(u)] = {}
			whose[str(u)][q[0]] = true
	var new := 0
	for q in places:
		if not ClassData.CLASSES.has(q[0]): continue
		var has: Array = (q[1] as Dictionary).values().map(func(u: Variant) -> String: return (d.items as Dictionary).get(str(u), {}).get("id", ""))
		for sl in q[1]:
			var uid := str(q[1][sl])
			if not low.has(uid) or not RelicsData.SLOT_KIND.has(str(sl)): continue
			var may := RelicsData.pool(q[0]).filter(func(id: String) -> bool: return RelicsData.get_def(id).set == "" and RelicsData.slots_for(RelicsData.get_def(id).kind).has(str(sl)) and not has.has(id) and (whose[uid] as Dictionary).keys().all(func(c: String) -> bool: return RelicsData.class_of(id) in ["", c]))
			if may.is_empty(): continue
			var id: String = may[rng.randi() % may.size()]
			var it := ItemData.roll(rng, id, low[uid][1] as int)
			it["uid"] = uid
			it["new"] = true
			d.items[uid] = it
			has.append(id)
			low.erase(uid)
			new += 1
	var sum := 0
	for u in low: sum += roundi({"common": 2, "rare": 4, "epic": 8}.get((low[u][0] as String).get_slice("_", 1), 2) * RiftData.shard_mult(low[u][1] as int))
	d["shards"] = (d["shards"] as int) + sum
	d["news"] = [new, low.size(), sum]

## What a weapon's tree from before the classes had cost, as it was priced then (it must not follow today's prices).
static func _tree_worth(tree: Dictionary, version: int) -> int:
	var sum := 0
	for id in tree:
		var t := str(id)
		if t.begins_with("pick"): continue
		if version < 5:      # an older tree still: small 25, notable 70, great 200, heart 20
			var base := 20 if t == "c" else (70 if t.ends_with("_3") else (200 if t.ends_with("_6") else 25))
			for q in clampi(int(tree[id]), 0, 5): sum += roundi(base * pow(q + 1, 1.6))
			continue
		var kind := "heart" if t == "c" else {"f": "small", "s": "skill", "u": "rune", "n": "notable", "p": "small", "g": "great"}.get(t.left(1), "") as String
		if kind == "": continue
		var most: int = {"heart": 5, "small": 10, "skill": 10, "rune": 1, "notable": 5, "great": 5}[kind]
		var first: int = {"heart": 20, "small": 22, "skill": 35, "rune": 150, "notable": 70, "great": 200}[kind]
		var steep: float = {"heart": 1.6, "small": 1.1, "skill": 1.1, "rune": 1.0, "notable": 1.6, "great": 1.6}[kind]
		for q in clampi(int(tree[id]), 0, most): sum += roundi(first * pow(q + 1, steep))
	return sum

## Saves from before the rifts: shards spent on the old skills come back, and relics found become owned items.
static func _from_v1(r: Dictionary, d: Dictionary) -> void:
	var back := 0.0
	const PERM := {"vitality": [40, 1.6, 5], "might": [60, 1.7, 5], "swiftness": [50, 1.6, 4], "evasion": [70, 1.7, 4]}
	const TIER := [50, 120, 260, 520]
	if r.get("perm") is Dictionary:
		for k in r["perm"] as Dictionary:
			if PERM.has(k):
				for lv in clampi(int((r["perm"] as Dictionary)[k]), 0, PERM[k][2] as int):
					back += roundf((PERM[k][0] as int) * pow(PERM[k][1] as float, lv))
	if r.get("tree") is Dictionary:
		for w in r["tree"] as Dictionary:
			if (r["tree"] as Dictionary)[w] is Array:
				for id in (r["tree"] as Dictionary)[w] as Array:
					var p := str(id).split("_")
					if p.size() == 3 and p[1].is_valid_int() and int(p[1]) >= 0 and int(p[1]) < 4:
						back += TIER[int(p[1])]
	d["shards"] = (d["shards"] as int) + int(back)
	for key in ["relics_found", "relics_shrined"]:
		if r.get(key) is Array:
			for id in r[key] as Array:
				if not RelicsData.get_def(str(id)).is_empty() and not (d["items"] as Dictionary).values().any(func(it: Dictionary) -> bool: return it.id == id):
					Chest.put(d, ItemData.clean(str(id), 0, true))

static func load_data() -> Dictionary:
	var raw: Variant = null
	for from in [path, path + ".bak"]:   # a file cut short by a crash or a power cut: the one before it serves
		if raw is Dictionary or not FileAccess.file_exists(from):
			continue
		var js := JSON.new()
		if js.parse(FileAccess.get_file_as_string(from)) == OK:
			raw = js.data
	if not raw is Dictionary:
		return defaults()
	var d := validate(raw)
	if raw is Dictionary and int((raw as Dictionary).get("version", 1)) < ProgressionData.SAVE_VERSION:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path) + ".v%d.bak" % int((raw as Dictionary).get("version", 1)))   # what he had, untouched
		save_data(d)   # converted once, at once: the old skills are never paid back twice
	return d

static func save_data(d: Dictionary) -> bool:
	# written beside the old one and only then put in its place: there is a whole save on the disk at every moment
	var fresh := path + ".new"
	var f := FileAccess.open(fresh, FileAccess.WRITE)
	if f == null:
		return false
	var ok := f.store_string(JSON.stringify(d))
	f.close()
	if not ok:
		return false
	var real := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"): DirAccess.remove_absolute(real + ".bak")
		DirAccess.rename_absolute(real, real + ".bak")
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(fresh), real) == OK

static func reset() -> Dictionary:
	for end in ["", ".bak", ".new"]:
		if FileAccess.file_exists(path + end): DirAccess.remove_absolute(ProjectSettings.globalize_path(path + end))
	return defaults()
