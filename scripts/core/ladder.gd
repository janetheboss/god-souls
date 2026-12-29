class_name Ladder
extends RefCounted
## The scoreboard: keystone rifts closed in time. The highest level stands first, and of two at one level the faster. Each class keeps its best time at every level.
## In the save: "ladder": [{"cls", "level", "time" (seconds), "falls", "build" (a whole great set, "dream" or ""), "day" ("2026-12-29")}], best first.

static func before(a: Dictionary, b: Dictionary) -> bool: return a.level > b.level or a.level == b.level and a.time < b.time

## Of one class ("": of all), best first.
static func of(save: Dictionary, cls: String = "") -> Array:
	return (save.get("ladder", []) as Array).filter(func(r: Dictionary) -> bool: return cls == "" or r.cls == cls)

## A class's best time at a level; 0: none yet.
static func best(save: Dictionary, cls: String, level: int) -> float:
	for r in of(save, cls): if r.level == level: return r.time
	return 0.0

## Writes down a closed rift (RunController's summary). Returned: its place among all (0: he has been faster at this level) and his best time there before (0: none).
## {}: this one does not count.
static func enter(save: Dictionary, s: Dictionary) -> Dictionary:
	var r := clean({"cls": s.get("class"), "level": s.get("level"), "time": s.get("time"), "falls": s.get("falls", 0), "build": s.get("build", ""), "day": Time.get_date_string_from_system()})
	if r.is_empty() or s.get("late", false) or not s.get("victory", false): return {}
	var was := best(save, r.cls, r.level)
	if was > 0.0 and was <= r.time: return {"place": 0, "was": was}
	var all := of(save).filter(func(q: Dictionary) -> bool: return q.cls != r.cls or q.level != r.level) + [r]
	all.sort_custom(before)
	save["ladder"] = all
	return {"place": all.find(r) + 1, "was": was}

static func build_of(on: Dictionary, dream: float) -> String:
	for sid in RelicsData.SETS: if RelicsData.set_size(sid) > 2 and RelicsData.set_count(on, sid) >= RelicsData.set_size(sid): return sid
	return "dream" if dream > 0.0 else ""

static func says_build(build: String) -> String:
	return RelicsData.SETS[build].name if RelicsData.SETS.has(build) else ("The Dream of Morpheus" if build == "dream" else "No whole set")

## One line out of a save, whatever stands in it; {} if it can be no such rift.
static func clean(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not ClassData.CLASSES.has(raw.get("cls")): return {}
	for k in ["level", "time", "falls"]: if not (raw.get(k) is int or raw.get(k) is float and is_finite(raw[k] as float)): return {}
	if int(raw.level) < 1 or int(raw.level) > RiftData.MAX_LEVEL or float(raw.time) <= 0.0 or float(raw.time) >= RiftData.TIME: return {}
	var b := str(raw.get("build", ""))
	return {"cls": raw.cls, "level": int(raw.level), "time": float(raw.time), "falls": maxi(int(raw.falls), 0), "build": b if b == "dream" or RelicsData.SETS.has(b) else "", "day": str(raw.get("day", "")).left(10)}

static func clean_all(raw: Variant) -> Array:
	var d := {"ladder": []}
	if raw is Array: for q in raw:
		var r := clean(q)
		var was := best(d, r.cls, r.level) if not r.is_empty() else 0.0
		if r.is_empty() or was > 0.0 and was <= r.time: continue
		d.ladder = of(d).filter(func(o: Dictionary) -> bool: return o.cls != r.cls or o.level != r.level) + [r]
	(d.ladder as Array).sort_custom(before)
	return d.ladder
