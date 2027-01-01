class_name Fallen
extends Node2D
## A slain foe's 3D body: the last blow throws it back, it falls, lies there a moment and sinks away. A helper's falls too, or (its time is up) goes as
## it came: a beast runs off, a bird flies up, a spider climbs its thread, a master bows into the light, a stand goes back into him.

const LIE := 2.6
var _b: Dictionary
var _s: float
var _t: float = 0.0
var _posed: float = 0.0
var _to: Vector2              ## where the blow throws it, px a second
var _back: Vector2
var _high: float = 0.0
const AIR := 0.42
var _go: String = ""          ## how a helper takes its leave ("": it fell)
var _tint: Color = Color.WHITE
var _lie: float = LIE
var _side: float = 1.0
var _him: Node2D

static func part(a: Ally, killed: bool) -> void:
	if DisplayServer.get_name() == "headless" or a._t < 0.1: return
	var n := Fallen.new()
	n._b = Puppets.one(a).pass_on(a, n)
	if n._b.is_empty() or not n._b.has("scale"):
		n.free()
		return
	n._go = "" if killed and a.def.ai != "stand" else a.moves.leave as String
	n._s = n._b.scale
	n.position = a.position + (Vector2(0, 4.0) if n._go in ["", "lie"] else a._feet)
	n._tint = a._tint
	n.modulate = a._tint
	n._lie = {"run": 0.7, "fly": 0.8, "climb": 0.7, "bow": 1.0, "back": 0.32}.get(n._go, 1.7)
	n._side = -1.0 if a.player != null and a.global_position.x < a.player.global_position.x else 1.0
	n._him = a.player
	n._high = maxf(-a._feet.y, 0.0) if n._go in ["", "lie"] else 0.0      # out of the air it drops
	n._b["go"] = Vector2.ZERO
	n._b["melt"] = 0.14
	a.get_parent().add_child(n)

## The helper's own way: [clip, moment, where it looks].
func _parting(delta: float) -> Array:
	var k := _t / _lie
	match _go:
		"run":
			position += Vector2(_side * 330.0, -40.0) * delta * minf(_t * 5.0, 1.0)
			return ["Run", _t, Vector2(_side, -0.1)]
		"fly":
			position += Vector2(_side * 230.0, -300.0) * delta * minf(_t * 3.0, 1.0)
			return ["Run", _t, Vector2(_side, -0.4)]
		"climb":
			position.y -= 460.0 * delta * k
			return ["Come", 0.02, Vector2.ZERO]
		"bow":
			position.y -= 34.0 * delta * k
			return ["Pray", _t * 1.3, Vector2.ZERO]
		"back":
			if is_instance_valid(_him): position = position.lerp(_him.position, 1.0 - exp(-9.0 * delta))
			_s *= 1.0 - 1.6 * delta
			return ["Idle_FoldArms", _t, Vector2.ZERO]
	return ["Death01", _t * 1.7, Vector2.ZERO]

static func fall(e: Enemy) -> void:
	var n := Fallen.new()
	n._b = Puppets.one(e).pass_on(e, n)
	if n._b.is_empty():
		n.free()
		return
	n._s = e._sprite_info.scale
	if Enemy.crowd > 20 and not e is Boss: n._lie = 1.7      # room for those who come after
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
	var act := _parting(delta) if _go != "" else ["Death01", _t * 1.7, _back]
	if _go != "" or _t < 1.6 and (Enemy.crowd <= 14 or Engine.get_process_frames() % 2 == get_index() % 2 or _t < 0.1):      # it lies still by then
		Puppets.one(self).pose(_b, act[0], act[1], act[2], _t - _posed)
		_posed = _t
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
	modulate = _tint * Color(1, 1, 1).lerp(Color(0.45, 0.4, 0.42, 1.0), clampf(_t / 1.2, 0.0, 1.0) if _go in ["", "lie"] else 0.0)
	modulate.a = _tint.a * clampf((_lie - _t) / (minf(0.7, _lie * 0.8) if not _b.has("skins") else 0.12), 0.0, 1.0)
	if _b.has("skins") and _lie - _t < 1.1:      # it burns away from the edges
		for m: ShaderMaterial in _b.skins: m.set_shader_parameter("gone", 1.0 - clampf((_lie - _t) / 1.1, 0.0, 1.0))
	if _t >= _lie:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var pp := Puppets.one(self)
	var r := pp.region(_b)
	draw_texture_rect_region(pp.sheet(_b), Rect2(-pp.feet(_b) * _s - Vector2(0, _high * (sin(PI * clampf(_t / AIR, 0.0, 1.0)) if _him == null else 1.0 - clampf(_t / 0.3, 0.0, 1.0) ** 2)), r.size * _s), r)
