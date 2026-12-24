class_name Fallen
extends Node2D
## A slain foe's 3D body: the last blow throws it back, it falls, lies there a moment and sinks away.

const LIE := 2.6
var _b: Dictionary
var _s: float
var _t: float = 0.0
var _to: Vector2              ## where the blow throws it, px a second
var _back: Vector2
var _high: float = 0.0
const AIR := 0.42

static func fall(e: Enemy) -> void:
	var n := Fallen.new()
	n._b = Puppets.one(e).pass_on(e, n)
	if n._b.is_empty():
		n.free()
		return
	n._s = e._sprite_info.scale
	n.position = e.position + Vector2(0, e._sprite_info.feet)
	n.material = Outline.solid()
	var hard := e.struck_by.length()
	if hard > 0.0 and not e is Boss:
		n._to = e.struck_by.normalized() * (110.0 + 300.0 * hard) / maxf(e.size_k, 1.0)
		n._back = -e.struck_by
		n._high = 10.0 + 34.0 * hard
	n._b["go"] = Vector2.ZERO
	n._b["melt"] = 0.12
	n._b["turn"] = 16.0
	e.get_parent().add_child(n)

func _process(delta: float) -> void:
	_t += delta
	Puppets.one(self).pose(_b, "Death01", _t * 1.7, _back, delta)
	if _to != Vector2.ZERO and _t < AIR + 0.35:      # through the air, then sliding
		var rm := get_parent() as Room
		var next := position + _to * delta
		if rm != null and rm.solid_at(next): _to = Vector2.ZERO
		else: position = next
		if _t > AIR:
			if _high > 0.0:
				_high = 0.0
				Fx.burst(get_parent(), position, Color(0.5, 0.44, 0.38), 5, 26.0)
			_to = _to.lerp(Vector2.ZERO, 1.0 - exp(-11.0 * delta))
	modulate = Color(1, 1, 1).lerp(Color(0.45, 0.4, 0.42, 1.0), clampf(_t / 1.2, 0.0, 1.0))
	modulate.a = clampf((LIE - _t) / 0.7, 0.0, 1.0)
	if _t >= LIE:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var pp := Puppets.one(self)
	var r := pp.region(_b)
	draw_texture_rect_region(pp.get_texture(), Rect2(-pp.feet(_b) * _s - Vector2(0, _high * sin(PI * clampf(_t / AIR, 0.0, 1.0))), r.size * _s), r)
