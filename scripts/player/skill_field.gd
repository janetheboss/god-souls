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
var place: int = 0                 ## a hammer that circles him: which place in the ring is its own
var go: Vector2 = Vector2.ZERO     ## orb: the way it wanders
var was: Vector2 = Vector2.ZERO

static func lay(parent: Node, r: SkillRunner, skill: Dictionary, at: Vector2) -> SkillField:
	var f := SkillField.new()
	f.runner = r
	f.s = skill
	f.position = at
	f.z_index = 1
	f._voice = [Spells.voice, Spells.theirs]
	if skill.shape == "sentry": f.add_to_group("sentry")
	parent.add_child(f)
	return f

var _in3d: bool = false
var _voice: Array = [1.0, false]      ## how loud it is, and all it does (Spells.say)

## Its 3D self, once it lies where it will lie.
func _solid() -> void:
	var heard := Spells.say(_voice[0], _voice[1])
	_make()
	Spells.unsay(heard)

func _make() -> void:
	var sp := Fx.solid(get_parent())
	if sp == null:
		return
	_in3d = true
	var c: Color = s.col
	match s.shape as String:
		"field":
			if s.get("look", "") == "tornado": return sp.tornado(self, (s.r as float) * 0.85, c)      # (it takes hold of whoever's side it touches)
			if (s.get("look", "") as String) in Spells.TOTEMS: return sp.totem(self, s.look as String, c)
			var how: String = "hole" if s.has("pull") else ("ice" if s.get("sway", "") == "chill" else ("rot" if s.get("sway", "") in ["poison", "plague"] else "fire"))
			sp.patch(self, s.r as float, c, s.get("look", how) as String, s.dur as float, s.get("el", "") as String)
		"ring": sp.front(self, s.get("el", "") as String, c)
		"rain":
			for m in _marks:
				if s.get("look", "") == "slabs":      # two walls of earth, that clap shut as it lands
					get_tree().create_timer(maxf((m[1] as float) - 0.2, 0.0), false).timeout.connect(func() -> void:
						if Spells.ready() and is_instance_valid(self): Spells.now.slabs(global_position + (m[0] as Vector2), s.hit_r as float, go if go != Vector2.ZERO else Vector2.RIGHT, c, 0.2))
				elif s.get("look", "") == "boulder":      # it is meant for somebody, and comes down where he stands as it begins to fall
					var sec := minf(m[1] as float, 0.42)
					get_tree().create_timer(maxf((m[1] as float) - sec, 0.0), false).timeout.connect(func() -> void:
						if not Spells.ready() or not is_instance_valid(self): return
						if s.get("hunts", false) and _aim_at(m): m.append(true)
						BearFx.boulder(Spells.now, global_position + (m[0] as Vector2), s.hit_r as float, sec))
				elif (s.hit_r as float) > 100.0 and not s.get("below", false) and s.get("look", "") != "sky":   # a stone or a sun
					var sec := minf(m[1] as float, 0.75)
					var at := global_position + (m[0] as Vector2)
					get_tree().create_timer(maxf((m[1] as float) - sec, 0.0), false).timeout.connect(func() -> void:
						if Spells.ready(): Spells.now.fall(at, s.hit_r as float, c, sec, Vector2(170, -60), 620.0, s.get("el", "") as String))
		"spiral" when s.get("about", false): OathFx.circling(sp, self)
		"spiral":
			var nth := get_tree().get_nodes_in_group("hammers").filter(func(q: SkillField) -> bool: return q.runner == runner).size()
			if nth >= (6 if Spells.theirs else 16): return      # past so many no more are drawn: they strike all the same, and one still sees the floor
			add_to_group("hammers")
			var n := sp.weapon("hammer", 0.68)
			Spells.gild(n, c, 0.9, true)
			n.add_child(sp._halo(0.24, Color(c.r, c.g, c.b) * 0.3))
			var last := [0.0]
			sp.ride(self, n, 34.0, func(t: Node3D, q: Node2D, delta: float) -> void:
				var at := (q as SkillField)._bell(Stage.seen(_t))
				t.position = Stage.at(at, 34.0)
				t.rotation = Vector3(0, t.rotation.y - delta * 20.0, PI * 0.5)
				last[0] -= delta
				if last[0] <= 0.0:
					last[0] = 0.045
					sp.sparks(at, 34.0, 2, 34.0, c, Vector2.ZERO, 0.3)
					if nth == 0: sp.stage.spark(at, c, 190.0, 1.8, 0.16)
					if nth < 4 and randf() < 0.12: sp.ring(at, 36.0, c, 0.25))
		"orb": sp.wander(self, s.get("look", "ice"), s.r as float, c, go.normalized())
		"sentry":
			var n := Node3D.new()
			var iron := Spells._stuff(Color(0.2, 0.2, 0.25), 0.0, 0.4, 0.7)
			for i in 3:
				var a := TAU * i / 3.0
				n.add_child(sp._piece(Spells.mesh("spike"), iron, Vector3(cos(a) * 0.2, 0.0, sin(a) * 0.2), Vector3(0.14, 0.52, 0.14), Vector3(-sin(a) * 0.38, 0, cos(a) * 0.38)))
			var head := Node3D.new()
			head.position.y = 0.52
			head.add_child(sp._piece(Spells.mesh("rock"), iron, Vector3.ZERO, Vector3.ONE * 0.16))
			head.add_child(sp._piece(Spells.mesh("rod"), iron, Vector3(0.24, 0, 0), Vector3(0.045, 0.34, 0.045), Vector3(0, 0, PI * 0.5)))
			head.add_child(sp._piece(Spells.mesh("ball"), Spells._mat("ball"), Vector3(0.12, 0.05, 0), Vector3.ONE * 0.12, Vector3.ZERO, c))
			n.add_child(head)
			sp.ride(self, n, 0.0, func(t: Node3D, q: Node2D, _delta: float) -> void:
				var f := q as SkillField
				t.scale = Vector3.ONE * clampf(f._t / 0.2, 0.01, 1.0) * clampf(((f.s.dur as float) + 0.35 - f._t) / 0.3, 0.01, 1.0)
				(t.get_child(3) as Node3D).rotation.y = lerp_angle((t.get_child(3) as Node3D).rotation.y, Spells.turn(f._aim), 0.2))

func _ready() -> void:
	_solid.call_deferred()
	if (s.get("look", "") as String) in Spells.TOTEMS: _tick = 0.17      # not before it has come down
	if s.shape == "rain":
		var n: int = s.n
		for i in n:
			var off := Vector2.ZERO if n == 1 else Vector2.from_angle(runner.rng.randf() * TAU) * sqrt(runner.rng.randf()) * (s.r as float)
			_marks.append([off, 0.15 + (s.dur as float) * (i + 1.0) / n if n > 1 else s.dur as float, false])
	elif s.shape == "sentry":
		Fx.ring(get_parent(), global_position, 60.0, s.col as Color, 0.3)

func _process(_d: float) -> void:
	if Stage.smooth: queue_redraw()

## What rains down finds somebody. False when there is nobody.
func _aim_at(m: Array) -> bool:
	var foes := runner.player.weapons._targets().filter(func(t: Node2D) -> bool: return t.global_position.distance_to(global_position) < (s.r as float) + 40.0 and not (t is Enemy and (t as Enemy).asleep))
	if foes.is_empty(): return false
	m[0] = (foes[runner.rng.randi() % foes.size()] as Node2D).global_position - global_position
	return true

## He stands on it, or he does not: what it shelters him with (one ground at a time).
func _shelter(on: bool) -> void:
	var m := runner.player.mods
	var mine: Dictionary = s.shelter if on else {}
	if on or m.layer("shelter") == s.shelter: m.set_layer("shelter", mine)

func _exit_tree() -> void:
	if s.has("shelter") and is_instance_valid(runner): _shelter(false)

func _physics_process(delta: float) -> void:
	var heard := Spells.say(_voice[0], _voice[1])
	_step(delta)
	Spells.unsay(heard)

func _step(delta: float) -> void:
	was = global_position
	_t += delta
	if not is_instance_valid(runner) or runner.player.health.is_dead():
		queue_free()
		return
	_tick -= delta
	if s.get("round", false) and (not s.has("proc") or s.get("his", false)): global_position = runner.player.global_position
	match s.shape as String:
		"field":
			if _tick <= 0.0 and _t < (s.dur as float):
				_tick = s.tick as float
				if s.get("look", "") == "dragon" and _nearest() != null: _aim = (_nearest().global_position - global_position).normalized()
				if s.has("n"): _smite()
				else: runner.area(global_position, s.r as float, s, s.get("kb", 0.0) as float)
				if s.has("shelter") and not s.has("proc"):
					var on := runner.player.global_position.distance_to(global_position) <= (s.r as float) + 12.0
					_shelter(on)
					if on and s.has("mend"): runner.player.health.win(runner.player.health.max_health * (s.mend as float))
				if s.has("pull"):
					for t in runner.player.weapons._targets():
						var away := global_position - t.global_position
						if t is Enemy and not t is Boss and away.length() < (s.r as float) * 1.25 and away.length() > 24.0:
							runner.player.shove((t as Enemy), away.normalized() * minf(s.pull as float, away.length() * 5.0))
		"orb":
			var rm := get_parent() as Room
			if s.get("hunts", false) and _nearest(460.0) != null: go = go.lerp((_nearest(460.0).global_position - global_position).normalized() * (s.speed as float), minf(5.0 * delta, 1.0))
			var to := global_position + go * delta
			if _t < (s.dur as float) and rm != null and rm.stops_shot(to): _t = s.dur as float      # rock ends its way
			elif _t < (s.dur as float): global_position = to
			if _tick <= 0.0 and _t < (s.dur as float):
				_tick = s.tick as float
				for t in runner.player.weapons._targets():
					if WeaponController.gap(t, global_position) > (s.r as float) or not runner.hit(t, s, global_position): continue
					if s.get("look", "") in ["star", "spark"] and Fx.solid(get_parent()) != null: Spells.now.lash(global_position, WeaponController.center_of(t), s.col as Color)
					if t is Boss or not t is Enemy: continue
					if s.has("kb"): runner.player.shove((t as Enemy), go.normalized() * (s.kb as float))
					elif s.has("pull"):
						var away := global_position + go * 0.2 - t.global_position
						runner.player.shove((t as Enemy), away.normalized() * minf(s.pull as float, away.length() * 5.0))
			if _t >= (s.dur as float) and not _over:
				_over = true
				if s.has("end"):
					var last := s.duplicate()
					last["mult"] = (s.end as float) * (s.get("worth", 1.0) as float)
					runner._boom(global_position, s.end_r as float, s.col as Color, false, s.get("el", ""))
					runner.area(global_position, s.end_r as float, last, 120.0)
				else: Fx.ring(get_parent(), global_position, s.r as float, s.col as Color, 0.3)
		"ring":      # it runs outward, and whoever it passes is struck once
			var edge := front()
			for t in runner.player.weapons._targets():
				var far := WeaponController.gap(t, global_position)
				if _t < (s.dur as float) and not _seen.has(t) and far <= edge and far > edge - 80.0:
					_seen[t] = 0.0
					if runner.hit(t, s, global_position) and s.has("kb") and t.has_method("knockback"): runner.player.shove(t, (t.global_position - global_position).normalized() * (s.kb as float))
		"spiral":
			if s.get("about", false): global_position = runner.player.global_position
			var at := _bell()
			for t in WeaponController.about(get_tree(), at, s.size as float):
				if WeaponController.gap(t, at) <= (s.size as float) and runner._t >= (_seen.get(t, 0.0) as float):
					_seen[t] = runner._t + 0.4
					runner.hit(t, s, at, worth)
		"rain":
			for m in _marks:
				if not m[2] and _t >= (m[1] as float):
					m[2] = true
					if s.get("hunts", false) and m.size() < 4 and not _aim_at(m): continue
					var at := global_position + (m[0] as Vector2)
					var big: bool = (s.hit_r as float) > 100.0
					var sp := Fx.solid(get_parent())
					var el: String = s.get("el", "")
					if sp and s.get("look", "") == "sky": sp.skybolt(at, s.hit_r as float, s.col as Color)
					elif sp and s.get("look", "") == "boulder": BearFx.slam(sp, at, (s.hit_r as float) * 0.95, s.col as Color, true)
					elif sp and s.get("look", "") == "slabs": sp.impact(at, s.hit_r as float, s.col as Color, (s.n as int) > 1)
					elif s.get("look", "") == "claws":      # teeth out of nowhere: three gashes, and breath in the moonlight
						var way := Vector2.from_angle(runner.rng.randf() * TAU)
						for i in 3: Fx.slash(get_parent(), at - way * (s.hit_r as float) * 0.5 + way.orthogonal() * (i - 1) * 20.0, way, (s.hit_r as float) * 1.25, 70.0, s.col as Color, 0.2)
						if sp: sp.smoke(at, 30.0, 5, 46.0, Color(0.7, 0.8, 1.0, 0.3), 0.6)
					elif sp and big:
						sp.impact(at, (s.hit_r as float) * 1.15, s.col as Color, false, el)
						if el != "arcane": sp.fire(at, 12.0, 30, (s.hit_r as float) * 0.9, s.col as Color, 0.8)
					elif sp and s.get("below", false):   # the dead thrust their spears up through the floor
						sp.spikes(at, (s.hit_r as float) * 0.6, 5, 78.0, Color(0.6, 0.55, 0.45).lerp(s.col as Color, 0.1), 0.0, 0.9)
						sp.cracks(at, s.hit_r as float, s.col as Color, 1.4)
						sp.smoke(at, 6.0, 4, 40.0, Color(0.2, 0.3, 0.26, 0.4), 0.8)
					elif s.get("below", false):   # out of the floor
						for k in 3:
							Fx.beam(get_parent(), at + Vector2((k - 1) * 16.0, 8.0), Vector2((k - 1) * 0.25, -1).normalized(), 70.0, 7.0, s.col as Color, 0.22)
					else:
						Fx.beam(get_parent(), at + Vector2(0, -260), Vector2.DOWN, 260.0, 14.0 if (s.hit_r as float) > 100.0 else 7.0, s.col as Color, 0.16)
					if not (sp and (big or s.get("look", "") in ["sky", "slabs", "claws", "boulder"])):
						Fx.ring(get_parent(), at, s.hit_r as float, s.col as Color, 0.25)
						Fx.burst(get_parent(), at, s.col as Color, 16 if big else 5, (s.hit_r as float) * 0.8)
					Fx.shake(self, 12.0 if big else 2.0, 0.3 if big else 0.08)
					runner.area(at, s.hit_r as float, s, 260.0 if big else 0.0)
					runner._sub(s, "leaves", at, Vector2.RIGHT)
		"sentry":
			var foe := _nearest()
			if foe != null:
				_aim = (WeaponController.center_of(foe) - global_position - Vector2(0, -34)).normalized()
				if _tick <= 0.0:
					_tick = s.rate as float
					var from := global_position
					for t in _nearest_few(s.get("heads", 1) as int):
						var way: Vector2 = (t.global_position - from).normalized() if t.global_position != from else Vector2.RIGHT
						var p := Projectile.spawn(get_parent(), from + way * minf(20.0, from.distance_to(t.global_position) * 0.5), way * (s.speed as float), 0.0, s.col as Color, false, 0,
							func(hit_: Node2D, _a: float) -> void:
								if is_instance_valid(runner): runner.hit(hit_, s, from))
						p.lift = 34.0
					Sfx.play("attack_gun")
	if _t > (s.dur as float) + 0.35:
		queue_free()
	if not Stage.smooth: queue_redraw()

var _over: bool = false
## How far a ring has run.
func front() -> float:
	return 24.0 + (s.r as float) * pow(clampf(_t / (s.dur as float), 0.0, 1.0), 0.8)

## Lightning from its top into the nearest n.
func _smite() -> void:
	var foes := runner.player.weapons._targets().filter(func(t: Node2D) -> bool: return t.global_position.distance_to(global_position) < (s.r as float) and not (t is Enemy and (t as Enemy).asleep))
	foes.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	for t in foes.slice(0, s.n as int):
		if Fx.solid(get_parent()) != null: Spells.now.bolt(global_position, 150.0, (t as Node2D).global_position, 24.0, 8.0, s.col as Color, 0.24)
		runner.hit(t, s, global_position)

## Where the ringing hammer is now: winding outward.
func _bell(at: float = _t) -> Vector2:
	if s.get("about", false): return round_him(at, runner._t, global_position)
	var k := clampf(at / (s.dur as float), 0.0, 1.0)
	return global_position + Vector2.from_angle(turn + at * 8.5) * (34.0 + (s.r as float) * k)

## Cast again while the ring is full: it flies on where it is, as if new, and strikes harder.
const RENEW := 0.25
var worth: float = 1.0
func renew(skill: Dictionary) -> void:
	_t = minf(_t, 0.35)
	s = skill
	worth = minf(worth + RENEW, 2.0)

## The ring has three rows, each place as far from the one before it as can be, so that few hammers stand as evenly as many.
const ROWS: Array = [[0, 3, 2, 5, 4, 1], [0, 4, 2, 6, 1, 5, 3, 7], [0, 6, 3, 9, 1, 7, 4, 10, 2, 8, 5, 11]]
const PACE := 800.0      ## how fast it flies, px a second

## Where a hammer `age` seconds old is when his clock says `clock` and he stands at `mid`: it swings out from him, and then keeps to its row.
func round_him(age: float, clock: float, mid: Vector2) -> Vector2:
	var row := 0
	var i := place
	while row < 2 and i >= (ROWS[row] as Array).size():
		i -= (ROWS[row] as Array).size()
		row += 1
	var r: float = lerpf(maxf((s.r as float) * 0.4, 70.0), s.r as float, row * 0.5)
	var a := clock * PACE / r + TAU * (ROWS[row][i % (ROWS[row] as Array).size()] as int) / (ROWS[row] as Array).size()
	var out := 1.0 - pow(1.0 - clampf(age / 0.35, 0.0, 1.0), 2.0)
	return mid + Vector2.from_angle(a) * lerpf(18.0, r, out)

## The nearest n it sees; fewer foes than heads: some get more than one.
func _nearest_few(n: int) -> Array:
	var rm := get_parent() as Room
	var foes := runner.player.weapons._targets().filter(func(t: Node2D) -> bool: return t.global_position.distance_to(global_position) < (s.r as float) and (rm == null or rm.sees(global_position, t.global_position)))
	foes.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	return range(n).map(func(i: int) -> Node2D: return foes[i % foes.size()]) if not foes.is_empty() else []

func _nearest(far: float = s.r as float) -> Node2D:
	var best: Node2D = null
	var bd := far
	var rm := get_parent() as Room
	for t in runner.player.weapons._targets():
		var q := t.global_position.distance_to(global_position)
		if q < bd and (rm == null or rm.sees(global_position, t.global_position)):
			bd = q
			best = t
	return best

func _draw() -> void:
	if _in3d and s.shape != "rain":
		return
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
					var q := clampf(Stage.seen(_t) / (m[1] as float), 0.0, 1.0)
					draw_set_transform(m[0] as Vector2, 0.0, Vector2(1.0, 0.72))
					draw_arc(Vector2.ZERO, s.hit_r as float, 0.0, TAU, 28, Color(c.r, c.g, c.b, 0.15 + 0.3 * q), 1.5)
					if not _in3d and (s.hit_r as float) > 100.0 and q > 0.45:   # a great stone or a sun on its way down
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
