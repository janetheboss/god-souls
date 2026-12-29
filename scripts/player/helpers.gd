class_name Helpers
extends Node
## Those who fight at the hero's side now (HelpersData), whoever called them: a spell, an item or a set. Child of the Player. What they are
## worth to HIM, sets say (LegendFx: per "ally").

var player: Player
var allies: Array[Ally] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()

func call_ally(kind: String, dur: float) -> Ally:
	if allies.size() >= HelpersData.MOST: return null
	var a := Ally.spawn(player.get_parent(), beside(), kind, player, dur * (1.0 + player.mods.total("summon_dur")))
	a.tree_exiting.connect(func() -> void: allies.erase(a))   # every way out (death, timeout, the room freed) leaves the list
	allies.append(a)
	return a

## A place at his side, on his side of the walls.
func beside() -> Vector2:
	var at := player.global_position + Vector2(rng.randf_range(-60, 60), rng.randf_range(-40, 40))
	var rm := player.get_parent() as Room
	return at if rm == null or rm.map.clear_line(player.global_position, at) else player.global_position

## Kinds that hunt in one place of the bar are counted once for a card or a test.
func of_kind(kind: String) -> int:
	return allies.filter(func(a: Ally) -> bool: return is_instance_valid(a) and a.kind == kind).size()

## Does one of them undo the blow that is about to hurt him?
func undone(from: Vector2) -> bool:
	return allies.any(func(a: Ally) -> bool: return is_instance_valid(a) and a.undo(from))

func clear_all() -> void:
	for a in allies.duplicate():
		if is_instance_valid(a): a.queue_free()
	allies.clear()

## More damage to a foe in some state, from plain stats (WeaponController._hit).
func against(t: Node2D) -> float:
	var e := t as Enemy
	if e == null: return 1.0
	var m := player.mods
	return 1.0 + (m.total("dmg_full") if e.health.current >= e.health.max_health else 0.0) + (m.total("dmg_marked") if e.status.has("mark") or e.status.has("curse") else 0.0) \
		+ (m.total("dmg_burning") if e.is_burning() else 0.0) + (m.total("dmg_poisoned") if e.is_poisoned() else 0.0)
