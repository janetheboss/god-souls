class_name GemData
extends RefCounted
## The skill trees, one per weapon. From the trunk (the weapon's heart and six basics) hang six branches: the four abilities, the potion
## and the dash. An ability's branch: its mastery, three runes of which one is in use, two passives, and a great power at the end.
## A node can be learned once one it hangs from is, and raised rank by rank with shards.
## Ids: "c" the heart; "f0-5" basics; "s0-3" mastery; "u<i>_<0-2>" runes; "n4" potion, "n5" dash; "p<i>a", "p<i>b" passives; "g<i>" great.
## What is learned is a Dictionary id -> rank, and "pick<i>" -> the rune in use.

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
const RANKS: Dictionary = {"heart": 5, "small": 10, "skill": 10, "rune": 1, "notable": 5, "great": 5}
const COST: Dictionary = {"heart": 20, "small": 22, "skill": 35, "rune": 150, "notable": 70, "great": 200}   ## first rank
const STEEP: Dictionary = {"heart": 1.6, "small": 1.1, "skill": 1.1, "rune": 1.0, "notable": 1.6, "great": 1.6}   ## and how fast the later ones cost more
const NAMES: Dictionary = {"damage": "Might", "crit": "Keen Eye", "attack_speed": "Quick Hands", "range": "Long Reach", "max_health": "Vigour", "armor": "Hardened", "lifesteal": "Blood Thirst",
	"move_speed": "Fleet Foot", "dash_cd": "Light Step", "special_cd": "Swift Mind", "special_dmg": "Great Works", "burn": "Embers", "heal_recv": "Mending", "proj_speed": "True Flight",
	"skill_dmg": "Sorcery", "power_gain": "Wellspring"}
const RING_STATS: Array[String] = ["max_health", "skill_dmg", "armor", "crit", "power_gain", "damage"]

static var _webs: Dictionary = {}

## The whole tree of a weapon: id -> {id, name, kind, color, mods (per rank), icon, pos (0-1 across, 0-1 down), links (what it hangs from)}.
static func web(weapon: String) -> Dictionary:
	if _webs.has(weapon):
		return _webs[weapon]
	var out: Dictionary = {}
	var add := func(id: String, name: String, kind: String, color: Color, mods: Dictionary, icon: String, pos: Vector2, links: Array) -> void:
		out[id] = {"id": id, "name": name, "kind": kind, "color": color, "mods": mods, "icon": icon, "pos": pos, "links": links}
	add.call("c", "Heart of the %s" % (WeaponsData.get_def(weapon).name as String), "heart", Color(1.0, 0.85, 0.5), {"damage": 0.01, "max_health": 0.01}, "weapon", Vector2(0.5, 0.075), [])
	for k in 6:
		var st: String = RING_STATS[k]
		add.call("f%d" % k, NAMES[st], "small", GEMS[st][1], {st: GEMS[st][2]}, "tree/stat_" + st, Vector2([0.09, 0.21, 0.33, 0.67, 0.79, 0.91][k], 0.075), ["c"])
	for i in 6:
		var a: Array = ARMS[weapon][i]
		var s1: String = a[3]
		var s2: String = a[4]
		var x := (i + 0.5) / 6.0
		var root := "s%d" % i if i < 4 else "n%d" % i
		if i < 4:
			var sk: Dictionary = SkillsData.of(weapon)[i]
			add.call(root, sk.name, "skill", sk.col, {}, "skills/" + (sk.id as String), Vector2(x, 0.29), ["c"])
			for r in 3:
				add.call("u%d_%d" % [i, r], (sk.runes as Array)[r].name, "rune", ((sk.runes as Array)[r] as Dictionary).get("col", sk.col), {}, "tree/rune_%s_%d" % [sk.id, r], Vector2(x + (r - 1) * 0.052, 0.475 + (0.03 if r == 1 else 0.0)), [root])
		elif i == 4:
			add.call(root, "The Deep Flask", "notable", Color(0.95, 0.25, 0.3), {"potion_cd": 0.05, "potion_heal": 0.06}, "tree/potion", Vector2(x, 0.29), ["c"])
		else:
			add.call(root, "The Second Step", "notable", Color(0.6, 0.85, 1.0), {"dash_cd": 0.05}, "tree/dash", Vector2(x, 0.29), ["c"])
		add.call("p%da" % i, a[5], "small", GEMS[s1][1], {s1: (GEMS[s1][2] as float) * 1.8}, "tree/stat_" + s1, Vector2(x - 0.038, 0.68), [root])
		add.call("p%db" % i, NAMES[s2], "small", GEMS[s2][1], {s2: (GEMS[s2][2] as float) * 1.6}, "tree/stat_" + s2, Vector2(x + 0.038, 0.68), [root])
		add.call("g%d" % i, a[0], "great", Color(1.0, 0.6, 0.2), {a[1]: a[2]}, "tree/pow_" + (a[1] as String), Vector2(x, 0.89), ["p%da" % i, "p%db" % i])
	_webs[weapon] = out
	return out

static func most(weapon: String, id: String) -> int:
	return RANKS[web(weapon)[id].kind]

static func cost(weapon: String, id: String, rank: int) -> int:
	var k: String = web(weapon)[id].kind
	return roundi((COST[k] as int) * pow(rank + 1, STEEP[k] as float))

## May this node take its next rank? learned: id -> rank.
static func can_set(weapon: String, learned: Dictionary, id: String) -> bool:
	var w := web(weapon)
	if not w.has(id) or int(learned.get(id, 0)) >= most(weapon, id):
		return false
	return id == "c" or learned.has(id) or (w[id].links as Array).any(func(l: String) -> bool: return learned.has(l))

## Every node as far along as `share` (tests, the bot).
static func filled(weapon: String, share: float) -> Dictionary:
	var out: Dictionary = {}
	for id in web(weapon):
		out[id] = maxi(1, roundi(most(weapon, id) * share))
	return out

## Puts a learned rune in use.
static func pick(save: Dictionary, weapon: String, id: String) -> void:
	var mine: Dictionary = (save.gems as Dictionary).get(weapon, {})
	if id.begins_with("u") and mine.has(id):
		mine["pick" + id.substr(1, 1)] = int(id.substr(3, 1))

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
	pick(save, weapon, id)   # a rune just learned is the one in use
	return true

## Shards a tree from before the rework had cost: small 25, notable 70, great 200, heart 20.
static func old_worth(raw: Dictionary) -> int:
	var sum := 0
	for id in raw:
		var t := str(id)
		var base := 20 if t == "c" else (70 if t.ends_with("_3") else (200 if t.ends_with("_6") else 25))
		for r in clampi(int(raw[id]), 0, 5):
			sum += roundi(base * pow(r + 1, 1.6))
	return sum

## Sum of everything learned in a weapon's tree.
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
