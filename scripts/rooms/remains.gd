class_name Remains
extends Node2D
## What a slain foe leaves on the floor: a pool, spatter and its body lying where it fell. Drawn once and never again, so a
## battlefield costs nothing; the room keeps the last MOST of them.

const MOST := 45
var _info: Dictionary
var _col: Color
var _r: float
var _seed: int

static func leave(room: Room, at: Vector2, info: Dictionary, foe_col: Color, r: float) -> void:
	if room == null:
		return
	var n := Remains.new()
	n._info = info.duplicate()
	n._col = Color(0.3, 0.015, 0.015).lerp(foe_col.darkened(0.65), 0.25)
	n._r = r
	n._seed = room.remains.size() * 7919 + int(at.x * 3.0 + at.y)
	n.position = at
	n.z_index = -8
	n.modulate.a = 0.0
	room.add_child(n)
	n.create_tween().tween_property(n, "modulate:a", 1.0, 0.5)
	room.remains.append(n)
	if room.remains.size() > MOST:
		(room.remains.pop_front() as Node).queue_free()

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	draw_set_transform(Vector2(0, _r * 0.5), 0.0, Vector2(1.0, 0.55))
	for layer in 2:
		var pts := PackedVector2Array()
		for i in 18:
			pts.append(Vector2.from_angle(TAU * i / 18.0) * _r * (1.75 - layer * 0.65) * rng.randf_range(0.75, 1.15))
		draw_colored_polygon(pts, Color(_col.r, _col.g, _col.b, 0.5))
	for i in 12:
		draw_circle(Vector2.from_angle(rng.randf() * TAU) * _r * rng.randf_range(1.7, 3.3), rng.randf_range(1.5, 5.5), Color(_col.r, _col.g, _col.b, 0.6))
	if not _info.is_empty():   # the body, fallen on its side
		var w: float = _info.w
		var h: float = _info.h
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		draw_set_transform_matrix(Transform2D(Vector2(0, 0.5) * side, Vector2(-1.0, 0) * side, Vector2(-h * 0.42 * side, _r * 0.5)))
		draw_texture_rect(_info.tex as Texture2D, Rect2(-w * 0.5, -h, w, h), false, Color(0.34, 0.27, 0.27, 0.95))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
