class_name Mover
extends RefCounted
## Where the hero has been told to go (right button). A straight line when nothing stands between, else down a breadth-first
## field laid from the goal over the rift's grid. A thing or a foe as the goal is walked up to and handed back when reached.

const NEAR := 10.0                ## close enough to a point
const TOUCH := 62.0               ## close enough to use a thing
const REACH := 90                 ## cells a field is laid out to: farther than any screen
var active: bool = false
var goal: Vector2
var thing: Dictionary = {}        ## what to use on arrival (Room.things, Hub.spots)
var _field := PackedInt32Array()
var _cell := Vector2i(-1, -1)
var _map: RiftMap
var _stuck: float = 0.0
var _last := Vector2.INF

func clear() -> void:
	active = false
	thing = {}
	_stuck = 0.0

func go(p: Player, to: Vector2, what: Dictionary = {}) -> void:
	var rm := p.get_parent() as Room
	goal = rm._free(to) if rm != null else to
	thing = what
	active = true

## The way to go now; ZERO when there (or stuck). `held`: the button is still down, so standing against a wall is no reason to give up.
func step(p: Player, delta: float, held: bool = false) -> Vector2:
	if not active:
		return Vector2.ZERO
	var from := p.global_position
	if from.distance_to(goal) <= (TOUCH if not thing.is_empty() else NEAR):
		var what := thing
		clear()
		if not what.is_empty():
			p.reached.emit(what)
		return Vector2.ZERO
	_stuck = _stuck + delta if from.distance_to(_last) < 40.0 * delta else 0.0
	_last = from
	if _stuck > 0.5 and not held:
		clear()
		return Vector2.ZERO
	return towards(p, goal)

func towards(p: Player, to: Vector2) -> Vector2:
	var from := p.global_position
	var rm := p.get_parent() as Room
	if p.get_parent() is Hub: return (p.get_parent() as Hub).around(from, to)
	if rm == null or _open(rm.map, from, to):
		return (to - from).normalized()
	var c := rm.map.cell_of(to)
	if c != _cell or rm.map != _map or _field[rm.map._i(rm.map.cell_of(from))] < 0:   # another goal, or the field was laid for another start
		_cell = c
		_map = rm.map
		_field = rm.map.flow_from(c, REACH, Rect2i(), rm.map.cell_of(from))
	# down the field a few cells ahead, as far as the straight line stays open: corners are cut, not hugged
	var at := rm.map.cell_of(from)
	var best := (to - from).normalized()
	for i in 7:
		var next := at
		var low: int = _field[rm.map._i(at)] if _field[rm.map._i(at)] >= 0 else 1 << 30
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var v := _field[rm.map._i(at + o)]
			if v >= 0 and v < low:
				low = v
				next = at + o
		if next == at:
			break
		at = next
		var q := rm.map.pos_of(at)
		if i > 0 and not _open(rm.map, from, q):
			break
		best = (q - from).normalized()
	return best

## Open for his whole width, not just for a point.
static func _open(m: RiftMap, a: Vector2, b: Vector2) -> bool:
	var side := (b - a).normalized().orthogonal() * 13.0
	return m.clear_line(a + side, b + side) and m.clear_line(a - side, b - side)
