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
var _dash_dir: Vector2 = Vector2.ZERO
var _next_dash: float = 1.2
var last_t: String = ""   ## the pattern that fired last (drives the strike pose)

## Bosses are fast and relentless: attacks come at 0.6x the data cadence, wind-ups are short, and between attacks they dash around the arena.
const CADENCE_K := 0.6
const SPEED_K := 1.7
const DASH_SPEED := 640.0
const DASH_TIME := 0.26
const DASH_TOUCH_DMG := 10.0
const CHARGE_SPEED := 720.0
const CHARGE_TIME := 0.7   ## a charge covers CHARGE_SPEED * CHARGE_TIME (the telegraph lane shows exactly that)

## Bosses are immovable: no knockback, and the player's body never shoves them (see _think).
func knockback(_v: Vector2) -> void:
	pass

func pull_to(_pos: Vector2) -> void:
	pass

func _cadence_of(ph: Dictionary) -> float:
	return (ph.cadence as float) * CADENCE_K

func tele_k() -> float:
	return 1.0 - clampf(_wind / maxf(_wind_total, 0.01), 0.0, 1.0)

func _init_def() -> Dictionary:
	return BossesData.get_def(def_id)

func _ready() -> void:
	super._ready()
	title = def.get("name", def_id) as String
	cd = 0.8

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

func _think(delta: float, p: Node2D, to: Vector2) -> void:
	_update_phase()
	if _stun > 0.0:
		_stun -= delta
		velocity = Vector2.ZERO
		return
	var ph: Dictionary = _phases()[phase]
	var dist := to.length()
	match state:
		"move":
			velocity = to.normalized() * (def.speed as float) * (SPEED_K + 0.3 * phase) if dist > 90.0 else Vector2.ZERO
			_next_dash -= delta
			if _next_dash <= 0.0 and cd > 0.35:   # a repositioning dash: flank the player, or peel away when crowded
				_dash_dir = to.normalized().rotated(randf_range(0.7, 1.4) * (1.0 if randf() < 0.5 else -1.0))
				if dist < 120.0:
					_dash_dir = -to.normalized().rotated(randf_range(-0.6, 0.6))
				state = "dash"
				state_t = DASH_TIME
				_hit_done = false
			if cd <= 0.0:
				var pats: Array = ph.patterns
				_pending = pats[_pat_i % pats.size()] as Dictionary
				_pat_i += 1
				state = "tele"
				_wind_total = float(_pending.get("wind", 0.55 if phase == 0 else 0.42))
				_wind = _wind_total
				tele_dir = to.normalized()
				_radial_off = randf() * TAU
				if (_pending.t as String) == "wave":
					_wave_gap = randi() % maxi((_pending.n as int) - (_pending.gap as int), 1)
				Sfx.play("enemy_telegraph")
		"tele":
			velocity = Vector2.ZERO
			_wind -= delta
			if (_pending.t as String) == "charge" or ((_pending.t as String) == "slam" and tele_k() < 0.6):   # aim follows, then commits
				tele_dir = to.normalized()
			if _wind <= 0.0:
				_cast(p)
		"dash":
			velocity = _dash_dir * DASH_SPEED
			if not _hit_done and global_position.distance_to(p.global_position) < hit_radius + 14.0:
				_hit_done = _strike(p, DASH_TOUCH_DMG, global_position)
			if state_t <= 0.0 or not arena.grow(-hit_radius).has_point(global_position):
				state = "move"
				_next_dash = randf_range(0.8, 1.6) / (1.0 + 0.3 * phase)
		"charge":
			velocity = tele_dir * CHARGE_SPEED
			if not _hit_done and global_position.distance_to(p.global_position) < hit_radius + 14.0:
				_hit_done = _strike(p, _pending.dmg as float, global_position)
			if state_t <= 0.0 or not arena.grow(-hit_radius).has_point(global_position):
				state = "move"
				cd = _cadence_of(ph)
		_:
			state = "move"

func _cast(p: Node2D) -> void:
	var ph: Dictionary = _phases()[phase]
	var pat := _pending
	var par := get_parent()
	cd = _cadence_of(ph)
	_strike_t = 0.3
	state = "move"
	last_t = pat.t as String
	match pat.t as String:
		"slam":
			var at := slam_point(pat)
			AoeZone.spawn(par, at, pat.radius as float, 0.05, pat.dmg as float, def.color as Color).art = pat.get("art", "")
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
	Sfx.play("boss_attack")

## Where a slam lands: `reach` ahead along the aim, kept inside the room when he stands against a wall.
func slam_point(pat: Dictionary) -> Vector2:
	var at := global_position + tele_dir * float(pat.get("reach", 120.0))
	return at.clamp(arena.position + Vector2(30, 30), arena.end - Vector2(30, 30))

func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_age * 3.0)
	draw_circle(Vector2.ZERO, hit_radius * (1.5 + 0.15 * pulse), Color((def.color as Color).r, (def.color as Color).g, (def.color as Color).b, 0.10 + 0.06 * phase))
	super._draw()
