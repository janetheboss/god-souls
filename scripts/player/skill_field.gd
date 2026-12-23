class_name SkillField
extends Node2D
## What a skill leaves in the room: a field that ticks, a rain of strikes, or a sentry that shoots. A child of the room, so a
## new floor takes it along; it asks the hero's SkillRunner for every hit.

var runner: SkillRunner
var s: Dictionary
var _t: float = 0.0
var _tick: float = 0.0
var _marks: Array = []             ## rain: [offset, time it lands, landed]
var _aim: Vector2 = Vector2.RIGHT
var turn: float = 0.0              ## spiral: the angle it set out at
var _seen: Dictionary = {}         ## spiral: foe -> when it may be struck again

static func lay(parent: Node, r: SkillRunner, skill: Dictionary, at: Vector2) -> SkillField:
	var f := SkillField.new()
	f.runner = r
	f.s = skill
	f.position = at
	f.z_index = 1
	parent.add_child(f)
	return f

func _ready() -> void:
	if s.shape == "rain":
		var n: int = s.n
		for i in n:
			var off := Vector2.ZERO if n == 1 else Vector2.from_angle(runner.rng.randf() * TAU) * sqrt(runner.rng.randf()) * (s.r as float)
			_marks.append([off, 0.15 + (s.dur as float) * (i + 1.0) / n if n > 1 else s.dur as float, false])
	elif s.shape == "sentry":
		Fx.ring(get_parent(), global_position, 60.0, s.col as Color, 0.3)

func _physics_process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(runner) or runner.player.health.is_dead():
		queue_free()
		return
	_tick -= delta
	match s.shape as String:
		"field":
			if _tick <= 0.0 and _t < (s.dur as float):
				_tick = s.tick as float
				runner.area(global_position, s.r as float, s)
				if s.has("pull"):
					for t in runner.player.weapons._targets():
						var away := global_position - t.global_position
						if t is Enemy and not t is Boss and away.length() < (s.r as float) * 1.25 and away.length() > 24.0:
							(t as Enemy).knockback(away.normalized() * minf(s.pull as float, away.length() * 5.0))
		"spiral":
			var at := _bell()
			for t in runner.player.weapons._targets():
				if WeaponController.gap(t, at) <= (s.size as float) and _t >= (_seen.get(t, 0.0) as float):
					_seen[t] = _t + 0.5
					runner.hit(t, s, at)
		"rain":
			for m in _marks:
				if not m[2] and _t >= (m[1] as float):
					m[2] = true
					var at := global_position + (m[0] as Vector2)
					var big: bool = (s.hit_r as float) > 100.0
					if s.get("below", false):   # out of the floor
						for k in 3:
							Fx.beam(get_parent(), at + Vector2((k - 1) * 16.0, 8.0), Vector2((k - 1) * 0.25, -1).normalized(), 70.0, 7.0, s.col as Color, 0.22)
					else:
						Fx.beam(get_parent(), at + Vector2(0, -260), Vector2.DOWN, 260.0, 14.0 if (s.hit_r as float) > 100.0 else 7.0, s.col as Color, 0.16)
					Fx.ring(get_parent(), at, s.hit_r as float, s.col as Color, 0.25)
					Fx.burst(get_parent(), at, s.col as Color, 16 if big else 5, (s.hit_r as float) * 0.8)
					Fx.shake(self, 12.0 if big else 2.0, 0.3 if big else 0.08)
					runner.area(at, s.hit_r as float, s, 260.0 if big else 0.0)
					if s.has("leaves"):
						var rest := s.duplicate()
						rest.erase("leaves")
						rest.merge(s.leaves as Dictionary, true)
						rest["mult"] = (s.mult as float) / 9.0 * (s.leaves.mult as float)
						SkillField.lay(get_parent(), runner, rest, at)
		"sentry":
			var foe := _nearest()
			if foe != null:
				_aim = (WeaponController.center_of(foe) - global_position - Vector2(0, -34)).normalized()
				if _tick <= 0.0:
					_tick = s.rate as float
					var from := global_position
					Projectile.spawn(get_parent(), from + _aim * 20.0, (foe.global_position - from).normalized() * (s.speed as float), 0.0, s.col as Color, false, 0,
						func(t: Node2D, _a: float) -> void:
							if is_instance_valid(runner): runner.hit(t, s, from)).lift = 34.0
					Sfx.play("attack_gun")
	if _t > (s.dur as float) + 0.35:
		queue_free()
	queue_redraw()

## Where the ringing hammer is now: winding outward.
func _bell() -> Vector2:
	var k := clampf(_t / (s.dur as float), 0.0, 1.0)
	return global_position + Vector2.from_angle(turn + _t * 8.5) * (34.0 + (s.r as float) * k)

func _nearest() -> Node2D:
	var best: Node2D = null
	var bd := s.r as float
	var rm := get_parent() as Room
	for t in runner.player.weapons._targets():
		var q := t.global_position.distance_to(global_position)
		if q < bd and (rm == null or rm.sees(global_position, t.global_position)):
			bd = q
			best = t
	return best

func _draw() -> void:
	var c: Color = s.col
	var left := clampf(((s.dur as float) + 0.35 - _t) / 0.35, 0.0, 1.0) * clampf(_t / 0.15, 0.0, 1.0)
	match s.shape as String:
		"field":
			var r := s.r as float
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.72))
			for i in 5:
				draw_circle(Vector2.ZERO, r * (1.0 - i * 0.17), Color(c.r, c.g, c.b, 0.075 * left))
			var tex := WeaponArt.fx("rune")
			if tex != null:
				draw_set_transform(Vector2.ZERO, _t * 0.5, Vector2(1.0, 0.72))
				draw_texture_rect(tex, Rect2(-r, -r, r * 2.0, r * 2.0), false, Color(c.r, c.g, c.b, 0.55 * left))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for i in 16:   # flames, frost or fumes rising all over it
				var h := fmod(i * 0.618 + 0.13, 1.0)
				var a := i * 2.399
				var k := fmod(_t * (0.7 + h * 0.5) + h, 1.0)
				var at := Vector2(cos(a), sin(a) * 0.72) * r * sqrt(h) * 0.92 + Vector2(sin(_t * 3.0 + i) * 4.0, -40.0 * k)
				draw_circle(at, (7.0 - 5.0 * k) * (0.7 + h), Color(c.r, c.g, c.b, 0.55 * (1.0 - k) * left))
				draw_circle(at, (3.5 - 3.0 * k), Color(1, 1, 1, 0.4 * (1.0 - k) * left))
		"rain":
			for m in _marks:
				if not m[2]:
					var q := clampf(_t / (m[1] as float), 0.0, 1.0)
					draw_set_transform(m[0] as Vector2, 0.0, Vector2(1.0, 0.72))
					draw_arc(Vector2.ZERO, s.hit_r as float, 0.0, TAU, 28, Color(c.r, c.g, c.b, 0.15 + 0.3 * q), 1.5)
					if (s.hit_r as float) > 100.0 and q > 0.45:   # a great stone or a sun on its way down
						var fall := (1.0 - q) / 0.55
						var c0 := (m[0] as Vector2) + Vector2(150.0, -620.0) * fall
						draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
						for k in 6:
							draw_circle(c0 + Vector2(150.0, -620.0).normalized() * k * 16.0, (s.hit_r as float) * (0.26 - k * 0.035), Color(c.r, c.g * (1.0 - k * 0.1), c.b, 0.55 - k * 0.08))
						draw_circle(c0, (s.hit_r as float) * 0.2, Color(1.0, 0.92, 0.7))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"spiral":
			var at := _bell() - global_position
			var way := Vector2.from_angle(_t * 20.0)
			for k in 5:
				var tb := _t - k * 0.03
				if tb > 0.0:
					draw_circle(Vector2.from_angle(turn + tb * 8.5) * (34.0 + (s.r as float) * clampf(tb / (s.dur as float), 0.0, 1.0)), 13.0 - k * 2.0, Color(c.r, c.g, c.b, (0.4 - k * 0.07) * left))
			draw_line(at - way * 20.0, at + way * 14.0, Color(0.5, 0.35, 0.2, left), 4.0)
			draw_line(at + way * 14.0 - way.orthogonal() * 13.0, at + way * 14.0 + way.orthogonal() * 13.0, Color(1.0, 0.95, 0.75, left), 12.0)
		"sentry":
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
			draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.45 * left))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for x in [-14, 0, 14]: draw_line(Vector2(x, 2), Vector2(0, -26), Color(0.2, 0.2, 0.24, left), 4.0)
			draw_circle(Vector2(0, -34), 13.0, Color(0.16, 0.16, 0.2, left))
			draw_line(Vector2(0, -34), Vector2(0, -34) + _aim * 26.0, Color(0.3, 0.3, 0.35, left), 8.0)
			draw_circle(Vector2(0, -34), 6.0 + sin(_t * 6.0), Color(c.r, c.g, c.b, left))
			draw_circle(Vector2(0, -34), 2.5, Color(1, 1, 1, left))
