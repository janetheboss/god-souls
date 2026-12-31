class_name SaveService
extends RefCounted
## Versioned save with validation, sealed (Seal): what somebody has changed from outside is not taken, and the last good one serves. Tests may override `path`.

## A script run by itself (-s: tests, tools) never gets the player's own save unless it names it.
static var path: String = "user://script_save.json" if OS.get_cmdline_args().has("-s") else REAL if workshop() else PLAYED
const REAL := "user://demons_wager.sav"            ## the game as it is being made, on its maker's computer
const PLAYED := "user://demons_wager_play.sav"      ## a copy somebody has downloaded: a save of its own, begun with nothing, so that the two never show or touch each other's (the user's rule, 31 December 2026)
const OLD := "user://demons_wager_save.json"      ## how it was written before it was sealed, open to everybody. Only the game in its workshop still takes it over
const DAYS := 7                                    ## so many days have a copy of their own beside it

static func defaults() -> Dictionary:
	var d := {"version": ProgressionData.SAVE_VERSION, "shards": 0, "class": "knight", "gems": {}, "items": {}, "next": 1, "worn": {}, "deals": {}, "builds": [], "cube": {"own": {}, "on": {}}, "keystones": 0, "rift_best": 0, "settings": {"volume": 0.8, "music": 1.0, "sfx": 1.0, "pixel": 1, "pixfix": true, "fps": 0, "keys": {}, "pads": {}}.merged(Looks.REST),
		"stats": {"runs": 0, "wins": 0, "deaths": 0, "best_floor": 0, "kills": 0}, "tutorial_seen": false,
		"story": {}, "gifts": [], "taught": [], "paragon": {}, "tier": {}, "ladder": [], "signed": true}
	_begin(d)
	return d

## Who begins has nothing: no thing in the chest, no power, no enhancement (the user's rule, 30 December 2026). All of it is won.
static func _begin(d: Dictionary) -> void:
	for cls in ClassData.ORDER: if not (d.worn as Dictionary).has(cls): d.worn[cls] = {}

const MUCH := 1000000000
static func exists() -> bool:
	joined()
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak") or path == REAL and workshop() and FileAccess.file_exists(OLD)

## Is this the game as it is being made (the project itself, tests, tools), and not a copy somebody has been given?
static func workshop() -> bool: return OS.has_feature("editor")

## Merge untrusted data over defaults, dropping invalid values.
static func validate(raw: Variant) -> Dictionary:
	var d := defaults()
	if typeof(raw) != TYPE_DICTIONARY:
		return d
	var r: Dictionary = raw
	if (r.get("version", 0) as int) > ProgressionData.SAVE_VERSION:
		return d  # from a newer build: don't guess
	d["shards"] = clampi(int(r.get("shards", 0)), 0, MUCH)
	d["items"] = {}
	d["worn"] = {}
	d["next"] = 1
	d["builds"] = []
	d["cube"] = Cube.clean(r.get("cube"))
	var who := str(r.get("class", ClassData.ARMS.get(str(r.get("selected_weapon", "")), "knight")))      # who fought with claws is a monk now
	d["class"] = who if ClassData.CLASSES.has(who) else "knight"
	d["keystones"] = clampi(int(r.get("keystones", 0)), 0, MUCH)
	d["rift_best"] = clampi(int(r.get("rift_best", 0)), 0, RiftData.MAX_LEVEL)
	d["ladder"] = Ladder.clean_all(r.get("ladder"), r.get("signed") == true)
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
		(d["settings"] as Dictionary).merge(Looks.clean(r["settings"] as Dictionary), true)
		(d["settings"] as Dictionary).merge({"keys": InputSetup.clean((r["settings"] as Dictionary).get("keys"), false), "pads": InputSetup.clean((r["settings"] as Dictionary).get("pads"), true)}, true)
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
	return {"cls": str(raw.cls), "tier": maxi(TierData.clean(raw.get("tier")), 0), "paid": raw.get("paid") == true, "used": _used(raw.get("used"), from), "bet": BetsData.clean(raw.get("bet")), "floor": at, "progress": clampf(full, 0.0, 0.99) if full is float and is_finite(full) else 0.2 * at, "kills": maxi(int(raw.get("kills", 0)), 0), "falls": maxi(int(raw.get("falls", 0)), 0),
		"keys": clampi(int(raw.get("keys", 0)), 0, 9), "blessed": blessed, "found": (raw.found as Array).map(func(u: Variant) -> String: return str(u)) if raw.get("found") is Array else [], "plan": plan}

## floor -> what of its surprises he has used. (What a save writes has words for its keys.)
static func _used(raw: Variant, from: int) -> Dictionary:
	var out := {}
	if raw is Dictionary: for k in raw:
		var at := int(str(k)) - from
		if at >= 0 and at < RiftData.FLOORS and raw[k] is Array: out[at] = (raw[k] as Array).filter(func(u: Variant) -> bool: return u in ["demon", "curse", "hoard"])
	return out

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
			var it := ItemData.roll(rng, id)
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

## What stands in that file, {} if there is none, it is not whole, or somebody else has written it.
static func read(from: String) -> Dictionary:
	joined()
	if not FileAccess.file_exists(from): return {}
	var b := FileAccess.get_file_as_bytes(from)
	var words := Seal.open(b) if Seal.is_one(b) else b.get_string_from_utf8() if workshop() else ""
	var js := JSON.new()
	return js.data if words != "" and js.parse(words) == OK and js.data is Dictionary else {}

static func load_data() -> Dictionary:
	joined()
	var raw := {}
	var harmed := false
	for from in [path, path + ".bak"] + days():   # a file cut short by a crash or a power cut, or one that was tampered with: the one before it serves
		if not raw.is_empty(): break
		raw = read(from)
		if raw.is_empty() and FileAccess.file_exists(from):
			harmed = true
			DirAccess.copy_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(path) + ".broken")
	if raw.is_empty() and path == REAL and workshop():
		for from in [OLD, OLD + ".bak"]: if raw.is_empty(): raw = read(from)      # (it stays where it is, as it is)
	if raw.is_empty():
		var none := defaults()
		if harmed: none["harmed"] = false
		return none
	var d := validate(raw)
	if int(raw.get("version", 1)) < ProgressionData.SAVE_VERSION:
		if FileAccess.file_exists(path): DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path) + ".v%d.bak" % int(raw.get("version", 1)))   # what he had, untouched
		save_data(d)   # converted once, at once: the old skills are never paid back twice
	if harmed: d["harmed"] = true      # told once (Game.go_hub)
	return d

static func _day_dir() -> String: return path.get_basename() + "_days"
## The copies of earlier days, the newest first.
static func days() -> Array:
	var all := Array(DirAccess.get_files_at(_day_dir())) if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(_day_dir())) else []
	all.sort()
	all.reverse()
	return all.map(func(f: String) -> String: return _day_dir() + "/" + f)

## Once a day, as the game begins: a good save is laid aside.
static func keep_day() -> void:
	if read(path).is_empty(): return
	var to := _day_dir() + "/%s.sav" % Time.get_date_string_from_system()
	if FileAccess.file_exists(to): return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_day_dir()))
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(to))
	for from in days().slice(DAYS): DirAccess.remove_absolute(ProjectSettings.globalize_path(from))

## What it is now is written, on another core: the game does not wait for the disk. Whoever asks for the file first waits till it is there (joined).
static var beside: bool = not OS.get_cmdline_args().has("-s")      ## (tests: at once)
static var _lock := Mutex.new()
static var _task: int = -1
static var _idle: bool = true
static var _waits: Dictionary = {}        ## what is to be written next; a newer one takes its place
static func save_data(d: Dictionary) -> bool:
	Books.note(d)
	if not beside: return _write(d, path)
	Seal.key("sign")      # made here, once
	var copy := d.duplicate(true)
	_lock.lock()
	_waits = copy
	var start := _idle
	_idle = false
	_lock.unlock()
	if start:
		if _task >= 0: Cores.join(_task)
		_task = WorkerThreadPool.add_task(_work.bind(path), true, "the save")
	return true

static func _work(to: String) -> void:
	while true:
		_lock.lock()
		var d := _waits
		_waits = {}
		_idle = d.is_empty()
		_lock.unlock()
		if d.is_empty(): return
		_write(d, to)

static func joined() -> void:
	if _task < 0: return
	Cores.join(_task)
	_task = -1

static func _write(d: Dictionary, to: String) -> bool:
	# written beside the old one and only then put in its place: there is a whole save on the disk at every moment
	var fresh := to + ".new"
	var f := FileAccess.open(fresh, FileAccess.WRITE)
	if f == null:
		return false
	var ok := f.store_buffer(Seal.shut(JSON.stringify(d)))
	f.close()
	if not ok or Seal.open(FileAccess.get_file_as_bytes(fresh)) == "":      # it is read again before the old one makes room for it
		return false
	var real := ProjectSettings.globalize_path(to)
	if FileAccess.file_exists(to):
		if FileAccess.file_exists(to + ".bak"): DirAccess.remove_absolute(real + ".bak")
		DirAccess.rename_absolute(real, real + ".bak")
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(fresh), real) == OK

## Before a new game takes its place: the last one that was thrown away stays beside it, should somebody want it back (<save>.erased).
static func keep_aside() -> void:
	joined()
	if FileAccess.file_exists(path): DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".erased"))

static func reset() -> Dictionary:
	joined()
	for end in ["", ".bak", ".new"]:
		if FileAccess.file_exists(path + end): DirAccess.remove_absolute(ProjectSettings.globalize_path(path + end))
	return defaults()
