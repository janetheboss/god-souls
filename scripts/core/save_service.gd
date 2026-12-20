class_name SaveService
extends RefCounted
## Versioned JSON save with validation. Tests may override `path`.

static var path: String = "user://demons_wager_save.json"

static func defaults() -> Dictionary:
	return {"version": ProgressionData.SAVE_VERSION, "shards": 0, "unlocked": ["sword", "spear", "hammer", "bow", "gun", "daggers", "claws"],
		"selected_weapon": "sword", "perm": {}, "tree": {}, "armor": {"owned": [], "equipped": {}}, "settings": {"volume": 0.8, "music": 1.0, "sfx": 1.0, "pixel": 1, "pixfix": true},
		"stats": {"runs": 0, "wins": 0, "deaths": 0, "best_floor": 0, "kills": 0}, "tutorial_seen": false,
		"story": {}, "gifts": [], "relics_found": [], "relics_shrined": [], "start_relic": ""}

static func exists() -> bool:
	return FileAccess.file_exists(path)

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
	var perm: Dictionary = {}
	if r.get("perm") is Dictionary:
		for k in r["perm"] as Dictionary:
			if ProgressionData.PERM.has(k):
				perm[k] = clampi(int((r["perm"] as Dictionary)[k]), 0, (ProgressionData.PERM[k] as Dictionary)["max"] as int)
	d["perm"] = perm
	var tree: Dictionary = {}
	if r.get("tree") is Dictionary:
		for w in r["tree"] as Dictionary:
			if WeaponsData.WEAPONS.has(w) and (r["tree"] as Dictionary)[w] is Array:
				var ids: Array = []
				for id in (r["tree"] as Dictionary)[w] as Array:
					if id is String and TreeData.is_node(id) and (id as String).begins_with(str(w) + "_") and not ids.has(id):
						ids.append(id)
				tree[w] = ids
	d["tree"] = tree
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
	for key in ["relics_found", "relics_shrined"]:   # relic ids: found in runs, and paid for at the Reliquary
		if r.get(key) is Array:
			for id in r[key] as Array:
				if id is String and not RelicsData.get_def(id).is_empty() and not (d[key] as Array).has(id):
					(d[key] as Array).append(id)
	var sr: String = str(r.get("start_relic", ""))
	d["start_relic"] = sr if (d["relics_shrined"] as Array).has(sr) else ""
	return d

static func load_data() -> Dictionary:
	if not exists():
		return defaults()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return defaults()
	return validate(JSON.parse_string(f.get_as_text()))

static func save_data(d: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d))
	return true

static func reset() -> Dictionary:
	if exists():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return defaults()
