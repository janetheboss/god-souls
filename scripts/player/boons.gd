class_name Boons
extends Node
## What the Burning Tree gives instead of a thing, and nothing else in a rift does: for the whole run, and the same one again adds up. Each multiplies on its own, so that it is worth
## what it says whatever he wears.
const BLESSINGS: Dictionary = {
	"might": {"word": "MIGHT", "says": "20% more damage", "by": 0.2, "icon": "stat_damage", "col": Color(1.0, 0.4, 0.22)},
	"haste": {"word": "HASTE", "says": "15% faster feet and hands", "by": 0.15, "icon": "stat_move_speed", "col": Color(0.4, 1.0, 0.55)},
	"life": {"word": "LIFE", "says": "25% more life, and all of it back", "by": 0.25, "icon": "stat_max_health", "col": Color(1.0, 0.3, 0.38)},
	"insight": {"word": "INSIGHT", "says": "spells ready 15% sooner", "by": 0.15, "icon": "stat_special_cd", "col": Color(0.55, 0.75, 1.0)},
}

var player: Player
var blessed: Dictionary = {}   ## blessing -> how often

func bless(kind: String) -> void:
	var b: Dictionary = BLESSINGS[kind]
	blessed[kind] = (blessed.get(kind, 0) as int) + 1
	player.apply_mods()
	if kind == "life": player.health.heal(player.health.max_health)
	Sfx.play("boon")
	Fx.ring(player.get_parent(), player.global_position, 210.0, b.col as Color, 0.8)
	Fx.burst(player.get_parent(), player.global_position, b.col as Color, 30, 140.0)
	Fx.popup(player.get_parent(), player.global_position + Vector2(0, -110), "%s: %s" % [b.word, b.says], (b.col as Color).lightened(0.25), true)

## What a blessing multiplies by (insight: what is left of a cooldown).
func worth(kind: String) -> float:
	var n: int = blessed.get(kind, 0)
	return pow(1.0 - (BLESSINGS[kind].by as float), n) if kind == "insight" else 1.0 + (BLESSINGS[kind].by as float) * n

## How much harder everything of his strikes now.
func times() -> float: return worth("might")
