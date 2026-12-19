class_name Modifiers
extends RefCounted
## Additive stat container with explicit per-stat caps (single source of truth for stacking limits).

const CAPS: Dictionary = {
	"damage": 5.0, "attack_speed": 1.0, "range": 0.8, "pierce": 6.0, "crit": 0.75, "lifesteal": 0.15,
	"max_health": 3.0, "move_speed": 0.5, "dash_cd": 0.6, "special_cd": 0.6, "proj_count": 4.0, "burn": 20.0,
	"thunder": 0.5, "echo": 0.4, "nova": 80.0, "ghost": 2.0, "armor": 0.6,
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
