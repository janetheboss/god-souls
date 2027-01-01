class_name Modifiers
extends RefCounted
## Additive stat container with explicit per-stat caps (single source of truth for stacking limits).

const CAPS: Dictionary = {
	"damage": 8.0, "crit_dmg": 3.0, "attack_speed": 1.5, "range": 0.8, "pierce": 6.0, "crit": 0.75, "lifesteal": 0.15,
	"max_health": 3.0, "move_speed": 0.8, "dash_cd": 0.6, "special_cd": 0.6, "proj_count": 4.0, "burn": 20.0,
	"thunder": 0.5, "echo": 0.4, "nova": 80.0, "ghost": 2.0, "armor": 0.6,   # armor is every damage reduction: one global cap
	"dash_dist": 0.8, "dash_charges": 2.0, "heal_recv": 0.5, "special_dmg": 2.0, "proj_speed": 1.0,
	"minion_dmg": 2.0, "minion_hp": 1.5, "minion_as": 1.0, "minion_ms": 0.6, "summon_dur": 1.0,
	"dmg_full": 1.0, "dmg_marked": 1.0, "dmg_burning": 1.0, "dmg_poisoned": 1.0, "status_dmg": 1.0, "status_dur": 1.0,
	"cost_red": 0.6, "potion_cd": 0.6, "potion_heal": 1.0, "skill_dmg": 3.0, "power_gain": 1.5, "power_regen": 60.0,
	"plain_dmg": 10.0,      # his basic attacks alone, beside everything else
	"guard": 0.55, "might": 200.0,   # what sets give: each multiplies on its own (Player.hurt, WeaponController._dmg)
	"regen": 0.03, "dodge": 0.5, "splash": 1.0,
}

var values: Dictionary = {}
var _layers: Dictionary = {}   ## key -> {stat: amount}: stats lent for a while, each source under its own name
var _lent: Dictionary = {}     ## their sum
var _values2: int = _print({}, {})      ## the fingerprint of all of it, as the game itself has written it

var _touched: bool = false
## Before anything is written: is it still as it was written last?
func _check() -> void: if _values2 != _print(values, _layers): _touched = true
static func _print(v: Dictionary, l: Dictionary) -> int: return hash([v, l, Twin._k])
## Has nobody but the game changed it?
func honest() -> bool:
	return not _touched and _values2 == _print(values, _layers) and _lent.keys().all(func(st: String) -> bool: return is_equal_approx(_lent[st] as float, _layers.values().reduce(func(a: float, l: Dictionary) -> float: return a + (l.get(st, 0.0) as float), 0.0) as float))

func add(stat: String, amount: float) -> void:
	_check()
	values[stat] = (values.get(stat, 0.0) as float) + amount
	_values2 = _print(values, _layers)

func add_all(mods: Dictionary) -> void:
	for k in mods:
		add(k as String, mods[k] as float)

## Replaces everything lent under this name ({} takes it back). Nothing to subtract, so nothing can be left behind.
func set_layer(key: String, mods: Dictionary) -> void:
	_check()
	if mods.is_empty():
		if not _layers.erase(key):
			return
	else:
		_layers[key] = mods.duplicate()
	_lent.clear()
	for k in _layers:
		for st in _layers[k]:
			_lent[st] = (_lent.get(st, 0.0) as float) + (_layers[k][st] as float)
	_values2 = _print(values, _layers)

## The same once more, to try something on.
func copy() -> Modifiers:
	var m := Modifiers.new()
	m.values = values.duplicate()
	m._layers = _layers.duplicate(true)
	m._lent = _lent.duplicate()
	m._values2 = _print(m.values, m._layers)
	return m

## What of a blow gets through to him. Each reduction has its cap, but the two multiply: together they leave at least this much, or whoever has both stands for ever.
const LEAST := 0.28
func through() -> float: return maxf((1.0 - minf(total("armor"), 0.6)) * (1.0 - total("guard")), LEAST)

func layer(key: String) -> Dictionary:
	return _layers.get(key, {})

func total(stat: String) -> float:
	var most: float = CAPS.get(stat, 1000.0)
	if stat == "crit" or stat == "crit_dmg":   # the Witching Hour passes them
		most += _lent.get("past_" + stat, 0.0) as float
	var all := minf((values.get(stat, 0.0) as float) + (_lent.get(stat, 0.0) as float), most)
	if stat == "might": all = (1.0 + all) * (1.0 + (_lent.get("rise", 0.0) as float)) - 1.0      # a whole set in ancient and primal things (RelicsData.RISE): beside what it does
	return (1.0 + all) * (1.0 + (values["own_" + stat] as float)) - 1.0 if values.has("own_" + stat) else all      # Paragon without an end: beside all that is worn, and beside its cap

## The base only: what is lent belongs to whoever lent it.
func clear() -> void:
	_check()
	values.clear()
	_values2 = _print(values, _layers)
