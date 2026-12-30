class_name GemData
extends RefCounted
## The enhancements of a class's spells, bought with shards at the altar of classes. What is learned: {"bar": [four spell ids], "own": {"<spell>:<0-3>": 1},
## "pick": {spell: 0-3}}. Every one learned, in use or not, makes the class a little stronger for good (EACH). Also the words for every stat.

const COST: Array[int] = [150, 300, 600, 1000]      ## of a spell's first, second... enhancement, whichever it is
const EACH: Dictionary = {"damage": 0.05, "skill_dmg": 0.02, "max_health": 0.025, "crit": 0.005, "armor": 0.0025}

static func fresh(cls: String) -> Dictionary:
	return {"bar": (ClassData.get_def(cls).bar as Array).duplicate(), "own": {}, "pick": {}}

## What this save has learned for a class (made if there is nothing yet).
static func of(save: Dictionary, cls: String) -> Dictionary:
	var all: Dictionary = save.gems
	if not all.has(cls): all[cls] = fresh(cls)
	return all[cls]

static func owned(tree: Dictionary, spell: String) -> int:
	return range(SkillsData.RUNES).filter(func(k: int) -> bool: return (tree.get("own", {}) as Dictionary).has("%s:%d" % [spell, k])).size()

static func has(tree: Dictionary, spell: String, k: int) -> bool:
	return (tree.get("own", {}) as Dictionary).has("%s:%d" % [spell, k])

static func cost(tree: Dictionary, spell: String) -> int:
	return COST[mini(owned(tree, spell), COST.size() - 1)]

## Buys an enhancement if it is paid for; it is the one in use at once.
static func buy(save: Dictionary, cls: String, spell: String, k: int) -> bool:
	var tree := of(save, cls)
	if has(tree, spell, k) or SkillsData.spell(cls, spell).is_empty() or k < 0 or k >= SkillsData.RUNES or (save.shards as int) < cost(tree, spell):
		return false
	save.shards = (save.shards as int) - cost(tree, spell)
	(tree.own as Dictionary)["%s:%d" % [spell, k]] = 1
	(tree.pick as Dictionary)[spell] = k
	return true

## Puts a learned one in use, or takes it out again.
static func pick(save: Dictionary, cls: String, spell: String, k: int) -> void:
	var tree := of(save, cls)
	if not has(tree, spell, k): return
	if int((tree.pick as Dictionary).get(spell, -1)) == k: (tree.pick as Dictionary).erase(spell)
	else: (tree.pick as Dictionary)[spell] = k

## Lays a spell on a place of the bar; if it lies elsewhere already, the two change places.
static func lay(save: Dictionary, cls: String, spell: String, at: int) -> void:
	var bar: Array = of(save, cls).bar
	if SkillsData.spell(cls, spell).is_empty() or spell == SkillsData.DASH[cls] or at < 0 or at >= SkillsData.BAR: return
	var was := bar.find(spell)
	if was >= 0: bar[was] = bar[at]
	bar[at] = spell

## So many of a class's enhancements as a share of all (tests, the bot): the first of every spell, then the second...
static func filled(cls: String, share: float) -> Dictionary:
	var out := fresh(cls)
	var n := roundi(share * SkillsData.of(cls).size() * SkillsData.RUNES)
	for k in SkillsData.RUNES:
		for s in SkillsData.of(cls):
			if n <= 0: return out
			n -= 1
			(out.own as Dictionary)["%s:%d" % [s.id, k]] = 1
			if k == 0: (out.pick as Dictionary)[s.id] = 0
	return out

## (A class with more spells has more to learn, and gets no more for all of it.)
static func mods_for(tree: Dictionary, cls: String) -> Dictionary:
	var out: Dictionary = {}
	var n := (tree.get("own", {}) as Dictionary).size() * minf(13.0 / maxi(SkillsData.of(cls).size(), 1), 1.0)
	if n > 0:
		for k in EACH: out[k] = (EACH[k] as float) * n
	return out

## A tree out of a save, whatever stands in it.
static func clean(cls: String, raw: Variant) -> Dictionary:
	var out := fresh(cls)
	if not raw is Dictionary: return out
	if raw.get("own") is Dictionary:
		for key in raw.own:
			var p := str(key).split(":")
			p[0] = SkillsData.now_called(p[0])
			if p.size() == 2 and not SkillsData.spell(cls, p[0]).is_empty() and p[1].is_valid_int() and int(p[1]) >= 0 and int(p[1]) < SkillsData.RUNES: (out.own as Dictionary)["%s:%d" % [p[0], int(p[1])]] = 1
	if raw.get("pick") is Dictionary:
		for s in raw.pick:
			var id := SkillsData.now_called(str(s))
			if has(out, id, int(raw.pick[s])): (out.pick as Dictionary)[id] = int(raw.pick[s])
	if raw.get("bar") is Array and (raw.bar as Array).size() == SkillsData.BAR:
		var bar: Array = (raw.bar as Array).map(func(s: Variant) -> String: return SkillsData.now_called(str(s)))
		var dash := bar.find(SkillsData.DASH[cls])      # it lay on the bar before Space cast it (30 December 2026): its place goes to the first of the class's own four that is not there yet
		if dash >= 0: bar[dash] = (ClassData.get_def(cls).bar as Array).filter(func(s: String) -> bool: return not bar.has(s))[0]
		if bar.all(func(s: String) -> bool: return not SkillsData.spell(cls, s).is_empty() and bar.count(s) == 1): out.bar = bar
	return out

# --- the words -----------------------------------------------------------------------------------------------------
const STAT_TEXT: Dictionary = {"damage": "%s%% damage", "range": "%s%% reach", "crit": "%s%% crit chance", "attack_speed": "%s%% attack speed",
	"special_cd": "spell cooldowns -%s%%", "potion_cd": "potion cooldown -%s%%", "potion_heal": "%s%% potion healing", "crit_dmg": "%s%% critical damage", "cost_red": "spells cost -%s%%", "lifesteal": "heal %s%% of damage dealt", "max_health": "%s%% max health", "move_speed": "%s%% move speed",
	"dash_cd": "dash cooldown -%s%%", "burn": "%s burn damage/s", "pierce": "pierce +%s", "proj_count": "+%s projectile", "armor": "-%s%% damage taken",
	"special_dmg": "%s%% damage of power and great spells", "dash_dist": "%s%% dash distance", "heal_recv": "%s%% healing received", "proj_speed": "%s%% projectile speed",
	"skill_dmg": "%s%% spell damage", "power_gain": "%s%% Power gained", "power_regen": "%s Power every second", "regen": "%s%% of your life back every second", "guard": "take %s%% less damage", "might": "deal %s%% more damage", "dodge": "%s%% chance to dodge a blow whole", "splash": "%s%% of every spell's damage leaps to those beside"}
const PLUS: Array[String] = ["damage", "range", "crit", "attack_speed", "max_health", "move_speed", "special_dmg", "dash_dist", "heal_recv", "proj_speed", "skill_dmg", "power_gain", "power_regen", "potion_heal", "crit_dmg"]
const COUNTS: Array[String] = ["burn", "pierce", "proj_count", "power_regen"]

static func num(v: float) -> String:
	return String.num(v, 1).trim_suffix(".0")

static func describe(mods: Dictionary) -> String:
	var parts: Array[String] = []
	for k in mods:
		var v: float = mods[k]
		var s := (STAT_TEXT[k] as String).replace("Power", ClassData.fuel.name as String) % num(v if k in COUNTS else v * 100.0)
		parts.append("+" + s if k in PLUS else s)
	return ", ".join(parts)
