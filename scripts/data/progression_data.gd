class_name ProgressionData
extends RefCounted
## Economy + permanent progression tuning.

const SHARDS_PER_KILL := 2          ## + floor index
const BOSS_SHARDS := 40             ## + 20 per floor
const DEATH_CONVERSION := 0.5       ## fraction of run shards kept on defeat
const VICTORY_CONVERSION := 1.0
const VICTORY_BONUS := 150
const SAVE_VERSION := 1

const PERM: Dictionary = {
	"vitality": {"name": "Vitality", "desc": "+8% max health per level", "stat": "max_health", "per": 0.08, "max": 5, "cost": 40, "growth": 1.6},
	"might": {"name": "Might", "desc": "+4% damage per level", "stat": "damage", "per": 0.04, "max": 5, "cost": 60, "growth": 1.7},
	"swiftness": {"name": "Swiftness", "desc": "+3% move speed per level", "stat": "move_speed", "per": 0.03, "max": 4, "cost": 50, "growth": 1.6},
	"evasion": {"name": "Evasion", "desc": "Dash cooldown -5% per level", "stat": "dash_cd", "per": 0.05, "max": 4, "cost": 70, "growth": 1.7},
}

static func perm_cost(id: String, level: int) -> int:
	var d: Dictionary = PERM[id]
	return int(round((d["cost"] as int) * pow(d["growth"] as float, level)))
