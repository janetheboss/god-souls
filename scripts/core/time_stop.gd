class_name TimeStop
extends Node
## Time stands still for everyone but him: foes, their shots and what they have laid on the floor stop where they are, and can be struck.
## A child of the room; however it ends, they go on.

var _left: float = 0.0
var _held: Array = []
var _env: Environment = null

static func begin(rm: Node, sec: float) -> TimeStop:
	for n in rm.get_children():
		if n is TimeStop and not n.is_queued_for_deletion():      # it already stands: longer
			(n as TimeStop)._left = maxf((n as TimeStop)._left, sec)
			return n
	var t := TimeStop.new()
	t._left = sec
	rm.add_child(t)
	for n in rm.get_children():
		if n is Enemy or n is Hazard or n is AoeZone or n is Projectile and (n as Projectile).hostile:
			t._held.append(n)
			(n as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var sp := Fx.solid(rm)
	if sp != null:      # the colour goes out of the world
		t._env = sp.stage.env
		t._env.adjustment_enabled = true
	return t

static func stands(rm: Node) -> bool:
	return rm.get_children().any(func(n: Node) -> bool: return n is TimeStop and not n.is_queued_for_deletion())

func _physics_process(delta: float) -> void:
	_left -= delta
	if _env != null: _env.adjustment_saturation = move_toward(_env.adjustment_saturation, 0.12 if _left > 0.25 else 1.0, delta * 6.0)
	if _left <= 0.0: queue_free()

func _exit_tree() -> void:
	for n in _held: if is_instance_valid(n): (n as Node).process_mode = Node.PROCESS_MODE_INHERIT
	if _env != null:
		_env.adjustment_saturation = 1.0
		_env.adjustment_enabled = false
