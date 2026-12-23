class_name SkillRunner
extends Node2D
## The hero's four skills (SkillsData), child of the Player. Casting spends Power (WeaponController.power) and starts a cooldown;
## each shape is a few lines here, and what stays on the ground is a SkillField owned by the room, so it dies with the floor.
## Every hit goes through hit(): it counts as a hit for crits and relics, gives no Power back and steals little life.

signal cast_done(id: String)

const SWAY := {"burn": 0.35, "poison": 0.3, "stun": 0.9, "chill": 2.5}   ## share of weapon damage a second, or seconds

var player: Player
var bar: Array[String] = []        ## ids on keys 1-4
var gems: Dictionary = {}
var cd: Dictionary = {}            ## id -> seconds left
var hop: float = 0.0               ## how high a leap lifts him now (Player draws it)
var _whirl: Dictionary = {}
var _whirl_t: float = 0.0
var _tick: float = 0.0
var _orbit: Dictionary = {}
var _orbit_t: float = 0.0
var _orbit_tick: float = 0.0
var _cry: Dictionary = {}          ## the stats a cry lends him now
var _cry_t: float = 0.0
var _cry_col: Color = Color.WHITE
var _leap_t: float = 0.0
var _leap_d: float = 0.01
var _soon: Array = []              ## [seconds, callable], dropped when the floor changes
var _t: float = 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	z_index = 3
	rng.randomize()

func setup(weapon: String, set_gems: Dictionary, chosen: Array) -> void:
	clear()
	cd.clear()
	choose(weapon, set_gems, chosen)

## Another choice for the bar; what is cooling down goes on cooling down.
func choose(weapon: String, set_gems: Dictionary, chosen: Array) -> void:
	gems = set_gems
	bar = SkillsData.bar(weapon, set_gems, chosen)

## Everything in the air ends: a new floor, a new weapon, death.
func clear() -> void:
	_soon.clear()
	_whirl = {}
	_orbit = {}
	hop = 0.0
	_leap_t = 0.0
	_end_cry()

func _end_cry() -> void:
	for k in _cry:
		player.mods.add(k as String, -(_cry[k] as float))
	if not _cry.is_empty():
		_cry = {}
		player.apply_mods()

func def(i: int) -> Dictionary:
	return SkillsData.find(player.weapons.weapon_id, bar[i]) if i < bar.size() else {}

## "" when slot i can be cast now, else what is missing.
func missing(i: int) -> String:
	var s := def(i)
	if s.is_empty():
		return "empty"
	if (cd.get(s.id, 0.0) as float) > 0.0:
		return "cooldown"
	if player.weapons.power < (s.cost as float):
		return "power"
	return ""

func cast(i: int, aim: Vector2) -> bool:
	if player.health.is_dead() or player.is_dashing() or player.flying() or player.weapons.charging or missing(i) != "":
		return false
	var s := def(i)
	if player.root_t > 0.0 and s.shape in ["leap", "rush", "blink"]:
		return false
	player.weapons.power -= s.cost as float
	cd[s.id] = (s.cd as float) * (1.0 - player.mods.total("special_cd"))
	var d := aim.normalized() if aim.length() > 2.0 else player.facing
	player.facing = d
	match s.shape as String:
		"whirl": _whirl_start(s)
		"wave": _wave(s, d)
		"volley": _volley(s, d)
		"leap": _leap(s, d, aim)
		"rush": _rush(s, d)
		"blink": _blink(s, d, aim)
		"nova": _nova(s)
		"pull": _pull(s)
		"chain": _chain(s, d, aim)
		"orbit": _orbit_start(s)
		"cry": _cry_start(s)
		"field", "rain", "sentry": _ground(s, d, aim)
	Sfx.play("special_" + player.weapons.weapon_id)
	cast_done.emit(s.id)
	return true

func whirling() -> bool:
	return not _whirl.is_empty()

# --- hitting -------------------------------------------------------------------------------------------------------
func damage(s: Dictionary) -> float:
	return player.weapons._dmg() * (s.get("mult", 0.0) as float) * SkillsData.power(player.weapons.weapon_id, s.id as String, gems) * (1.0 + player.mods.total("skill_dmg"))

func hit(t: Node2D, s: Dictionary, from: Vector2) -> bool:
	var ok := player.weapons.skill_hit_on(t, damage(s), from)
	if ok:
		sway(t, s)
	return ok

func sway(t: Node2D, s: Dictionary) -> void:
	var how: String = s.get("sway", "")
	var e := t as Enemy
	if how == "" or e == null or e.health.is_dead():
		return
	var v: float = SWAY[how]
	match how:
		"burn": e.ignite(player.weapons._dmg() * v, 3.0)
		"poison": e.add_status("poison", player.weapons._dmg() * v, 4.0)
		"stun": e.stun(v)
		"chill": e.chill_t = maxf(e.chill_t, v)

func area(at: Vector2, r: float, s: Dictionary, kb: float = 0.0) -> int:
	var n := 0
	for t in player.weapons._targets():
		if WeaponController.gap(t, at) <= r and hit(t, s, at):
			n += 1
			if kb > 0.0 and t.has_method("knockback"):
				t.knockback((t.global_position - at).normalized() * kb)
	return n

func _later(sec: float, cb: Callable) -> void:
	_soon.append([sec, cb])

func _room() -> Room:
	return player.get_parent() as Room

## The farthest point along d that can be walked to in a straight line.
func _reach(d: Vector2, dist: float) -> Vector2:
	var from := player.global_position
	var rm := _room()
	var to := from + d * dist
	if rm == null:
		return to.clamp(Hub.INSIDE.position, Hub.INSIDE.end) if player.get_parent() is Hub else to
	while dist > 10.0 and (not rm.map.clear_line(from, from + d * dist) or rm.stops_shot(from + d * dist)):
		dist -= 15.0
	return from + d * maxf(dist - 8.0, 0.0)

# --- shapes --------------------------------------------------------------------------------------------------------
func _whirl_start(s: Dictionary) -> void:
	_whirl = s
	_whirl_t = s.dur as float
	_tick = 0.0

func _wave(s: Dictionary, d: Vector2) -> void:
	player.weapons.show_heavy()
	var par := player.get_parent()
	var p := Projectile.spawn(par, player.global_position + d * 30.0, d * (s.speed as float), 0.0, s.col as Color, false, 999,
		func(t: Node2D, _a: float) -> void: hit(t, s, player.global_position))
	p.radius = (s.w as float) * 0.5
	p.wave = s.w as float
	p.life = (s.len as float) / (s.speed as float)
	Fx.shake(player, 5.0, 0.18)

func _volley(s: Dictionary, d: Vector2) -> void:
	player.weapons.show_heavy()
	var n: int = s.n
	var spread := deg_to_rad(s.spread as float)
	for i in n:
		var a := TAU * i / n if (s.spread as float) >= 360.0 else lerpf(-spread * 0.5, spread * 0.5, float(i) / maxi(n - 1, 1))
		var p := Projectile.spawn(player.get_parent(), player.global_position + d.rotated(a) * 18.0, d.rotated(a) * (s.speed as float), 0.0, s.col as Color, false, s.pierce as int,
			func(t: Node2D, _a: float) -> void: hit(t, s, player.global_position))
		p.lift = 40.0
		p.life = 0.9
	Fx.shake(player, 4.0, 0.15)

func _leap(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	var to := _reach(d, minf(s.dist as float, maxf(aim.length(), 60.0)))
	_leap_d = 0.34
	_leap_t = _leap_d
	player.fling(to - player.global_position, _leap_d)
	player.weapons.show_heavy(_leap_d + 0.2)
	_later(_leap_d + 0.01, func() -> void:
		var at := player.global_position
		hop = 0.0
		_boom(at, s.r as float, s.col as Color)
		if area(at, s.r as float, s, 160.0) > 0:
			Fx.hitstop(player, 0.07))

func _rush(s: Dictionary, d: Vector2) -> void:
	var from := player.global_position
	var to := _reach(d, s.dist as float)
	player.fling(to - from, 0.16)
	player.weapons.show_heavy()
	_later(0.12, func() -> void:
		var l := from.distance_to(to) + 40.0
		Fx.beam(player.get_parent(), from, d, l, s.w as float, s.col as Color, 0.3)
		for t in player.weapons._targets():
			var rel := WeaponController.center_of(t) - from
			var r := player.weapons._radius_of(t)
			if rel.dot(d) > -r and rel.dot(d) < l + r and absf(rel.cross(d)) < (s.w as float) * 0.5 + r:
				hit(t, s, from)
		Fx.shake(player, 6.0, 0.2))

func _blink(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	var from := player.global_position
	var far: float = s.dist
	var to := _reach(d * signf(far), absf(far) if far < 0.0 else minf(far, maxf(aim.length(), 60.0)))
	if s.get("seek", false):   # out of a foe's shadow: behind the one nearest the aim
		var best: Node2D = null
		var bd := 130.0
		for t in player.weapons._targets():
			var q := t.global_position.distance_to(from + aim)
			if t is Enemy and q < bd and t.global_position.distance_to(from) < absf(far) + 60.0:
				bd = q
				best = t
		if best != null:
			var way := (best.global_position - from).normalized()
			to = _reach(way, from.distance_to(best.global_position) + 42.0)
			if to.distance_to(best.global_position) > 90.0:
				to = _reach(way, from.distance_to(best.global_position) - 36.0)
	Fx.burst(player.get_parent(), from, s.col as Color, 14, 60.0)
	player.global_position = to
	player.velocity = Vector2.ZERO
	player.health.grace(0.25)
	player.weapons.show_heavy()
	_boom(from if far < 0.0 else to, s.r as float, s.col as Color)
	area(from if far < 0.0 else to, s.r as float, s)

func _nova(s: Dictionary) -> void:
	player.weapons.show_heavy()
	_boom(player.global_position, s.r as float, s.col as Color)
	if area(player.global_position, s.r as float, s, s.get("kb", 0.0) as float) > 0:
		Fx.hitstop(player, 0.06)

func _pull(s: Dictionary) -> void:
	player.weapons.show_heavy()
	var at := player.global_position
	Fx.ring(player.get_parent(), at, s.r as float, s.col as Color, 0.3)
	for t in player.weapons._targets():
		var away := t.global_position.distance_to(at)
		if t is Enemy and not t is Boss and away <= (s.r as float) and away > 60.0:
			(t as Enemy).knockback((at - t.global_position).normalized() * sqrt(3000.0 * (away - 55.0)))   # knockback slows by 1500 a second: this lands them at his feet, and walls stop them
	_later(0.4, func() -> void:
		_boom(player.global_position, 150.0, s.col as Color)
		area(player.global_position, 150.0, s))

func _chain(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	player.weapons.show_heavy()
	var at := player.global_position + Vector2(0, -30)
	var done := {}
	var look := player.global_position + d * clampf(aim.length(), 80.0, 420.0)
	for i in s.n as int:
		var best: Node2D = null
		var bd := 260.0 if i == 0 else (s.r as float)
		for t in player.weapons._targets():
			var q := t.global_position.distance_to(look)
			if not done.has(t.get_instance_id()) and q < bd:
				bd = q
				best = t
		if best == null:
			if i == 0:
				Fx.beam(player.get_parent(), at, d, 420.0, 5.0, s.col as Color, 0.15)
			return
		done[best.get_instance_id()] = true
		var c := WeaponController.center_of(best)
		Fx.beam(player.get_parent(), at, (c - at).normalized(), at.distance_to(c), 6.0, s.col as Color, 0.22)
		hit(best, s, at)
		at = c
		look = c

func _orbit_start(s: Dictionary) -> void:
	_orbit = s
	_orbit_t = s.dur as float
	_orbit_tick = 0.0

func _cry_start(s: Dictionary) -> void:
	_end_cry()
	_cry = (s.mods as Dictionary).duplicate()
	_cry_t = s.dur as float
	_cry_col = s.col
	player.mods.add_all(_cry)
	player.apply_mods()
	player.health.heal(player.health.max_health * (s.get("heal", 0.0) as float))
	var r := maxf(s.r as float, 90.0)
	for i in 3:
		_later(0.09 * i, func() -> void: Fx.ring(player.get_parent(), player.global_position, r * (0.5 + 0.25 * i), s.col as Color, 0.4))
	if (s.r as float) > 0.0:
		for t in player.weapons._targets():
			if WeaponController.gap(t, player.global_position) <= (s.r as float):
				sway(t, s)
	Fx.shake(player, 7.0, 0.3)

func _ground(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	player.weapons.show_heavy()
	SkillField.lay(player.get_parent(), self, s, _reach(d, clampf(aim.length(), 0.0, 460.0)))

## A blow that lands with weight: ring, rubble, shake.
func _boom(at: Vector2, r: float, col: Color) -> void:
	var par := player.get_parent()
	Fx.ring(par, at, r, col, 0.32)
	Fx.ring(par, at, r * 0.6, col.lightened(0.4), 0.2)
	Fx.burst(par, at, col, 14, r * 0.8)
	Fx.burst(par, at, Color(0.5, 0.42, 0.35), 10, r * 0.6)
	Fx.shake(player, 9.0, 0.26)

# --- time ----------------------------------------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	_t += delta
	for k in cd:
		cd[k] = maxf((cd[k] as float) - delta, 0.0)
	if player.health.is_dead():
		clear()
		return
	for q in _soon.duplicate():
		q[0] = (q[0] as float) - delta
		if (q[0] as float) <= 0.0:
			_soon.erase(q)
			(q[1] as Callable).call()
	if _leap_t > 0.0:
		_leap_t = maxf(_leap_t - delta, 0.0)
		hop = sin(PI * (1.0 - _leap_t / _leap_d)) * 74.0
	if not _whirl.is_empty():
		_whirl_t -= delta
		_tick -= delta
		if _tick <= 0.0:
			_tick = _whirl.tick as float
			player.weapons.show_heavy()
			Fx.slash(player.get_parent(), player.global_position, Vector2.from_angle(_t * 13.0), _whirl.r as float, 360.0, _whirl.col as Color, 0.2)
			area(player.global_position, _whirl.r as float, _whirl)
		if _whirl_t <= 0.0:
			_whirl = {}
	if not _orbit.is_empty():
		_orbit_t -= delta
		_orbit_tick -= delta
		if _orbit_tick <= 0.0:
			_orbit_tick = _orbit.tick as float
			area(player.global_position, (_orbit.r as float) + 26.0, _orbit)
		if _orbit_t <= 0.0:
			_orbit = {}
	if not _cry.is_empty():
		_cry_t -= delta
		if _cry_t <= 0.0:
			_end_cry()
	queue_redraw()

func _draw() -> void:
	if not _orbit.is_empty():
		var c: Color = _orbit.col
		var fade := clampf(_orbit_t / 0.4, 0.0, 1.0)
		for i in _orbit.n as int:
			var a := _t * 4.2 + TAU * i / (_orbit.n as int)
			var at := Vector2(cos(a) * (_orbit.r as float), sin(a) * (_orbit.r as float) * 0.62 - 26.0)
			var dir := Vector2(-sin(a), cos(a) * 0.62).normalized()
			var side := dir.orthogonal()
			draw_colored_polygon(PackedVector2Array([at - dir * 26.0 - side * 5.0, at + dir * 26.0, at - dir * 26.0 + side * 5.0, at - dir * 17.0]), Color(c.r, c.g, c.b, 0.85 * fade))
			draw_line(at - dir * 22.0, at + dir * 24.0, Color(1, 1, 1, 0.8 * fade), 1.5)
			draw_line(at - dir * 60.0, at - dir * 20.0, Color(c.r, c.g, c.b, 0.25 * fade), 6.0)
	if not _cry.is_empty():
		draw_set_transform(Vector2(0, 17), 0.0, Vector2(1.0, 0.36))
		var c2 := _cry_col
		for i in 3:
			var k := fmod(_t * 0.8 + i / 3.0, 1.0)
			draw_arc(Vector2.ZERO, 18.0 + 26.0 * k, 0.0, TAU, 30, Color(c2.r, c2.g, c2.b, 0.7 * (1.0 - k)), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
