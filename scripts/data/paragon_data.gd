class_name ParagonData
extends RefCounted
## Paragon: raw stats for shards, a point at a time, without an end. One board for all five classes; each point makes the next one dearer, whatever it goes into,
## and all of them can be taken back for every shard they cost. In the save: "paragon": {stat: points}.

## Group -> its stats: [key, what it is called, what a point adds, how many points at most (0 = no end)].
## The two without an end multiply on their own, beside whatever is worn, and know no cap (Modifiers.total): "might" and "max_health".
const GROUPS: Dictionary = {
	"Core": [["might", "Might", 0.01, 0], ["max_health", "Vitality", 0.01, 0], ["move_speed", "Movement speed", 0.005, 50], ["power_gain", "Power gained", 0.01, 50]],
	"Offence": [["attack_speed", "Attack speed", 0.002, 50], ["special_cd", "Cooldown reduction", 0.002, 50], ["crit", "Critical chance", 0.001, 50], ["crit_dmg", "Critical damage", 0.01, 50]],
	"Defence": [["armor", "Damage reduction", 0.002, 50], ["dodge", "Dodge chance", 0.001, 50], ["regen", "Life per second", 0.0002, 50], ["heal_recv", "Healing received", 0.005, 50]],
	"Utility": [["splash", "Area damage", 0.01, 50], ["cost_red", "Cheaper spells", 0.002, 50], ["lifesteal", "Life stolen", 0.0002, 50], ["shards", "Shards found", 0.005, 50]]}
const MOST := 100000       ## what a damaged save may hold of one stat without an end
const FIRST := 50          ## shards for the first point
const MORE := 5            ## and so much more for each after it

static func row(stat: String) -> Array:
	for g in GROUPS: for r: Array in GROUPS[g]: if r[0] == stat: return r
	return []

static func points(save: Dictionary, stat: String) -> int: return (save.get("paragon", {}) as Dictionary).get(stat, 0)

## The Paragon level: all points together.
static func level(save: Dictionary) -> int:
	var n := 0
	for v in (save.get("paragon", {}) as Dictionary).values(): n += v as int
	return n

## What n points cost, from the first on.
static func worth(n: int) -> int: return FIRST * n + MORE * n * (n - 1) / 2

static func price(save: Dictionary, many: int = 1) -> int: return worth(level(save) + many) - worth(level(save))

## How many of `many` more points this stat still takes.
static func room(save: Dictionary, stat: String, many: int) -> int:
	var r := row(stat)
	return 0 if r.is_empty() else mini(many, ((r[3] as int) if r[3] > 0 else MOST) - points(save, stat))

## Buys so many points (all of them or none).
static func raise(save: Dictionary, stat: String, many: int = 1) -> bool:
	if many < 1 or room(save, stat, many) < many or (save.shards as int) < price(save, many): return false
	save.shards = (save.shards as int) - price(save, many)
	save.paragon[stat] = points(save, stat) + many
	return true

## A group's points back into shards: the dearest ones, so that nobody ever loses a shard by it. How many shards.
static func take_back(save: Dictionary, group: String) -> int:
	var n := 0
	for r: Array in GROUPS[group]:
		n += points(save, r[0])
		(save.paragon as Dictionary).erase(r[0])
	var back := worth(level(save) + n) - worth(level(save))
	save.shards = (save.shards as int) + back
	return back

static func mods(save: Dictionary) -> Dictionary:
	var out := {}
	for stat in save.get("paragon", {}):
		var r := row(stat)
		if not r.is_empty(): out[("own_" if r[3] == 0 else "") + (stat as String)] = (r[2] as float) * points(save, stat)
	return out

## The board out of a save, whatever stands in it.
static func clean(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary: for g in GROUPS: for r: Array in GROUPS[g]:
		var v: Variant = raw.get(r[0])
		if (v is float and is_finite(v) or v is int) and int(v) > 0: out[r[0]] = mini(int(v), (r[3] as int) if r[3] > 0 else MOST)
	return out
