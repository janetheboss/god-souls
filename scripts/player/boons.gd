class_name Boons
extends Node
## What the stones of a rift give whoever touches them (Room._build_stones): at once, for half a minute, without a menu and without a price. It outlasts the
## floor, not the hero.

const SEC := 30.0
const TIMES := 3.0             ## wrath: how much harder all his blows strike
const QUICK := 3.0             ## spring: so many seconds more off every cooldown with each second
const KINDS: Dictionary = {
	"wrath": {"name": "Stone of Wrath", "says": "triple damage", "word": "WRATH", "col": Color(1.0, 0.22, 0.12)},
	"storm": {"name": "Stone of Storms", "says": "lightning all around", "word": "STORM", "col": Color(0.45, 0.66, 1.0)},
	"spring": {"name": "Stone of the Spring", "says": "free, quick spells", "word": "SPRING", "col": Color(0.78, 0.42, 1.0)},
	"mountain": {"name": "Stone of the Mountain", "says": "nothing hurts you", "word": "MOUNTAIN", "col": Color(1.0, 0.82, 0.35)},
	"wind": {"name": "Stone of the Wind", "says": "great speed", "word": "WIND", "col": Color(0.4, 1.0, 0.55), "mods": {"move_speed": 0.5, "attack_speed": 0.4}},
}

var player: Player
var left: Dictionary = {}      ## kind -> seconds
var _beat: float = 0.0

func give(kind: String) -> void:
	var k: Dictionary = KINDS[kind]
	left[kind] = SEC
	player.mods.set_layer("boon_" + kind, k.get("mods", {}) as Dictionary)
	Sfx.play("boon")
	Fx.ring(player.get_parent(), player.global_position, 190.0, k.col as Color, 0.7)
	Fx.burst(player.get_parent(), player.global_position, k.col as Color, 26, 130.0)
	Fx.popup(player.get_parent(), player.global_position + Vector2(0, -110), k.word as String, (k.col as Color).lightened(0.2), true)

func clear() -> void:
	for k in left: player.mods.set_layer("boon_" + (k as String), {})
	left.clear()

## How much harder everything of his strikes now.
func times() -> float: return TIMES if left.has("wrath") else 1.0

func _physics_process(delta: float) -> void:
	if left.is_empty(): return
	if player.health.is_dead(): return clear()
	for k in left.keys():
		left[k] = (left[k] as float) - delta
		if (left[k] as float) > 0.0: continue
		left.erase(k)
		player.mods.set_layer("boon_" + (k as String), {})
	if left.has("mountain"): player.health.grace(0.2)
	if left.has("spring"):
		player.weapons.power = WeaponController.POWER_MAX
		player.skills.cool("*", delta * QUICK)
	_beat -= delta
	if not left.has("storm") or _beat > 0.0: return
	var foe := player.weapons._nearest_target(460.0)
	if foe == null: return
	_beat = 0.4
	player.legend._cast("chain", 5.0, foe.global_position, (foe.global_position - player.global_position).normalized())
