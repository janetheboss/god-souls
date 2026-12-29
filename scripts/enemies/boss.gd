class_name Boss
extends Enemy
## Multi-phase boss driven by BossesData patterns. Each phase has its own cadence and pattern list.
## He comes on, and strikes whoever is within his reach (blow); between that he uses his great moves, each where it makes sense (choose): what has the right distance and was
## not used for the longest time. Whoever keeps away he closes with in one bound. Stuns do not hold him, but they add up (stun): then he staggers.

signal phase_changed(phase: int)

var phase: int = 0
var arena: Rect2 = Rect2(0, 0, 1200, 660)
var spawn_cb: Callable = Callable()   ## (enemy_id: String, pos: Vector2) -> void, set by the Room
var title: String = ""
var _pat_i: int = -1           ## which move he must use next; -1: he chooses
var _used: Dictionary = {}     ## move -> when, by its place in the phase's list
var _call_t: float = 0.0       ## until he may call others again
var _swing_t: float = 0.6      ## until his next plain blow
var daze: float = 0.0          ## seconds of stun he has gathered,
var firm_at: float = FIRM      ## and how many make him stagger: each time more
var _daze_rest: float = 0.0
var _wind: float = 0.0
var _pending: Dictionary = {}
var _stun: float = 0.0
var _lit: bool = false         ## Auras.boss lies under him
var _wind_total: float = 0.9
var _radial_off: float = 0.0   ## burst angle offset and wave gap are rolled when the wind-up starts so they can be shown
var _wave_gap: int = 0
var _dash_dir: Vector2 = Vector2.ZERO
var _next_dash: float = 2.0
var last_mark: Vector2 = Vector2.ZERO   ## where a mark on the hero fell (BossMoves)
var _soon: Array = []          ## [seconds, callable]: the rest of a move; ends with him
var _leap: Array = []          ## [from, to, seconds, how high, what happens where he lands]
var _bounces: int = 0
var _bounce_v: Vector2 = Vector2.ZERO
var _bounce_dmg: float = 20.0
var gone_t: float = 0.0        ## seconds he is not here: unseen, untouchable
var images: Array = []         ## [where, seconds left]: likenesses of him that only shoot
var last_t: String = ""   ## the pattern that fired last (drives the strike pose)

## The great moves come at this share of the data's cadence, for between them he strikes.
const CADENCE_K := 0.85
const STRIKE_B := 0.5
const SPEED_K := 2.7
const DASH_SPEED := 640.0
const LUNGE := 340.0          ## px: from there on he closes with him in one bound
const BLOW := {"t": "blow", "label": "", "dmg": 15.0, "arc": 1.05, "wind": 0.42}      ## arc: half of it
const REACH := 92.0           ## px beyond his own body
const EVERY := 1.05
## Which distances (px) a move is made for; what is not here goes from anywhere.
const RANGE: Dictionary = {"slam": [0.0, 300.0], "radial": [0.0, 380.0], "volley": [130.0, 9999.0], "charge": [190.0, 9999.0]}
const CALL_REST := 13.0
const FIRM := 5.0
const STAGGER := 2.6
const CHARGE_SPEED := 720.0
const CHARGE_TIME := 0.7   ## a charge covers CHARGE_SPEED * CHARGE_TIME (the telegraph lane shows exactly that)

func later(sec: float, cb: Callable) -> void:
	_soon.append([sec, cb])

func leap(to: Vector2, sec: float, high: float, landed: Callable) -> void:
	_leap = [global_position, to.clamp(arena.position + Vector2(50, 70), arena.end - Vector2(50, 40)), sec, high, landed]
	state = "leap"
	state_t = sec
	tele_dir = (to - global_position).normalized()

## A charge that comes back off the walls n times.
func bounce(d: Vector2, v: float, n: int, dmg: float) -> void:
	state = "bounce"
	state_t = 5.0
	_bounce_v = d * v
	_bounces = n
	_bounce_dmg = dmg
	_hit_done = false

func vanish(sec: float) -> void:
	gone_t = sec
	health.invulnerable = true
	Fx.burst(get_parent(), global_position, def.color as Color, 20, 90.0)

func image(at: Vector2, sec: float) -> void:
	images.append([at, sec])
	Fx.ring(get_parent(), at, 60.0, def.color as Color, 0.4)

func reach() -> float: return hit_radius + REACH

## Of the moves of this phase the one that fits the distance and has rested longest.
func choose(pats: Array, dist: float) -> int:
	var best := -1
	var least := INF
	for fits in [true, false]:
		for i in pats.size():
			var t: String = pats[i].t
			if t == "summon" and _call_t > 0.0: continue
			var r: Array = RANGE.get(t, [0.0, 9999.0])
			if fits and (dist < (r[0] as float) or dist > (r[1] as float)): continue
			var at: float = _used.get(i, -100.0 + i)
			if at < least:
				least = at
				best = i
		if best >= 0: return best
	return 0

## He is not stunned as others are, but each stun counts; when it is enough he staggers, and the next time it takes more.
func stun(sec: float) -> void:
	if _told("stun", [sec]) or health.is_dead() or _stun > 0.0 or _daze_rest > 0.0 or gone_t > 0.0 or _enter > 0.0 or state in ["leap", "charge", "bounce"]: return
	_daze_rest = 0.35      # a hail of blows is one stun
	daze += minf(sec, 2.0)
	if daze < firm_at: return
	daze = 0.0
	firm_at *= 1.4
	_stun = STAGGER
	_pending = {}
	_soon.clear()
	state = "move"
	if kit != null: kit.broken()
	Fx.popup(get_parent(), WeaponController.center_of(self), "Staggered", Color(1.0, 0.85, 0.4), true)
	Fx.ring(get_parent(), global_position, 170.0, Color(1.0, 0.85, 0.4), 0.5)
	Fx.shake(self, 6.0, 0.3)
	Sfx.play("special_hammer")

## Bosses are immovable: no knockback, and the player's body never shoves them (see _think).
func knockback(_v: Vector2) -> void:
	pass

func pull_to(_pos: Vector2) -> void:
	pass

func _cadence_of(ph: Dictionary) -> float:
	return (ph.cadence as float) * CADENCE_K

func tele_k() -> float:
	return 1.0 - clampf((_wind - Stage.late()) / maxf(_wind_total, 0.01), 0.0, 1.0)

func _init_def() -> Dictionary:
	return BossesData.get_def(def_id)

func _ready() -> void:
	super._ready()
	title = def.get("name", def_id) as String
	cd = 0.8

const ENTER := 1.5
var _enter: float = 0.0        ## seconds until he stands there whole
## He climbs out: the ground breaks, he draws himself up, and roars.
func enter() -> void:
	_enter = ENTER
	grown = 0.05
	cd = maxf(cd, ENTER + 0.5)
	var c := def.color as Color
	var sp := Fx.solid(get_parent())
	if sp != null:
		sp.explode(global_position + Vector2(0, 20), 150.0, c)
		sp.spikes(global_position, 150.0, 11, 95.0, Color(0.27, 0.24, 0.22), 0.0, 1.6)
		sp.rubble(global_position, 30, 260.0, 9.0)
		sp.smoke(global_position, 10.0, 16, 230.0, Color(0.3, 0.26, 0.23, 0.4), 1.2)
	Fx.shake(self, 14.0, 0.8)
	var hero := player_ref()
	if hero != null: hero.behold(global_position + Vector2(0, -160), ENTER + 0.5)      # so high that his head clears the bar with his name

func _coming(delta: float) -> void:
	var was_ := _enter
	_enter = maxf(_enter - delta, 0.0)
	var k := 1.0 - _enter / ENTER
	grown = clampf(1.0 - pow(1.0 - minf(k / 0.62, 1.0), 2.6), 0.05, 1.0)
	if was_ > ENTER * 0.3 and _enter <= ENTER * 0.3:      # and he roars
		var c := def.color as Color
		for i in 3: Fx.ring(get_parent(), global_position, 190.0 + 110.0 * i, c, 0.45 + 0.18 * i)
		Fx.shake(self, 18.0, 0.7)
		Sfx.play("boss_phase")
		_strike_t = STRIKE_B

func _phases() -> Array:
	return def.phases as Array

func _update_phase() -> void:
	var pct := health.current / health.max_health
	var np := 0
	for i in _phases().size():
		if pct <= ((_phases()[i] as Dictionary).below as float):
			np = i
	if np != phase:
		phase = np
		_pat_i = -1
		_used.clear()
		_stun = 1.25
		mad = true
		_pending = {}
		_soon.clear()
		_leap = []
		hop = 0.0
		if gone_t > 0.0: _back()
		state = "move"
		_break_open()
		Sfx.play("boss_phase")
		phase_changed.emit(phase)

## His first life is spent: it bursts out of him. Whoever stands near has a second to be elsewhere.
const WRATH_R := 215.0
func _break_open() -> void:
	var c := def.color as Color
	Hazard.cast(get_parent(), global_position, "circle", {"warn": 1.0, "dur": 0.35, "r": WRATH_R, "dmg": 20.0, "col": c}, self)
	Fx.ring(get_parent(), global_position, 260.0, c, 0.6)
	Fx.shake(self, 9.0, 1.0)
	var sp := Fx.solid(get_parent())
	if sp == null: return
	sp.inhale(global_position, WRATH_R, c, 0.95)
	sp.cracks(global_position, 330.0, c, 7.0)
	var me := global_position
	var tw := sp.create_tween()
	tw.tween_interval(1.0)
	tw.tween_callback(func() -> void:
		sp.pillar(me, 120.0, c, 0.9)
		for i in 5: sp.explode(me + Vector2.from_angle(TAU * i / 5.0) * Vector2(140.0, 100.0), 80.0, c, 0.5))

func _back() -> void:
	gone_t = 0.0
	health.invulnerable = false
	Fx.ring(get_parent(), global_position, 120.0, def.color as Color, 0.4)

func _think(delta: float, p: Node2D, to: Vector2) -> void:
	_update_phase()
	for q in _soon.duplicate():
		q[0] = (q[0] as float) - delta
		if (q[0] as float) <= 0.0:
			_soon.erase(q)
			(q[1] as Callable).call()
	for im in images.duplicate():
		im[1] = (im[1] as float) - delta
		if (im[1] as float) <= 0.0: images.erase(im)
	if gone_t > 0.0:
		gone_t -= delta
		velocity = Vector2.ZERO
		if gone_t <= 0.0: _back()
		return
	if _enter > 0.0:
		_coming(delta)
		velocity = Vector2.ZERO
		return
	daze = maxf(daze - delta * 0.12, 0.0)
	_daze_rest = maxf(_daze_rest - delta, 0.0)
	if _stun > 0.0:
		_stun -= delta
		velocity = Vector2.ZERO
		return
	_call_t -= delta
	_swing_t -= delta
	var ph: Dictionary = _phases()[phase]
	var dist := to.length()
	match state:
		"move":
			velocity = to.normalized() * (def.speed as float) * (SPEED_K + 0.3 * phase) if dist > hit_radius + 46.0 else Vector2.ZERO
			_next_dash -= delta
			if cd <= 0.0: pass      # a great move is due
			elif dist < reach() and _swing_t <= 0.0 and cd > 0.3:
				_begin(BLOW, to)
				return
			elif _next_dash <= 0.0 and dist > LUNGE:
				_dash_dir = to.normalized()
				tele_dir = _dash_dir
				state = "dash"
				state_t = minf((dist - hit_radius - 60.0) / DASH_SPEED, 0.75)
				Sfx.play("enemy_telegraph")
			if cd <= 0.0:
				var pats: Array = ph.patterns
				var i: int = _pat_i % pats.size() if _pat_i >= 0 else choose(pats, dist)
				_pat_i = -1
				_used[i] = _age
				if pats[i].t == "summon": _call_t = CALL_REST
				_begin(pats[i], to)
		"tele":
			velocity = Vector2.ZERO
			_wind -= delta
			if (_pending.t as String) == "charge" or ((_pending.t as String) == "slam" and tele_k() < 0.6):   # aim follows, then commits
				tele_dir = to.normalized()
			if _wind <= 0.0:
				_cast(p)
		"dash":
			velocity = _dash_dir * DASH_SPEED
			if state_t <= 0.0 or dist < reach() * 0.8 or not arena.grow(-hit_radius).has_point(global_position):
				state = "move"
				_next_dash = randf_range(3.0, 4.5) / (1.0 + 0.3 * phase)
				_swing_t = minf(_swing_t, 0.05)
		"leap":
			velocity = Vector2.ZERO
			var k := 1.0 - clampf(state_t / maxf(_leap[2] as float, 0.01), 0.0, 1.0)
			global_position = (_leap[0] as Vector2).lerp(_leap[1] as Vector2, k)
			hop = sin(PI * k) * (_leap[3] as float)
			if state_t <= 0.0:
				hop = 0.0
				state = "move"
				_strike_t = STRIKE_B
				var landed: Callable = _leap[4]
				_leap = []
				if landed.is_valid(): landed.call()
		"bounce":
			velocity = _bounce_v
			var box := arena.grow(-hit_radius)
			if global_position.x < box.position.x and _bounce_v.x < 0.0 or global_position.x > box.end.x and _bounce_v.x > 0.0:
				_turn(p)
			elif global_position.y < box.position.y and _bounce_v.y < 0.0 or global_position.y > box.end.y and _bounce_v.y > 0.0:
				_turn(p)
			tele_dir = _bounce_v.normalized()
			if not _hit_done and global_position.distance_to(p.global_position) < hit_radius + 14.0:
				_hit_done = _strike(p, _bounce_dmg, global_position)
			if _bounces < 0 or state_t <= 0.0:
				state = "move"
				cd = _cadence_of(ph)
		"charge":
			velocity = tele_dir * CHARGE_SPEED
			if not _hit_done and global_position.distance_to(p.global_position) < hit_radius + 14.0:
				_hit_done = _strike(p, _pending.dmg as float, global_position)
			if state_t <= 0.0 or not arena.grow(-hit_radius).has_point(global_position):
				state = "move"
				cd = _cadence_of(ph)
		_:
			state = "move"

func _begin(pat: Dictionary, to: Vector2) -> void:
	_pending = pat
	state = "tele"
	_wind_total = float(pat.get("wind", BossMoves.MOVES[pat.t][2] if BossMoves.MOVES.has(pat.t) else (0.55 if phase == 0 else 0.42)))
	_wind = _wind_total
	tele_dir = to.normalized()
	_radial_off = randf() * TAU
	if (pat.t as String) == "wave":
		_wave_gap = randi() % maxi((pat.n as int) - (pat.gap as int), 1)
	Sfx.play("enemy_telegraph")

## Off the wall and at him again.
func _turn(p: Node2D) -> void:
	_bounces -= 1
	_hit_done = false
	_bounce_v = (p.global_position - global_position).normalized() * _bounce_v.length()
	Fx.shake(self, 9.0, 0.25)
	Fx.burst(get_parent(), global_position, def.color as Color, 14, 90.0)
	Sfx.play("aoe_blast")

func _cast(p: Node2D) -> void:
	var ph: Dictionary = _phases()[phase]
	var pat := _pending
	var par := get_parent()
	if pat.t != "blow": cd = _cadence_of(ph)
	_strike_t = STRIKE_B
	state = "move"
	last_t = pat.t as String
	_swing_t = EVERY if phase == 0 else EVERY * 0.8
	match pat.t as String:
		"blow":
			for h in Player.here:
				var off := h.global_position - global_position
				if not h.health.is_dead() and off.length() < reach() + 14.0 and absf(tele_dir.angle_to(off)) < (pat.arc as float): _strike(h, pat.dmg, global_position)
			Fx.slash(par, global_position, tele_dir, reach() + 14.0, rad_to_deg(pat.arc as float) * 2.0, (def.color as Color).lerp(Color(0.95, 0.9, 0.85), 0.4), 0.2)
			Fx.shake(self, 2.5, 0.12)
		"slam":
			var at := slam_point(pat)
			var blow := AoeZone.spawn(par, at, pat.radius as float, 0.05, pat.dmg as float, def.color as Color)
			blow.art = pat.get("art", "")
			blow.effect = "stun"
			var off2 := randf() * TAU
			for i in (pat.n as int):
				var d2 := Vector2.RIGHT.rotated(off2 + TAU * i / (pat.n as int))
				Projectile.spawn(par, at + d2 * 20.0, d2 * (pat.speed as float), pat.ring_dmg as float, def.color as Color, true).art = pat.get("art", "")
			Fx.shake(self, 9.0, 0.3)
			if int(pat.get("repeat", 1)) > 1:   # follow straight up with the next slam, a shorter wind-up
				_pending = pat.duplicate()
				_pending.repeat = int(pat.repeat) - 1
				state = "tele"
				_wind_total = 0.38
				_wind = _wind_total
				cd = 0.0
		"radial":
			var n: int = pat.n
			var off := _radial_off
			for i in n:
				var d := Vector2.RIGHT.rotated(off + TAU * i / n)
				Projectile.spawn(par, global_position, d * (pat.speed as float), pat.dmg as float, def.color as Color, true).art = pat.get("art", "")
		"volley":
			var n: int = pat.n
			var base := (p.global_position - global_position).normalized()
			for i in n:
				var a := deg_to_rad(lerpf(-(pat.spread as float) * 0.5, (pat.spread as float) * 0.5, 0.5 if n == 1 else float(i) / (n - 1)))
				Projectile.spawn(par, global_position, base.rotated(a) * (pat.speed as float), pat.dmg as float, def.color as Color, true)
		"zones":
			var n: int = pat.count
			for i in n:
				var pos := p.global_position
				match pat.mode as String:
					"random":
						pos = arena.position + Vector2(randf_range(80.0, arena.size.x - 80.0), randf_range(80.0, arena.size.y - 80.0))
					"ring":
						pos = p.global_position + Vector2.RIGHT.rotated(TAU * i / n) * 140.0
					"player":
						pos = p.global_position + (Vector2.ZERO if i == 0 else Vector2(randf_range(-160, 160), randf_range(-160, 160)))
				AoeZone.spawn(par, pos, pat.radius as float, pat.delay as float, pat.dmg as float, def.color as Color).art = pat.get("art", "")
		"charge":
			state = "charge"
			state_t = CHARGE_TIME
			_hit_done = false
		"summon":
			if spawn_cb.is_valid():
				for i in (pat.n as int):
					spawn_cb.call(pat.id as String, global_position + Vector2.RIGHT.rotated(TAU * i / (pat.n as int)) * 80.0)
		"wave":
			var n: int = pat.n
			var gap: int = _wave_gap
			for i in n:
				if i >= gap and i < gap + (pat.gap as int):
					continue
				var x := arena.position.x + arena.size.x * (float(i) + 0.5) / n
				var bar := Projectile.spawn(par, Vector2(x, arena.position.y + 20.0), Vector2.DOWN * (pat.speed as float), pat.dmg as float, def.color as Color, true)
				bar.radius = 12.0
				bar.art = pat.get("art", "")
				bar.life = arena.size.y / (pat.speed as float) + 0.2   # all the way down the room (the default 2 s ran out partway)
		_:   # a signature
			BossMoves.cast(self, p, pat.t as String, phase >= 1)
			cd = maxf(cd, float(pat.get("rest", 1.4)))
	Sfx.play("boss_attack")

## Where a slam lands: `reach` ahead along the aim, kept inside the room when he stands against a wall.
func slam_point(pat: Dictionary, dir: Vector2 = tele_dir) -> Vector2:
	var at := global_position + dir * float(pat.get("reach", 120.0))
	return at.clamp(arena.position + Vector2(30, 30), arena.end - Vector2(30, 30))

func _draw() -> void:
	if gone_t > 0.0 or is_queued_for_deletion():
		return
	var pulse := 0.5 + 0.5 * sin(_age * 3.0)
	if Fx.solid(get_parent()) != null:
		if not _lit:
			_lit = true
			Auras.boss(self, Spells.now)
	else:
		draw_circle(Vector2.ZERO, hit_radius * (1.5 + 0.15 * pulse), Color((def.color as Color).r, (def.color as Color).g, (def.color as Color).b, 0.10 + 0.06 * phase))
	super._draw()
