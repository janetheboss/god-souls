class_name UpgradesData
extends RefCounted
## Upgrade definitions. Stats are additive fractions (damage 0.15 = +15%) except pierce/proj_count/burn (flat).
## weapon == "" means universal. Every mod must change real gameplay (see tests); no visual-only claims.

const MAX_STACKS: Dictionary = {"common": 5, "rare": 3, "epic": 2, "legendary": 1}

# [id, name, rarity, weapon, description, mods, fx]
const LIST: Array = [
	["u_edge", "Whetted Edge", "common", "", "+8% damage", {"damage": 0.08}, "spark"],
	["u_hardy", "Hardy Soul", "common", "", "+10% max health", {"max_health": 0.10}, "heal"],
	["u_stride", "Swift Stride", "common", "", "+6% move speed", {"move_speed": 0.06}, "wind"],
	["u_pulse", "Quickened Pulse", "rare", "", "+10% attack speed", {"attack_speed": 0.10}, "spark"],
	["u_wraith", "Wraith Step", "rare", "", "Dash cooldown -12%", {"dash_cd": 0.12}, "wind"],
	["u_mark", "Killer's Mark", "rare", "", "+8% crit chance (crits deal x2)", {"crit": 0.08}, "crit"],
	["u_blood", "Bloodpact", "epic", "", "Heal 3% of damage dealt", {"lifesteal": 0.03}, "blood"],
	["u_overwhelm", "Overwhelm", "epic", "", "+20% damage", {"damage": 0.20}, "spark"],
	["u_storm", "Stormcaller", "epic", "", "Special cooldown -20%", {"special_cd": 0.20}, "storm"],
	["u_boon", "Wager's Boon", "legendary", "", "+35% damage, +20% max health", {"damage": 0.35, "max_health": 0.20}, "gold"],
	["u_fate", "Fatebreaker", "legendary", "", "+20% crit chance, +15% attack speed", {"crit": 0.20, "attack_speed": 0.15}, "gold"],

	["sword_keen", "Keen Edge", "common", "sword", "+12% damage", {"damage": 0.12}, "slash"],
	["sword_cleave", "Wide Cleave", "rare", "sword", "+15% reach", {"range": 0.15}, "slash"],
	["sword_vow", "Oathbreaker's Vow", "epic", "sword", "+15% crit chance, +10% damage", {"crit": 0.15, "damage": 0.10}, "crit"],
	["sword_king", "Kingslayer", "legendary", "sword", "+30% damage, heal 3% of damage", {"damage": 0.30, "lifesteal": 0.03}, "gold"],

	["spear_haft", "Longer Haft", "common", "spear", "+12% reach", {"range": 0.12}, "thrust"],
	["spear_edge", "Fatepiercer Edge", "rare", "spear", "+18% damage", {"damage": 0.18}, "thrust"],
	["spear_skewer", "Skewer", "epic", "spear", "Special cooldown -25%", {"special_cd": 0.25}, "thrust"],
	["spear_lance", "Heaven's Lance", "legendary", "spear", "+25% damage, +20% reach", {"damage": 0.25, "range": 0.20}, "gold"],

	["hammer_head", "Heavy Head", "common", "hammer", "+15% damage", {"damage": 0.15}, "quake"],
	["hammer_tremor", "Tremor", "rare", "hammer", "Special cooldown -20%", {"special_cd": 0.20}, "quake"],
	["hammer_weight", "Worldender Weight", "epic", "hammer", "+20% reach, +15% damage", {"range": 0.20, "damage": 0.15}, "quake"],
	["hammer_cata", "Cataclysm", "legendary", "hammer", "Special cooldown -30%, +30% damage", {"special_cd": 0.30, "damage": 0.30}, "gold"],

	["bow_heads", "Sharpened Heads", "common", "bow", "+12% damage", {"damage": 0.12}, "arrow"],
	["bow_pierce", "Piercing Shaft", "rare", "bow", "Arrows pierce +1 enemy", {"pierce": 1}, "arrow"],
	["bow_twin", "Twin Nock", "epic", "bow", "Fire +1 arrow per shot", {"proj_count": 1}, "arrow"],
	["bow_volley", "Starfall Volley", "legendary", "bow", "+1 arrow, +2 pierce, +20% damage", {"proj_count": 1, "pierce": 2, "damage": 0.20}, "gold"],

	["gun_loads", "Hot Loads", "common", "gun", "+12% damage", {"damage": 0.12}, "muzzle"],
	["gun_cycle", "Quick Cycling", "rare", "gun", "+15% fire rate", {"attack_speed": 0.15}, "muzzle"],
	["gun_barrel", "Extra Barrel", "epic", "gun", "+1 shot per trigger pull and +1 shotgun pellet", {"proj_count": 1}, "muzzle"],
	["gun_slayer", "Godslayer Rounds", "legendary", "gun", "+35% damage", {"damage": 0.35}, "gold"],

	["dag_honed", "Honed Blades", "common", "daggers", "+15% damage", {"damage": 0.15}, "slash"],
	["dag_flicker", "Flicker", "rare", "daggers", "+15% attack speed", {"attack_speed": 0.15}, "slash"],
	["dag_thirst", "Soulthirst", "epic", "daggers", "Heal 4% of damage dealt", {"lifesteal": 0.04}, "blood"],
	["dag_dance", "Reaper's Dance", "legendary", "daggers", "+25% attack speed, +15% crit chance", {"attack_speed": 0.25, "crit": 0.15}, "gold"],

	["claw_talons", "Sharp Talons", "common", "claws", "+12% damage", {"damage": 0.12}, "claw"],
	["claw_trails", "Searing Trails", "rare", "claws", "Hits burn for 4 damage/sec", {"burn": 4.0}, "fire"],
	["claw_hunger", "Beastfang Hunger", "epic", "claws", "Heal 3% of damage, +10% attack speed", {"lifesteal": 0.03, "attack_speed": 0.10}, "blood"],
	["claw_dragon", "Dragonfang", "legendary", "claws", "Burn +8 damage/sec, +20% damage", {"burn": 8.0, "damage": 0.20}, "gold"],

	["whip_chain", "Longer Chain", "common", "whip", "+15% reach", {"range": 0.15}, "whip"],
	["whip_barbs", "Barbed Links", "rare", "whip", "+18% damage", {"damage": 0.18}, "whip"],
	["whip_bind", "Binding Pull", "epic", "whip", "Special cooldown -25%", {"special_cd": 0.25}, "whip"],
	["whip_ether", "Etherbound", "legendary", "whip", "+25% reach, +25% damage", {"range": 0.25, "damage": 0.25}, "gold"],
]

## Stats each weapon actually honors (used by tests to catch dead upgrades).
const WEAPON_STATS: Dictionary = {
	"sword": ["damage", "range", "crit", "lifesteal"], "spear": ["range", "damage", "special_cd"],
	"hammer": ["damage", "special_cd", "range"], "bow": ["damage", "pierce", "proj_count"],
	"gun": ["damage", "attack_speed", "proj_count"], "daggers": ["damage", "attack_speed", "lifesteal", "crit"],
	"claws": ["damage", "burn", "lifesteal", "attack_speed"], "whip": ["range", "damage", "special_cd"],
}

static var _cache: Dictionary = {}

static func all() -> Dictionary:
	if _cache.is_empty():
		for row in LIST:
			var r: Array = row
			_cache[r[0]] = {"id": r[0], "name": r[1], "rarity": r[2], "weapon": r[3], "desc": r[4], "mods": r[5], "fx": r[6]}
	return _cache

static func get_def(id: String) -> Dictionary:
	return all().get(id, {}) as Dictionary

static func max_stacks(id: String) -> int:
	return MAX_STACKS.get(get_def(id).get("rarity", "common"), 1) as int
