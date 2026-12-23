class_name GemData
extends RefCounted
## The gem webs: one per weapon, 49 sockets each. Six arms run out from the heart; every arm holds small gems (one stat), a
## notable gem (two stats) and ends in a great gem (a power of its own). Rings of small gems join neighbouring arms, so the
## web can be crossed as well as climbed. A gem can be set once it touches one that is already set, then upgraded with shards.
## Ids: "c" the heart; "a<arm>_<1-6>" along an arm (3 = notable, 6 = great); "r<arm>" inner ring, "o<arm>" outer ring.

const STAT_TEXT: Dictionary = {"damage": "%s%% damage", "range": "%s%% reach", "crit": "%s%% crit chance", "attack_speed": "%s%% attack speed",
	"special_cd": "ability cooldowns -%s%%", "potion_cd": "potion cooldown -%s%%", "potion_heal": "%s%% potion healing", "crit_dmg": "%s%% critical damage", "cost_red": "ability cost -%s%%", "lifesteal": "heal %s%% of damage dealt", "max_health": "%s%% max health", "move_speed": "%s%% move speed",
	"dash_cd": "dash cooldown -%s%%", "burn": "%s burn damage/s", "pierce": "pierce +%s", "proj_count": "+%s projectile", "armor": "-%s%% damage taken",
	"special_dmg": "%s%% damage of E and R", "dash_dist": "%s%% dash distance", "heal_recv": "%s%% healing received", "proj_speed": "%s%% projectile speed",
	"skill_dmg": "%s%% ability damage", "power_gain": "%s%% Power gained"}
const PLUS: Array[String] = ["damage", "range", "crit", "attack_speed", "max_health", "move_speed", "special_dmg", "dash_dist", "heal_recv", "proj_speed", "skill_dmg", "power_gain", "potion_heal", "crit_dmg"]
const COUNTS: Array[String] = ["burn", "pierce", "proj_count"]

## stat -> the gem that carries it, its colour, and what one rank of a small gem gives
const GEMS: Dictionary = {
	"damage": ["Ruby", Color(0.95, 0.18, 0.2), 0.02], "crit": ["Topaz", Color(1.0, 0.78, 0.25), 0.008],
	"attack_speed": ["Citrine", Color(1.0, 0.92, 0.45), 0.012], "range": ["Jade", Color(0.35, 0.8, 0.5), 0.012],
	"max_health": ["Garnet", Color(0.7, 0.12, 0.25), 0.03], "armor": ["Onyx", Color(0.5, 0.52, 0.6), 0.008],
	"lifesteal": ["Bloodstone", Color(0.75, 0.1, 0.15), 0.0015], "move_speed": ["Aquamarine", Color(0.4, 0.9, 0.95), 0.008],
	"dash_cd": ["Moonstone", Color(0.82, 0.86, 1.0), 0.012], "special_cd": ["Sapphire", Color(0.25, 0.45, 1.0), 0.012],
	"special_dmg": ["Amethyst", Color(0.68, 0.35, 1.0), 0.03], "burn": ["Fire Opal", Color(1.0, 0.5, 0.15), 0.6],
	"heal_recv": ["Rose Quartz", Color(1.0, 0.6, 0.72), 0.015], "proj_speed": ["Zircon", Color(0.6, 0.85, 1.0), 0.02], "skill_dmg": ["Tanzanite", Color(0.45, 0.4, 1.0), 0.025],
	"power_gain": ["Peridot", Color(0.65, 0.95, 0.35), 0.03],
}

## weapon -> six arms: [great gem's name, its power, value per rank, stat of the arm, second stat, notable gem's name]
const ARMS: Dictionary = {
	"sword": [["Windcutter", "sp_windcut", 0.16, "damage", "range", "Edge of the Oath"], ["Vengeance", "sp_riposte", 0.22, "armor", "max_health", "Shieldless"],
		["Dawnlight", "sp_radiance", 0.13, "crit", "damage", "Clear Sight"], ["Stormcall", "thunder", 0.03, "attack_speed", "crit", "Quick Wrist"],
		["Second Self", "echo", 0.03, "special_dmg", "special_cd", "Turning Steel"], ["Blood Oath", "lifesteal", 0.005, "max_health", "lifesteal", "Unbroken"]],
	"spear": [["Barbed Point", "sp_barbs", 1.0, "damage", "crit", "Serrated Head"], ["Far Reach", "sp_reach", 0.08, "range", "damage", "Long Ash"],
		["Never Misses", "sp_gungnir", 0.17, "attack_speed", "range", "Swaying Guard"], ["Heavenfall", "thunder", 0.03, "special_dmg", "special_cd", "Braced Charge"],
		["Shade Lancer", "ghost", 0.2, "move_speed", "dash_cd", "Light Step"], ["Stone Stance", "armor", 0.012, "max_health", "armor", "Planted Heel"]],
	"hammer": [["Faultline", "sp_quake", 0.12, "damage", "range", "Dead Weight"], ["Sundering", "sp_sunder", 0.018, "attack_speed", "damage", "Loose Grip"],
		["Thunderhead", "sp_storm", 0.7, "special_dmg", "special_cd", "Rolling Echo"], ["Shatter", "nova", 7.0, "crit", "damage", "Stone Splitter"],
		["Iron Skin", "armor", 0.014, "armor", "max_health", "Anvil"], ["Aftershock", "echo", 0.028, "max_health", "heal_recv", "Slow Heart"]],
	"bow": [["Splinter", "sp_split", 0.09, "damage", "proj_speed", "Heavy Fletching"], ["Hunter's Mark", "sp_mark", 0.09, "crit", "damage", "Steady Breath"],
		["Plague Arrow", "sp_plague", 1.3, "attack_speed", "crit", "Loose Fingers"], ["Skewer", "pierce", 0.4, "special_dmg", "special_cd", "Full Draw"],
		["Windrunner", "dash_dist", 0.05, "move_speed", "dash_cd", "Soft Boots"], ["Chain Lightning", "thunder", 0.03, "max_health", "armor", "Bark Skin"]],
	"gun": [["Thunderbolt", "sp_bolt", 0.28, "damage", "crit", "Hot Load"], ["Static Charge", "sp_static", 0.33, "attack_speed", "damage", "Oiled Cylinder"],
		["Turning Disc", "sp_chakra", 3.2, "special_dmg", "special_cd", "Fanned Hammer"], ["Ricochet", "echo", 0.03, "crit", "proj_speed", "Cold Eye"],
		["Powder Burst", "nova", 7.0, "move_speed", "dash_cd", "Quick Feet"], ["Punch Through", "pierce", 0.4, "max_health", "armor", "Lined Coat"]],
	"daggers": [["Executioner", "sp_execute", 0.33, "damage", "crit", "Thin Blades"], ["First Blood", "sp_mistletoe", 0.45, "crit", "damage", "Unseen"],
		["The Answer", "sp_answer", 0.33, "dash_cd", "move_speed", "Between Heartbeats"], ["Flurry", "echo", 0.03, "attack_speed", "special_cd", "Blur"],
		["Drinker", "lifesteal", 0.005, "lifesteal", "max_health", "Red Thirst"], ["Death Bloom", "nova", 6.0, "special_dmg", "attack_speed", "Whirling Pair"]],
	"claws": [["Frenzy", "sp_frenzy", 0.013, "attack_speed", "damage", "Hot Blood"], ["Maul", "sp_maul", 0.14, "damage", "crit", "Same Wound Twice"],
		["Chimera's Breath", "sp_chimera", 2.0, "burn", "damage", "Ember Claws"], ["Pack Spirit", "ghost", 0.2, "move_speed", "dash_cd", "Long Stride"],
		["Feast", "lifesteal", 0.005, "max_health", "lifesteal", "Thick Hide"], ["Rending Storm", "thunder", 0.03, "special_dmg", "special_cd", "High Leap"]],
}
const MAX_RANK := 5
const COST: Dictionary = {"heart": 20, "small": 25, "notable": 70, "great": 200}   ## first rank; each later one costs more
const RING_STATS: Array[String] = ["max_health", "skill_dmg", "armor", "crit", "power_gain", "damage"]

static var _webs: Dictionary = {}

## The whole web of a weapon: id -> {id, name, kind, color, mods (per rank), pos (unit web, y down), links}.
static func web(weapon: String) -> Dictionary:
	if _webs.has(weapon):
		return _webs[weapon]
	var out: Dictionary = {}
	var arms: Array = ARMS[weapon]
	var turn := WeaponsData.ORDER.find(weapon) * 0.16 - 0.5     # every weapon's web is twisted its own way
	var curl := 0.16 + 0.05 * (WeaponsData.ORDER.find(weapon) % 3)
	var add := func(id: String, name: String, kind: String, color: Color, mods: Dictionary, pos: Vector2, links: Array) -> void:
		out[id] = {"id": id, "name": name, "kind": kind, "color": color, "mods": mods, "pos": pos, "links": links}
	add.call("c", "Heart of the %s" % (WeaponsData.get_def(weapon).name as String), "heart", Color(1.0, 0.85, 0.5), {"damage": 0.01, "max_health": 0.01}, Vector2.ZERO, [])
	for i in 6:
		var a: Array = arms[i]
		var s1: String = a[3]
		var s2: String = a[4]
		var ang := func(r: float, off: float) -> Vector2: return Vector2.from_angle(TAU * i / 6.0 + turn + curl * r * 2.0 + off) * r
		var small := func(s: String) -> Array: return [GEMS[s][0] as String, "small", GEMS[s][1] as Color, {s: GEMS[s][2] as float}]
		var g1: Array = small.call(s1)
		var g2: Array = small.call(s2)
		add.call("a%d_1" % i, g1[0], g1[1], g1[2], g1[3], ang.call(0.2, 0.0), ["c"])
		add.call("a%d_2" % i, g2[0], g2[1], g2[2], g2[3], ang.call(0.36, 0.0), ["a%d_1" % i])
		add.call("a%d_3" % i, a[5], "notable", (GEMS[s1][1] as Color).lightened(0.15), {s1: (GEMS[s1][2] as float) * 1.6, s2: (GEMS[s2][2] as float) * 1.2} if s1 != s2 else {s1: (GEMS[s1][2] as float) * 2.6}, ang.call(0.53, 0.0), ["a%d_2" % i])
		add.call("a%d_4" % i, g1[0], g1[1], g1[2], g1[3], ang.call(0.72, -0.13), ["a%d_3" % i])
		add.call("a%d_5" % i, g2[0], g2[1], g2[2], g2[3], ang.call(0.72, 0.13), ["a%d_3" % i])
		add.call("a%d_6" % i, a[0], "great", Color(1.0, 0.6, 0.2), {a[1]: a[2]}, ang.call(0.93, 0.0), ["a%d_4" % i, "a%d_5" % i])
	for i in 6:
		var j := (i + 1) % 6
		var rs: String = RING_STATS[i]
		var os: String = RING_STATS[(i + 3) % 6]
		var mid := func(x: String, y: String, r: float) -> Vector2: return ((out[x].pos as Vector2).normalized() + (out[y].pos as Vector2).normalized()).normalized() * r
		add.call("r%d" % i, GEMS[rs][0], "small", GEMS[rs][1], {rs: GEMS[rs][2]}, mid.call("a%d_2" % i, "a%d_2" % j, 0.37), ["a%d_2" % i, "a%d_2" % j])
		add.call("o%d" % i, GEMS[os][0], "small", GEMS[os][1], {os: GEMS[os][2]}, mid.call("a%d_5" % i, "a%d_4" % j, 0.74), ["a%d_5" % i, "a%d_4" % j])
	out.a4_3.mods["potion_cd"] = 0.05   # arms 1-4 hold the runes of Q W E R (SkillsData), the last two his potion and his dash
	out.a4_3.mods["potion_heal"] = 0.06
	out.a5_3.mods["dash_cd"] = (out.a5_3.mods.get("dash_cd", 0.0) as float) + 0.05
	for id in out:   # links both ways
		for l in out[id].links as Array:
			if not (out[l].links as Array).has(id):
				(out[l].links as Array).append(id)
	_webs[weapon] = out
	return out

static func cost(weapon: String, id: String, rank: int) -> int:
	return roundi((COST[web(weapon)[id].kind] as int) * pow(rank + 1, 1.6))

## May this gem take its next rank? set_gems: id -> rank.
static func can_set(weapon: String, set_gems: Dictionary, id: String) -> bool:
	var w := web(weapon)
	if not w.has(id) or int(set_gems.get(id, 0)) >= MAX_RANK:
		return false
	return id == "c" or set_gems.has(id) or (w[id].links as Array).any(func(l: String) -> bool: return set_gems.has(l))

## Buys one rank if it is allowed and paid for.
static func buy(save: Dictionary, weapon: String, id: String) -> bool:
	var all: Dictionary = save.gems
	var mine: Dictionary = all.get(weapon, {})
	if not can_set(weapon, mine, id):
		return false
	var c := cost(weapon, id, int(mine.get(id, 0)))
	if (save.shards as int) < c:
		return false
	save.shards = (save.shards as int) - c
	mine[id] = int(mine.get(id, 0)) + 1
	all[weapon] = mine
	return true

## Sum of everything set in a weapon's web.
static func mods_for(set_gems: Dictionary, weapon: String) -> Dictionary:
	var out: Dictionary = {}
	var w := web(weapon)
	for id in set_gems:
		if w.has(id):
			var m: Dictionary = w[id].mods
			for k in m:
				out[k] = (out.get(k, 0.0) as float) + (m[k] as float) * int(set_gems[id])
	return out

static func num(v: float) -> String:
	return String.num(v, 1).trim_suffix(".0")

static func describe(mods: Dictionary) -> String:
	var parts: Array[String] = []
	for k in mods:
		var v: float = mods[k]
		var s := (STAT_TEXT[k] as String) % num(v if k in COUNTS else v * 100.0)
		parts.append("+" + s if k in PLUS else s)
	return ", ".join(parts)
