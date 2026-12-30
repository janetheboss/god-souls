class_name Ladder
extends RefCounted
## The scoreboard: keystone rifts closed in time. The highest level stands first, and of two at one level the faster. Each class keeps its best time at every level; and so does every group
## that has closed one together ("with": the classes of the others), on a page of its own.
## In the save: "ladder": [{"cls", "level", "time" (seconds), "falls", "build" (a whole great set, "dream" or ""), "day" ("2026-12-29"), "sig"}], best first.
## Each line is signed as it is written (Seal), after a Referee has watched the whole rift: a line somebody else has written, or changed, is not taken.

static func signature(r: Dictionary) -> String:
	var said := "%s|%d|%.2f|%d|%s|%s|%s" % [r.cls, r.level, r.time, r.falls, r.build, ",".join(r.with), r.day]
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, Seal.key("ladder"), said.to_utf8_buffer()).hex_encode()

static func before(a: Dictionary, b: Dictionary) -> bool: return a.level > b.level or a.level == b.level and a.time < b.time

## Of one class ("": of all) alone, or (cls "+") of groups, best first.
static func of(save: Dictionary, cls: String = "") -> Array:
	return (save.get("ladder", []) as Array).filter(func(r: Dictionary) -> bool: return not r.with.is_empty() if cls == "+" else r.with.is_empty() and (cls == "" or r.cls == cls))

static func same(r: Dictionary, cls: String, level: int, others: Array) -> bool:
	var a: Array = [r.cls] + r.with
	var b: Array = [cls] + others
	a.sort()
	b.sort()
	return r.level == level and a == b

## A class's best time at a level, alone or with these others; 0: none yet.
static func best(save: Dictionary, cls: String, level: int, others: Array = []) -> float:
	for r in save.get("ladder", []): if same(r, cls, level, others): return r.time
	return 0.0

## Writes down a closed rift (RunController's summary). Returned: its place among all (0: he has been faster at this level) and his best time there before (0: none).
## {}: this one does not count.
static func enter(save: Dictionary, s: Dictionary) -> Dictionary:
	var r := clean({"cls": s.get("class"), "level": s.get("level"), "time": s.get("time"), "falls": s.get("falls", 0), "build": s.get("build", ""), "with": s.get("with", []), "day": Time.get_date_string_from_system()})
	if r.is_empty() or s.get("late", false) or not s.get("victory", false): return {}
	if s.get("unfair", "") != "": return {}
	r["sig"] = signature(r)
	var was := best(save, r.cls, r.level, r.with)
	if was > 0.0 and was <= r.time: return {"place": 0, "was": was}
	var all: Array = (save.get("ladder", []) as Array).filter(func(q: Dictionary) -> bool: return not same(q, r.cls, r.level, r.with)) + [r]
	all.sort_custom(before)
	save["ladder"] = all
	return {"place": of(save, "+" if not r.with.is_empty() else "").find(r) + 1, "was": was}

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
	var others: Array = (raw.with if raw.get("with") is Array else []).filter(func(c: Variant) -> bool: return ClassData.CLASSES.has(c)).slice(0, 3)
	return {"cls": raw.cls, "level": int(raw.level), "time": float(raw.time), "falls": maxi(int(raw.falls), 0), "build": b if b == "dream" or RelicsData.SETS.has(b) else "", "with": others, "day": str(raw.get("day", "")).left(10)}

## signed: every line must bear its signature. (Lines from before there were any are signed now, once.)
static func clean_all(raw: Variant, signed: bool = true) -> Array:
	var d := {"ladder": []}
	if raw is Array: for q in raw:
		var r := clean(q)
		if not r.is_empty():
			r["sig"] = signature(r)
			if signed and q.get("sig") != r.sig: r = {}
		var was := best(d, r.cls, r.level, r.with) if not r.is_empty() else 0.0
		if r.is_empty() or was > 0.0 and was <= r.time: continue
		d.ladder = d.ladder.filter(func(o: Dictionary) -> bool: return not same(o, r.cls, r.level, r.with)) + [r]
	(d.ladder as Array).sort_custom(before)
	return d.ladder
