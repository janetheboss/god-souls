class_name SaveService
extends RefCounted
## Versioned JSON save with validation. Tests may override `path`.

static var path: String = "user://demons_wager_save.json"

static func defaults() -> Dictionary:
	return {"version": ProgressionData.SAVE_VERSION, "shards": 0, "unlocked": ["sword", "spear", "hammer", "bow", "gun", "daggers", "claws"],
		"selected_weapon": "sword", "gems": {}, "items": {}, "worn": {}, "keystones": 0, "rift_best": 0, "armor": {"owned": [], "equipped": {}}, "settings": {"volume": 0.8, "music": 1.0, "sfx": 1.0, "pixel": 1, "pixfix": true},
		"stats": {"runs": 0, "wins": 0, "deaths": 0, "best_floor": 0, "kills": 0}, "tutorial_seen": false,
		"story": {}, "gifts": []}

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
	var un: Array = []
	if r.get("unlocked") is Array:
		for w in r["unlocked"] as Array:
			if WeaponsData.WEAPONS.has(w) and not un.has(w):
				un.append(w)
	for w in defaults()["unlocked"] as Array:
		if not un.has(w):
			un.append(w)
	d["unlocked"] = un
	var sel: String = str(r.get("selected_weapon", "sword"))
	d["selected_weapon"] = sel if un.has(sel) else "sword"
	d["keystones"] = maxi(int(r.get("keystones", 0)), 0)
	d["rift_best"] = clampi(int(r.get("rift_best", 0)), 0, RiftData.MAX_LEVEL)
	if r.get("gems") is Dictionary:
		for w in r["gems"] as Dictionary:
			if GemData.ARMS.has(w) and (r["gems"] as Dictionary)[w] is Dictionary:
				if int(r.get("version", 1)) < 5:   # the web became a tree: every shard put into it comes back
					d["shards"] = (d["shards"] as int) + GemData.old_worth((r["gems"] as Dictionary)[w] as Dictionary)
				else:
					(d["gems"] as Dictionary)[w] = _gems((r["gems"] as Dictionary)[w] as Dictionary, w as String)
	if r.get("items") is Dictionary:
		for id in r["items"] as Dictionary:
			if not RelicsData.get_def(str(id)).is_empty():
				(d["items"] as Dictionary)[id] = ItemData.clean(str(id), (r["items"] as Dictionary)[id], int(r.get("version", 1)) < 4)
	if r.get("worn") is Dictionary:
		for w in r["worn"] as Dictionary:
			if WeaponsData.WEAPONS.has(w) and (r["worn"] as Dictionary)[w] is Dictionary:
				(d["worn"] as Dictionary)[w] = _worn((r["worn"] as Dictionary)[w] as Dictionary, w as String, d["items"] as Dictionary)
	if int(r.get("version", 1)) < 2:
		_from_v1(r, d)
	var ar: Dictionary = {"owned": [], "equipped": {}}
	if r.get("armor") is Dictionary:
		var ra: Dictionary = r["armor"]
		if ra.get("owned") is Array:
			for id in ra["owned"] as Array:
				if id is String and ArmorData.is_piece(id) and not (ar.owned as Array).has(id):
					(ar.owned as Array).append(id)
		if ra.get("equipped") is Dictionary:
			for sl in ra["equipped"] as Dictionary:
				var pid: Variant = (ra["equipped"] as Dictionary)[sl]
				if pid is String and (ar.owned as Array).has(pid) and ArmorData.slot_of(pid) == sl:
					(ar.equipped as Dictionary)[sl] = pid
	d["armor"] = ar
	if r.get("settings") is Dictionary:
		d["settings"] = {"volume": clampf(float((r["settings"] as Dictionary).get("volume", 0.8)), 0.0, 1.0), "music": clampf(float((r["settings"] as Dictionary).get("music", 1.0)), 0.0, 1.0), "sfx": clampf(float((r["settings"] as Dictionary).get("sfx", 1.0)), 0.0, 1.0), "pixel": clampi(int((r["settings"] as Dictionary).get("pixel", 1)), 1, 4) if (r["settings"] as Dictionary).get("pixfix", false) else 1, "pixfix": true}
	if r.get("stats") is Dictionary:
		for k in (d["stats"] as Dictionary):
			(d["stats"] as Dictionary)[k] = maxi(int((r["stats"] as Dictionary).get(k, 0)), 0)
	d["tutorial_seen"] = bool(r.get("tutorial_seen", false))
	if r.get("story") is Dictionary:
		for npc in r["story"] as Dictionary:
			if StoryData.CONVOS.has(npc):
				(d["story"] as Dictionary)[npc] = clampi(int((r["story"] as Dictionary)[npc]), 0, (StoryData.CONVOS[npc] as Array).size())
	if r.get("gifts") is Array:
		for g in r["gifts"] as Array:
			if g is String and StoryData.GIFTS.has(g) and not (d["gifts"] as Array).has(g):
				(d["gifts"] as Array).append(g)
	return d

## Only what hangs together from the heart counts, and the runes in use.
static func _gems(raw: Dictionary, weapon: String) -> Dictionary:
	var out: Dictionary = {}
	var grew := true
	while grew:
		grew = false
		for id in raw:
			if not out.has(id) and int(raw[id]) > 0 and GemData.can_set(weapon, out, str(id)):
				out[id] = clampi(int(raw[id]), 1, GemData.most(weapon, str(id)))
				grew = true
	for i in 4:
		var k := int(raw.get("pick%d" % i, -1))
		if out.has("u%d_%d" % [i, k]):
			out["pick%d" % i] = k
	return out

static func _worn(raw: Dictionary, weapon: String, items: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for sl in raw:
		var id := str(raw[sl])
		var df := RelicsData.get_def(id)
		if out.size() < RiftData.START_RELICS and items.has(id) and not out.values().has(id) and df.set == "" and (df.weapon == "" or df.weapon == weapon) and RelicsData.slots_for(df.kind as String).has(str(sl)):
			out[sl] = id
	return out

## Saves from before the rifts: shards spent on the old skills come back, relics found become owned items, and the one worn
## into every run is worn by the weapon it fits.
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
				if not RelicsData.get_def(str(id)).is_empty() and not (d["items"] as Dictionary).has(id):
					(d["items"] as Dictionary)[id] = ItemData.clean(str(id), 0, true)
	var kept := str(r.get("start_relic", ""))
	if (d["items"] as Dictionary).has(kept):
		var df := RelicsData.get_def(kept)
		for w in WeaponsData.ORDER:
			if df.weapon == "" or df.weapon == w:
				(d["worn"] as Dictionary)[w] = {RelicsData.slots_for(df.kind as String)[0]: kept}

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
