class_name Boss
extends Enemy
## Multi-phase boss driven by BossesData patterns. Each phase has its own cadence and pattern list.

signal phase_changed(phase: int)

var phase: int = 0
var arena: Rect2 = Rect2(0, 0, 1200, 660)
var spawn_cb: Callable = Callable()   ## (enemy_id: String, pos: Vector2) -> void, set by the Room
var title: String = ""
var _pat_i: int = 0
var _wind: float = 0.0
var _pending: Dictionary = {}
var _stun: float = 0.0
var _wind_total: float = 0.9
var _radial_off: float = 0.0   ## burst angle offset and wave gap are rolled when the wind-up starts so they can be shown
var _wave_gap: int = 0

func tele_k() -> float:
	return 1.0 - clampf(_wind / maxf(_wind_total, 0.01), 0.0, 1.0)

func _init_def() -> Dictionary:
	return BossesData.get_def(def_id)

func _ready() -> void:
	super._ready()
	title = def.get("name", def_id) as String
	cd = 1.5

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
		_pat_i = 0
		_stun = 1.0
		_pending = {}
		state = "move"
		Fx.ring(get_parent(), global_position, 260.0, def.color as Color, 0.6)
		Sfx.play("boss_phase")
		phase_changed.emit(phase)

func _think(delta: float, p: Player, to: Vector2) -> void:
	_update_phase()
	if _stun > 0.0:
		_stun -= delta
		velocity = Vector2.ZERO
		return
	var ph: Dictionary = _phases()[phase]
	var dist := to.length()
	match state:
		"move":
			velocity = to.normalized() * (def.speed as float) if dist > 160.0 else Vector2.ZERO
			if cd <= 0.0:
				var pats: Array = ph.patterns
				_pending = pats[_pat_i % pats.size()] as Dictionary
				_pat_i += 1
				state = "tele"
				_wind_total = 0.9 if phase == 0 else 0.75
				_wind = _wind_total
				tele_dir = to.normalized()
				_radial_off = randf() * TAU
				if (_pending.t as String) == "wave":
					_wave_gap = randi() % maxi((_pending.n as int) - (_pending.gap as int), 1)
				Sfx.play("enemy_telegraph")
		"tele":
			velocity = Vector2.ZERO
			_wind -= delta
			if (_pending.t as String) == "charge":
				tele_dir = to.normalized()
			if _wind <= 0.0:
				_cast(p)
		"charge":
			velocity = tele_dir * 520.0
			if not _hit_done and global_position.distance_to(p.global_position) < hit_radius + 14.0:
				_hit_done = p.hurt(_pending.dmg as float, global_position)
			if state_t <= 0.0 or not arena.grow(-hit_radius).has_point(global_position):
				state = "move"
				cd = (ph.cadence as float)
		_:
			state = "move"

func _cast(p: Player) -> void:
	var ph: Dictionary = _phases()[phase]
	var pat := _pending
	var par := get_parent()
	cd = ph.cadence as float
	_strike_t = 0.3
	state = "move"
	match pat.t as String:
		"radial":
			var n: int = pat.n
			var off := _radial_off
			for i in n:
				var d := Vector2.RIGHT.rotated(off + TAU * i / n)
				Projectile.spawn(par, global_position, d * (pat.speed as float), pat.dmg as float, def.color as Color, true)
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
				AoeZone.spawn(par, pos, pat.radius as float, pat.delay as float, pat.dmg as float, def.color as Color)
		"charge":
			state = "charge"
			state_t = 0.7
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
				Projectile.spawn(par, Vector2(x, arena.position.y + 20.0), Vector2.DOWN * (pat.speed as float), pat.dmg as float, def.color as Color, true).radius = 12.0
	Sfx.play("boss_attack")

func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_age * 3.0)
	draw_circle(Vector2.ZERO, hit_radius * (1.5 + 0.15 * pulse), Color((def.color as Color).r, (def.color as Color).g, (def.color as Color).b, 0.10 + 0.06 * phase))
	super._draw()
