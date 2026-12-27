class_name ItemData
extends RefCounted
## One item, a thing of its own: {"id": what it is (RelicsData), "uid": its name in the chest, "level": int, "rank": 0, 1 ancient, 2 primal,
## "lines": [[stat, quality 0-100, demonic 0/1], ...], "sealed": bool, "wagered": true if its stats were thrown again, "new": true till looked at,
## "made": {one of its fixed stats: [what the Wager Table has made of it, its quality]},
## "offer": {"at": the place, "new": [[stat, quality], ...]} what has been thrown for it there and waits to be chosen}.
## The relic itself gives its fixed stats, set and power; the lines are this copy's own luck. Values are worked out from the quality every
## time, so ranges can be retuned without touching anyone's items. total() is the only place that adds it all up.

const LINES: Dictionary = {"common": 1, "rare": 2, "epic": 4, "legendary": 3, "set": 3}      ## how many stats are rolled on it
const WORTH: Dictionary = {"common": 0.8, "rare": 1.0, "epic": 1.2, "legendary": 1.0, "set": 1.0}      ## and how strong they are
## Ancient and primal: only what is great, and all its stats with it. more: lines beyond its three. A primal's are always perfect.
const RANKS: Array[Dictionary] = [{"name": "", "mult": 1.0, "more": 0, "shards": 1.0}, {"name": "Ancient", "mult": 1.5, "more": 1, "shards": 4.0}, {"name": "Primal", "mult": 2.2, "more": 2, "shards": 20.0}]
const RANK_COLOR: Array[Color] = [Color.WHITE, Color(1.0, 0.82, 0.36), Color(1.0, 0.24, 0.2)]
const DEMON := 2.0                ## a demonic line is worth this much more than a perfect ordinary one's scale

## stat -> lowest and highest roll at item level 0 (they grow with the level like everything else on the item)
const RANGE: Dictionary = {
	"damage": [0.03, 0.08], "crit": [0.02, 0.05], "attack_speed": [0.02, 0.06], "lifesteal": [0.004, 0.012], "thunder": [0.02, 0.06],
	"echo": [0.02, 0.05], "nova": [5.0, 14.0], "burn": [1.0, 4.0], "max_health": [0.04, 0.10], "armor": [0.01, 0.03], "move_speed": [0.02, 0.05],
	"dash_cd": [0.03, 0.08], "dash_dist": [0.05, 0.15], "special_cd": [0.03, 0.08], "special_dmg": [0.06, 0.16], "skill_dmg": [0.05, 0.14],
	"power_gain": [0.06, 0.16], "heal_recv": [0.05, 0.14], "crit_dmg": [0.10, 0.30], "cost_red": [0.02, 0.06], "potion_heal": [0.10, 0.30], "potion_cd": [0.04, 0.10],
}
## which lines a slot can roll: more than a primal has, so that there is always another one to throw for
const POOL: Dictionary = {
	"ring": ["damage", "crit", "attack_speed", "lifesteal", "crit_dmg", "cost_red", "power_gain", "special_cd"],
	"shoulders": ["skill_dmg", "special_cd", "max_health", "armor", "cost_red", "special_dmg", "power_gain"],
	"amulet": ["damage", "crit", "max_health", "skill_dmg", "crit_dmg", "thunder", "echo", "power_gain"],
	"head": ["max_health", "crit", "skill_dmg", "special_cd", "armor", "power_gain", "crit_dmg"],
	"torso": ["max_health", "armor", "heal_recv", "lifesteal", "nova", "skill_dmg", "special_dmg"],
	"arm": ["attack_speed", "damage", "crit", "skill_dmg", "burn", "special_dmg", "crit_dmg"],
	"pants": ["max_health", "potion_heal", "armor", "potion_cd", "heal_recv", "power_gain", "cost_red"],
	"legs": ["move_speed", "dash_cd", "dash_dist", "max_health", "attack_speed", "armor", "heal_recv"],
	"weapon": ["damage", "crit", "attack_speed", "lifesteal", "skill_dmg", "burn", "special_dmg", "crit_dmg"],
}
## What a stat makes of a plain thing's name: before it, after it.
const CALLED: Dictionary = {"damage": ["Cruel", "Ruin"], "crit": ["Keen", "the Eye"], "attack_speed": ["Swift", "the Wasp"], "lifesteal": ["Thirsting", "the Leech"], "thunder": ["Crackling", "Storms"], "echo": ["Twinned", "Echoes"],
	"nova": ["Bursting", "Embers"], "burn": ["Smouldering", "Cinders"], "max_health": ["Stout", "the Ox"], "armor": ["Hardened", "the Tortoise"], "move_speed": ["Fleet", "the Hare"], "dash_cd": ["Nimble", "the Swallow"],
	"dash_dist": ["Bounding", "the Stag"], "special_cd": ["Restless", "the Hourglass"], "special_dmg": ["Dreadful", "Wrath"], "skill_dmg": ["Wise", "the Magus"], "power_gain": ["Humming", "the Spring"], "heal_recv": ["Blessed", "Mercy"],
	"crit_dmg": ["Merciless", "the Headsman"], "cost_red": ["Frugal", "Thrift"], "potion_heal": ["Brewer's", "the Vineyard"], "potion_cd": ["Ready", "the Flask"]}

static func pool(id: String) -> Array:
	return POOL[(RelicsData.get_def(id).kind as String).trim_suffix("_l").trim_suffix("_r")]

## How many lines it is born with.
static func lines_of(id: String, rank: int = 0) -> int:
	return (LINES[RelicsData.get_def(id).rarity] as int) + (RANKS[rank].more as int)

## A new copy. luck: each point is another throw of every quality, the best one kept.
static func roll(rng: RandomNumberGenerator, id: String, level: int, luck: int = 0, rank: int = 0) -> Dictionary:
	var left := pool(id).duplicate()
	var lines: Array = []
	for i in lines_of(id, rank):
		lines.append([left.pop_at(rng.randi() % left.size()), 100 if rank == 2 else quality(rng, luck), 0])
	return {"id": id, "level": level, "rank": rank, "lines": lines, "sealed": false}

static func quality(rng: RandomNumberGenerator, luck: int = 0) -> int:
	var q := rng.randi_range(0, 100)
	for i in luck:
		q = maxi(q, rng.randi_range(0, 100))
	return q

## Is what falls in a rift of this level ancient, or primal? luck: the terms accepted.
static func ancient_odds(level: int, luck: int = 0) -> float:
	return (0.03 if level == 0 else 0.10 + 0.001 * level) * (1.0 + 0.25 * luck)

static func primal_odds(level: int, luck: int = 0) -> float:
	return (0.002 if level == 0 else 0.01 + 0.0002 * level) * (1.0 + 0.25 * luck)

static func rank_roll(rng: RandomNumberGenerator, level: int, luck: int = 0) -> int:
	var x := rng.randf()
	return 2 if x < primal_odds(level, luck) else (1 if x < primal_odds(level, luck) + ancient_odds(level, luck) else 0)

## Anything an item has ever been stored as -> an item. A bare number is a plain copy of that level. id: what it is, if it does not say.
static func of(v: Variant, id: String = "") -> Dictionary:
	if v is Dictionary:
		if id != "" and (v as Dictionary).get("id", "") == "": v["id"] = id
		return v
	return {"id": id, "level": int(v) if (v is int or v is float) else 0, "rank": 0, "lines": [], "sealed": false}

## Untrusted data (a save) -> a clean item. old: from an earlier version, so it is given the lines it is short of.
static func clean(id: String, v: Variant, old: bool) -> Dictionary:
	var it := of(v)
	var great := RelicsData.great(id)
	var out := {"id": id, "level": clampi(int(it.get("level", 0)), 0, RiftData.MAX_LEVEL), "rank": clampi(int(it.get("rank", 0)), 0, 2) if great else 0, "lines": [], "sealed": bool(it.get("sealed", false))}
	if old and not v is Dictionary:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)
		return roll(rng, id, out.level as int)
	if it.get("lines") is Array:
		for l in it.lines as Array:
			if l is Array and (l as Array).size() == 3 and RANGE.has(l[0]) and (out.lines as Array).size() < lines_of(id, out.rank as int) + 1:
				(out.lines as Array).append([str(l[0]), clampi(int(l[1]), 0, 100), clampi(int(l[2]), 0, 1)])
	for k in ["wagered", "new"]: if it.get(k, false): out[k] = true
	if it.get("made") is Dictionary:
		for st in it.made:
			var now: Variant = it.made[st]
			if not (RelicsData.get_def(id).mods as Dictionary).has(st) or not now is Array or (now as Array).size() != 2 or not RANGE.has(now[0]): continue
			if not out.has("made"): out["made"] = {}
			out.made[str(st)] = [str(now[0]), clampi(int(now[1]), 0, 100)]
	if it.get("offer") is Dictionary and not out.sealed:      # paid for, and not yet chosen
		var at: Variant = it.offer.get("at")
		if at is float: at = int(at)
		var thrown: Array = (it.offer.get("new", []) if it.offer.get("new") is Array else []).filter(func(l: Variant) -> bool: return l is Array and (l as Array).size() == 2 and RANGE.has(l[0])).map(func(l: Array) -> Array: return [str(l[0]), clampi(int(l[1]), 0, 100)])
		if thrown.size() == WagerData.THROWN and (at is String and (RelicsData.get_def(id).mods as Dictionary).has(at) or at is int and at >= 0 and at < (out.lines as Array).size() and int(out.lines[at][2]) == 0):
			out["offer"] = {"at": at, "new": thrown}
	if old and not out.sealed:   # from before every item was legendary or of a set: the lines it is short of
		var more := RandomNumberGenerator.new()
		more.seed = hash(id) + 1
		var had: Array = (out.lines as Array).map(func(l: Array) -> String: return l[0] as String)
		for st in pool(id):
			if (out.lines as Array).size() < (LINES.legendary as int) and not had.has(st) and more.randf() < 0.7:
				(out.lines as Array).append([st, quality(more), 0])
	return out

static func level(it: Variant) -> int:
	return int(of(it).level)

static func rank_of(it: Variant) -> int:
	return int(of(it).get("rank", 0))

## How strong this copy's lines are: its level, its worth, its rank.
static func strength(it: Dictionary) -> float:
	return RiftData.item_mult(int(it.level)) * (WORTH.get(RelicsData.get_def(it.get("id", "") as String).get("rarity", ""), 1.0) as float) * (RANKS[rank_of(it)].mult as float)

static func value(line: Array, it: Dictionary) -> float:
	var r: Array = RANGE[line[0]]
	return lerpf(r[0] as float, r[1] as float, int(line[1]) / 100.0) * strength(it) * (DEMON if int(line[2]) == 1 else 1.0)

## Its fixed stats, at this one's level and rank; and what those have become that were thrown again at the Wager Table.
static func own(id: String, it: Variant) -> Dictionary:
	var item := of(it, id)
	var made: Dictionary = item.get("made", {})
	var base := RiftData.item_mods(id, level(item), rank_of(item))
	var out := {}
	for st in base:
		var now: String = made[st][0] if made.has(st) else st
		out[now] = (out.get(now, 0.0) as float) + (value([now, made[st][1], 0], item) * worth(id, st) if made.has(st) else base[st] as float)
	return out

## How much stronger than a rolled one a fixed stat is: what becomes of it stays as strong. (Of a great thing never weaker than a rolled one.)
static func worth(id: String, st: String) -> float:
	return clampf((RelicsData.get_def(id).mods[st] as float) / (RANGE[st][1] as float), 1.0 if RelicsData.great(id) else 0.4, 2.5) if RANGE.has(st) else 1.5

## Everything this copy gives: the relic's own stats, and its lines.
static func total(id: String, it: Variant) -> Dictionary:
	var item := of(it, id)
	var out := own(id, item)
	for l in item.lines as Array:
		out[l[0]] = (out.get(l[0], 0.0) as float) + value(l as Array, item)
	return out

## How good the luck was, 0-100; and one number to compare two copies by.
static func luck_of(it: Variant) -> int:
	var ls: Array = of(it).lines + (of(it).get("made", {}) as Dictionary).values().map(func(l: Array) -> Array: return l + [0])
	if ls.is_empty():
		return 0
	return roundi(ls.reduce(func(a: float, l: Array) -> float: return a + int(l[1]) + (100 if int(l[2]) == 1 else 0), 0.0) / ls.size())

## What it is called: a great thing has its name, a plain one is named after what was rolled on it.
static func title(it: Dictionary) -> String:
	var d := RelicsData.get_def(it.id as String)
	var ls: Array = it.lines
	if RelicsData.great(it.id as String) or ls.is_empty(): return d.name
	if ls.size() == 1: return "%s of %s" % [d.name, CALLED[ls[0][0]][1]]
	return "%s %s of %s" % [CALLED[ls[0][0]][0], d.name, CALLED[ls[1][0]][1]]

## "Ancient Legendary Ring", "Rare Sword".
static func sort_of(it: Dictionary) -> String:
	var d := RelicsData.get_def(it.id as String)
	return "%s%s %s" % [(RANKS[rank_of(it)].name as String) + " " if rank_of(it) > 0 else "", RelicsData.RARITY_NAME[d.rarity], WeaponsData.get_def(d.weapon as String).family if d.weapon != "" else RelicsData.KIND_NAME[d.kind]]

## The colour it is known by.
static func color(it: Dictionary) -> Color:
	return RelicsData.RARITY_COLOR[RelicsData.get_def(it.id as String).rarity]

## What it is worth broken down.
static func shards(it: Dictionary) -> int:
	return roundi((RelicsData.SALVAGE[RelicsData.get_def(it.id as String).rarity] as float) * RiftData.shard_mult(level(it)) * (RANKS[rank_of(it)].shards as float))

## [text, quality, demonic] per line, with the range it was rolled from.
static func describe(it: Variant) -> Array:
	var item := of(it)
	return (item.lines as Array).map(func(l: Array) -> Array: return _told(l, item))

## The same for its fixed stats; quality -1: as it was made.
static func describe_own(it: Dictionary) -> Array:
	var made: Dictionary = it.get("made", {})
	var base := RiftData.item_mods(it.id as String, level(it), rank_of(it))
	return base.keys().map(func(st: String) -> Array: return _told(made[st] + [0], it, worth(it.id as String, st)) if made.has(st) else [RelicsData.describe({st: base[st]}), -1, false])

## What a line would say in that place of it (WagerData.places).
static func says_at(it: Dictionary, p: Variant, l: Array) -> Array:
	return _told(l, it, 1.0 if p is int else worth(it.id as String, p as String))

static func _told(l: Array, item: Dictionary, much: float = 1.0) -> Array:
	var k: float = 1.0 if l[0] in GemData.COUNTS or l[0] == "nova" else 100.0
	return ["%s   [%s - %s]" % [RelicsData.describe({l[0]: value(l, item) * much}), GemData.num(value([l[0], 0, l[2]], item) * much * k), GemData.num(value([l[0], 100, l[2]], item) * much * k)], int(l[1]), int(l[2]) == 1]
