class_name Fallen
extends Node2D
## A slain foe's 3D body: it falls, lies there a moment and sinks away.

const LIE := 2.6
var _b: Dictionary
var _s: float
var _t: float = 0.0
var _to: Vector2

static func fall(e: Enemy) -> void:
	var n := Fallen.new()
	n._b = Puppets.one(e).pass_on(e, n)
	if n._b.is_empty():
		n.free()
		return
	n._s = e._sprite_info.scale
	n.position = e.position + Vector2(0, e._sprite_info.feet)
	n.material = Outline.material()
	e.get_parent().add_child(n)

func _process(delta: float) -> void:
	_t += delta
	Puppets.one(self).pose(_b, "Death01", _t * 1.7, Vector2.ZERO, delta)
	modulate = Color(1, 1, 1).lerp(Color(0.45, 0.4, 0.42, 1.0), clampf(_t / 1.2, 0.0, 1.0))
	modulate.a = clampf((LIE - _t) / 0.7, 0.0, 1.0)
	if _t >= LIE:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var pp := Puppets.one(self)
	var r := pp.region(_b)
	draw_texture_rect_region(pp.get_texture(), Rect2(-pp.feet(_b) * _s, r.size * _s), r)
