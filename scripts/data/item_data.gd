class_name ItemData
extends RefCounted
## One copy of a relic: {"level": int, "lines": [[stat, quality 0-100, demonic 0/1], ...], "sealed": bool, "wagered": true if he had its lines thrown again}. The relic itself
## (RelicsData) gives its fixed stats, set and power; the lines are this copy's own luck. Values are worked out from the
## quality every time, so ranges can be retuned without touching anyone's items. total() is the only place that adds it all up.

const LINES := 3
const DEMON := 2.0                ## a demonic line is worth this much more than a perfect ordinary one's scale

## stat -> lowest and highest roll at item level 0 (they grow with the level like everything else on the item)
const RANGE: Dictionary = {
	"damage": [0.03, 0.08], "crit": [0.02, 0.05], "attack_speed": [0.02, 0.06], "lifesteal": [0.004, 0.012], "thunder": [0.02, 0.06],
	"echo": [0.02, 0.05], "nova": [5.0, 14.0], "burn": [1.0, 4.0], "max_health": [0.04, 0.10], "armor": [0.01, 0.03], "move_speed": [0.02, 0.05],
	"dash_cd": [0.03, 0.08], "dash_dist": [0.05, 0.15], "special_cd": [0.03, 0.08], "special_dmg": [0.06, 0.16], "skill_dmg": [0.05, 0.14],
	"power_gain": [0.06, 0.16], "heal_recv": [0.05, 0.14], "crit_dmg": [0.10, 0.30], "cost_red": [0.02, 0.06], "potion_heal": [0.10, 0.30], "potion_cd": [0.04, 0.10],
}
## which lines a slot can roll
const POOL: Dictionary = {
	"ring": ["damage", "crit", "attack_speed", "lifesteal", "crit_dmg", "cost_red", "power_gain", "special_cd"],
	"shoulders": ["skill_dmg", "special_cd", "max_health", "armor", "cost_red", "special_dmg"],
	"amulet": ["damage", "crit", "max_health", "skill_dmg", "crit_dmg", "thunder", "echo", "power_gain"],
	"head": ["max_health", "crit", "skill_dmg", "special_cd", "armor", "power_gain"],
	"torso": ["max_health", "armor", "heal_recv", "lifesteal", "nova", "skill_dmg"],
	"arm": ["attack_speed", "damage", "crit", "skill_dmg", "burn", "special_dmg"],
	"pants": ["max_health", "potion_heal", "armor", "potion_cd", "heal_recv", "power_gain"],
	"legs": ["move_speed", "dash_cd", "dash_dist", "max_health", "attack_speed"],
	"weapon": ["damage", "crit", "attack_speed", "lifesteal", "skill_dmg", "burn", "special_dmg", "crit_dmg"],
}

static func pool(id: String) -> Array:
	return POOL[(RelicsData.get_def(id).kind as String).trim_suffix("_l").trim_suffix("_r")]

## A new copy. luck: each point is another throw of every quality, the best one kept.
static func roll(rng: RandomNumberGenerator, id: String, level: int, luck: int = 0) -> Dictionary:
	var left := pool(id).duplicate()
	var lines: Array = []
	for i in LINES:
		lines.append([left.pop_at(rng.randi() % left.size()), quality(rng, luck), 0])
	return {"level": level, "lines": lines, "sealed": false}

static func quality(rng: RandomNumberGenerator, luck: int = 0) -> int:
	var q := rng.randi_range(0, 100)
	for i in luck:
		q = maxi(q, rng.randi_range(0, 100))
	return q

## Anything an item has ever been stored as -> an item. A bare number is a plain copy of that level.
static func of(v: Variant) -> Dictionary:
	if v is Dictionary:
		return v
	return {"level": int(v) if (v is int or v is float) else 0, "lines": [], "sealed": false}

## Untrusted data (a save) -> a clean item. old: from an earlier version, so it is given the lines it is short of.
static func clean(id: String, v: Variant, old: bool) -> Dictionary:
	var it := of(v)
	var out := {"level": clampi(int(it.get("level", 0)), 0, RiftData.MAX_LEVEL), "lines": [], "sealed": bool(it.get("sealed", false))}
	if old and not v is Dictionary:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)
		return roll(rng, id, out.level as int)
	if it.get("lines") is Array:
		var most := LINES
		for l in it.lines as Array:
			if l is Array and (l as Array).size() == 3 and RANGE.has(l[0]) and (out.lines as Array).size() < most + 1:
				(out.lines as Array).append([str(l[0]), clampi(int(l[1]), 0, 100), clampi(int(l[2]), 0, 1)])
	if it.get("wagered", false): out["wagered"] = true
	if old and not out.sealed:   # from before every item was legendary or of a set: the lines it is short of
		var more := RandomNumberGenerator.new()
		more.seed = hash(id) + 1
		var had: Array = (out.lines as Array).map(func(l: Array) -> String: return l[0] as String)
		for st in pool(id):
			if (out.lines as Array).size() < LINES and not had.has(st) and more.randf() < 0.7:
				(out.lines as Array).append([st, quality(more), 0])
	return out

static func level(it: Variant) -> int:
	return int(of(it).level)

static func value(line: Array, lvl: int) -> float:
	var r: Array = RANGE[line[0]]
	return lerpf(r[0] as float, r[1] as float, int(line[1]) / 100.0) * RiftData.item_mult(lvl) * (DEMON if int(line[2]) == 1 else 1.0)

## Everything this copy gives: the relic's own stats at its level, and its lines.
static func total(id: String, it: Variant) -> Dictionary:
	var item := of(it)
	var out := RiftData.item_mods(id, int(item.level))
	for l in item.lines as Array:
		out[l[0]] = (out.get(l[0], 0.0) as float) + value(l as Array, int(item.level))
	return out

## How good the luck was, 0-100; and one number to compare two copies by.
static func luck_of(it: Variant) -> int:
	var ls: Array = of(it).lines
	if ls.is_empty():
		return 0
	return roundi(ls.reduce(func(a: float, l: Array) -> float: return a + int(l[1]) + (100 if int(l[2]) == 1 else 0), 0.0) / ls.size())

## His own copy and one like it found in a run make one item: the higher level, and his lines if he rerolled them at the Wager Table (for
## better or worse) or was luckier with them; else the new ones. So a find never spoils what he has.
static func meet(own: Variant, found: Variant) -> Dictionary:
	var his := of(own)
	var new := of(found)
	var out: Dictionary = (his if his.get("wagered", false) and not his.sealed or luck_of(his) >= luck_of(new) else new).duplicate(true)
	out.level = maxi(int(his.level), int(new.level))
	return out

## [text, quality, demonic] per line, with the range it was rolled from.
static func describe(it: Variant) -> Array:
	var item := of(it)
	var out: Array = []
	for l in item.lines as Array:
		var lo := value([l[0], 0, l[2]], int(item.level))
		var hi := value([l[0], 100, l[2]], int(item.level))
		var k: float = 1.0 if l[0] in GemData.COUNTS or l[0] == "nova" else 100.0
		out.append(["%s   [%s - %s]" % [RelicsData.describe({l[0]: value(l as Array, int(item.level))}), GemData.num(lo * k), GemData.num(hi * k)], int(l[1]), int(l[2]) == 1])
	return out
