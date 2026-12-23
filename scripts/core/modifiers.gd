class_name Modifiers
extends RefCounted
## Additive stat container with explicit per-stat caps (single source of truth for stacking limits).

const CAPS: Dictionary = {
	"damage": 5.0, "attack_speed": 1.0, "range": 0.8, "pierce": 6.0, "crit": 0.75, "lifesteal": 0.15,
	"max_health": 3.0, "move_speed": 0.5, "dash_cd": 0.6, "special_cd": 0.6, "proj_count": 4.0, "burn": 20.0,
	"thunder": 0.5, "echo": 0.4, "nova": 80.0, "ghost": 2.0, "armor": 0.6,   # armor is every damage reduction: one global cap
	"dash_dist": 0.8, "dash_charges": 2.0, "heal_recv": 0.5, "parry_win": 1.0, "special_dmg": 2.0, "proj_speed": 1.0, "area_dmg": 1.0,
	"minion_dmg": 2.0, "minion_hp": 1.5, "minion_as": 1.0, "minion_ms": 0.6, "summon_dur": 1.0, "summon_cdr": 0.5,
	"dmg_full": 1.0, "dmg_marked": 1.0, "dmg_burning": 1.0, "dmg_poisoned": 1.0, "status_dmg": 1.0, "status_dur": 1.0,
	"potion_cd": 0.6, "potion_heal": 1.0, "skill_dmg": 3.0, "power_gain": 1.5,
	"rage_gain": 1.0, "meter_gain": 1.0, "shock_dmg": 2.0, "wave_dmg": 3.0,
}

var values: Dictionary = {}

func add(stat: String, amount: float) -> void:
	values[stat] = (values.get(stat, 0.0) as float) + amount

func add_all(mods: Dictionary) -> void:
	for k in mods:
		add(k as String, mods[k] as float)

func total(stat: String) -> float:
	return minf(values.get(stat, 0.0) as float, CAPS.get(stat, 1000.0) as float)

func clear() -> void:
	values.clear()
