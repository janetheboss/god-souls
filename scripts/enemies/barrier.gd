class_name Barrier
extends StaticBody2D
## A wall an elite raises at the hero's back for a few seconds. One short piece, never two at once, so there is always a way round.

const LEN := 170.0
const LIFE := 3.2
var _t: float = 0.0
var _col: Color
var _ang: float

static func raise(room: Room, at: Vector2, ang: float, col: Color) -> void:
	if room.solid_at(at) or not room.get_tree().get_nodes_in_group("barrier").is_empty():
		return
	if RiftNet.now != null: RiftNet.now.wall(at, ang, col)
	var b := Barrier.new()
	b.position = at
	b._ang = ang
	b._col = col
	b.collision_layer = Room.WALL_LAYER
	b.collision_mask = 0
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(LEN, 24.0)
	c.shape = s
	c.rotation = ang
	c.disabled = true   # it rises first
	b.add_child(c)
	b.add_to_group("barrier")
	room.add_child(b)
	if Fx.solid(room) != null: Auras.teeth(b, Spells.now, Vector2.from_angle(ang), LEN, col, b._up)
	Fx.shake(b, 4.0, 0.2)

func _physics_process(delta: float) -> void:
	var was := _t
	_t += delta
	if was < 0.3 and _t >= 0.3:
		(get_child(0) as CollisionShape2D).disabled = false
	if _t >= LIFE:
		queue_free()
	queue_redraw()

func _up() -> float:
	var s := Stage.seen(_t)
	return clampf(s / 0.3, 0.0, 1.0) * clampf((LIFE - s) / 0.25, 0.0, 1.0)

func _draw() -> void:
	if Fx.solid(get_parent()) != null: return
	var up := _up()
	var d := Vector2.from_angle(_ang)
	var n := 7
	var order: Array = range(n)
	order.sort_custom(func(a: int, b: int) -> bool: return (d * a).y < (d * b).y)
	for i in order:   # broken stone teeth out of the floor
		var p := d * lerpf(-LEN * 0.5 + 12.0, LEN * 0.5 - 12.0, i / (n - 1.0))
		var h := (62.0 + 18.0 * sin(i * 2.7)) * up
		var body := _col.darkened(0.45 + 0.08 * (i % 3))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-16, 9), p + Vector2(-12, -h), p + Vector2(4, -h - 10.0 * up), p + Vector2(15, -h * 0.9), p + Vector2(17, 9)]), body)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-16, 9), p + Vector2(-12, -h), p + Vector2(-2, -h - 5.0 * up), p + Vector2(-4, 9)]), body.lightened(0.18))
		draw_polyline(PackedVector2Array([p + Vector2(-12, -h), p + Vector2(4, -h - 10.0 * up), p + Vector2(15, -h * 0.9)]), _col.lightened(0.3), 2.0)
