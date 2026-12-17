class_name TreeData
extends RefCounted
## Wager Tree: per-weapon permanent upgrade tiers. Each weapon has 4 tiers (Common, Rare, Epic, Legendary) of 2 nodes.
## A tier opens once any node of the tier before it is owned. Nodes only apply while that weapon is equipped.

const TIER_NAMES: Array[String] = ["Common", "Rare", "Epic", "Legendary"]
const TIER_COST: Array[int] = [50, 120, 260, 520]
const STAT_TEXT: Dictionary = {"damage": "%d%% damage", "range": "%d%% reach", "crit": "%d%% crit chance", "attack_speed": "%d%% attack speed",
	"special_cd": "special cooldown -%d%%", "lifesteal": "heal %d%% of damage dealt", "max_health": "%d%% max health", "move_speed": "%d%% move speed",
	"dash_cd": "dash cooldown -%d%%", "burn": "%d burn damage/s", "pierce": "pierce +%d", "proj_count": "+%d projectile", "armor": "-%d%% damage taken"}

## weapon -> 4 tiers x 2 nodes of [name, mods]
const NODES: Dictionary = {
	"sword": [
		[["Honed Edge", {"damage": 0.05}], ["Steady Grip", {"crit": 0.03}]],
		[["Wide Arc", {"range": 0.08}], ["Quick Hands", {"attack_speed": 0.06}]],
		[["Oath Sworn", {"crit": 0.06, "damage": 0.05}], ["Bloodied Steel", {"lifesteal": 0.015}]],
		[["Kingslayer", {"damage": 0.12}], ["Oathbreaker's Fury", {"attack_speed": 0.08, "crit": 0.05}]]],
	"spear": [
		[["Longer Haft", {"range": 0.06}], ["Fatepiercer Tip", {"damage": 0.05}]],
		[["Skewer", {"special_cd": 0.12}], ["Braced Stance", {"crit": 0.05}]],
		[["Impaler", {"damage": 0.10}], ["Reaching Thrust", {"range": 0.10, "attack_speed": 0.04}]],
		[["Heaven's Lance", {"damage": 0.10, "range": 0.10}], ["Dragon Pierce", {"crit": 0.08, "special_cd": 0.12}]]],
	"hammer": [
		[["Heavy Head", {"damage": 0.06}], ["Iron Haft", {"max_health": 0.05}]],
		[["Tremor", {"special_cd": 0.12}], ["Momentum", {"attack_speed": 0.06}]],
		[["Worldender Weight", {"range": 0.10, "damage": 0.06}], ["Quake Rhythm", {"special_cd": 0.15, "move_speed": 0.03}]],
		[["Cataclysm", {"damage": 0.14, "special_cd": 0.10}], ["Titan's Blood", {"lifesteal": 0.02, "max_health": 0.08}]]],
	"bow": [
		[["Sharpened Heads", {"damage": 0.06}], ["Fletcher's Eye", {"crit": 0.04}]],
		[["Piercing Shaft", {"pierce": 1}], ["Quick Draw", {"attack_speed": 0.07}]],
		[["Hunter's Mark", {"crit": 0.07, "damage": 0.05}], ["Windrunner", {"move_speed": 0.05, "dash_cd": 0.08}]],
		[["Twin Nock", {"proj_count": 1}], ["Starfall Volley", {"damage": 0.12, "pierce": 1}]]],
	"gun": [
		[["Hot Rounds", {"damage": 0.06}], ["Steady Aim", {"crit": 0.04}]],
		[["Rapid Cycle", {"attack_speed": 0.07}], ["Armor Piercing", {"pierce": 1}]],
		[["Hollow Point", {"damage": 0.08, "crit": 0.04}], ["Dodge Roll", {"dash_cd": 0.10}]],
		[["Double Barrel", {"proj_count": 1}], ["Demon's Marksman", {"damage": 0.12, "crit": 0.06}]]],
	"daggers": [
		[["Razor Edge", {"damage": 0.05}], ["Light Step", {"move_speed": 0.04}]],
		[["Flurry Rhythm", {"attack_speed": 0.08}], ["Shadow Step", {"dash_cd": 0.10}]],
		[["Night Fangs", {"crit": 0.07, "damage": 0.04}], ["Venom Coat", {"burn": 3.0}]],
		[["Reaper's Kiss", {"damage": 0.10, "lifesteal": 0.02}], ["Apex Reap", {"attack_speed": 0.10, "crit": 0.06}]]],
	"claws": [
		[["Sharpened Talons", {"damage": 0.05}], ["Feral Pace", {"move_speed": 0.04}]],
		[["Rending Strikes", {"attack_speed": 0.07}], ["Cinder Claws", {"burn": 3.0}]],
		[["Bloodthirst", {"lifesteal": 0.02}], ["Savage Combo", {"damage": 0.08, "crit": 0.04}]],
		[["Wildfire", {"burn": 6.0, "damage": 0.06}], ["Apex Predator", {"attack_speed": 0.10, "lifesteal": 0.015}]]],
	"whip": [
		[["Barbed Links", {"damage": 0.05}], ["Long Reach", {"range": 0.06}]],
		[["Hooked Pull", {"special_cd": 0.12}], ["Lash Rhythm", {"attack_speed": 0.06}]],
		[["Living Chain", {"range": 0.10, "damage": 0.05}], ["Soul Siphon", {"lifesteal": 0.015}]],
		[["Chain of Ruin", {"damage": 0.12, "special_cd": 0.10}], ["Leviathan Coil", {"range": 0.12, "crit": 0.06}]]],
}

static func node_id(weapon: String, tier: int, slot: int) -> String:
	return "%s_%d_%d" % [weapon, tier, slot]

static func node(weapon: String, tier: int, slot: int) -> Array:
	return ((NODES[weapon] as Array)[tier] as Array)[slot] as Array

static func is_node(id: String) -> bool:
	var p := id.split("_")
	if p.size() != 3 or not NODES.has(p[0]) or not (p[1].is_valid_int() and p[2].is_valid_int()):
		return false
	return int(p[1]) >= 0 and int(p[1]) < 4 and int(p[2]) >= 0 and int(p[2]) < 2

static func describe(mods: Dictionary) -> String:
	var parts: Array[String] = []
	for k in mods:
		var v: float = mods[k]
		var pct: bool = not (k in ["burn", "pierce", "proj_count"])
		parts.append((STAT_TEXT[k] as String) % (int(round(v * 100.0)) if pct else int(v)))
		if k == "damage" or k == "range" or k == "crit" or k == "attack_speed" or k == "max_health" or k == "move_speed":
			parts[-1] = "+" + parts[-1]
	return ", ".join(parts)

## True when `owned` (an Array of node ids) lets the player buy a node of this tier.
static func tier_open(owned: Array, weapon: String, tier: int) -> bool:
	return tier == 0 or owned.has(node_id(weapon, tier - 1, 0)) or owned.has(node_id(weapon, tier - 1, 1))

## Sum of a weapon's owned node mods.
static func mods_for(owned: Array, weapon: String) -> Dictionary:
	var out: Dictionary = {}
	for t in 4:
		for s in 2:
			if owned.has(node_id(weapon, t, s)):
				for k in node(weapon, t, s)[1] as Dictionary:
					out[k] = (out.get(k, 0.0) as float) + ((node(weapon, t, s)[1] as Dictionary)[k] as float)
	return out
