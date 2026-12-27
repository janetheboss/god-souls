class_name FoeMoves
extends RefCounted
## Ways of fighting beyond Enemy's four (melee, ranged, charger, lobber), one row of data each (EnemiesData "behavior"):
##   burst  runs at him, swells and blows itself up (def.last: also when slain, after a warning)
##   leap   jumps onto where he stood
##   beam   aims a line that follows him, then holds still and burns along it
##   quake  strikes the ground all round itself: a blast, then a ring with gaps, or spikes in rows (def.spikes)
##   blink  is gone, and is behind him
##   call   breeds small ones (def.brood) up to def.most, and spits when it has them
##   mend   heals the foes round it, and throws fire when none is hurt
## Every one warns first (Telegraph, or a Hazard's own mark), and a stun breaks what it was doing.

const AIR := 0.5          ## seconds a leap lasts
const HOLD := 0.45        ## seconds a beam holds still before it burns
const GONE := 0.5

static func _mark(e: Enemy, at: Vector2, kind: String, d: Dictionary) -> void:
	d["col"] = e.def.color
	d["dmg"] = d.get("dmg", 1.0) * e._dmg()
	var z := Hazard.cast(e.get_parent(), at, kind, d, e)
	e.marks.append(z)

## Whatever it had begun is off.
static func broken(e: Enemy) -> void:
	for z in e.marks:
		if is_instance_valid(z) and (z as Hazard).t < (z as Hazard).warn(): (z as Node).queue_free()
	e.marks.clear()
	e.hop = 0.0
	if e.state == "gone": _back(e)
	if e.state.begins_with("t_"): FoeTricks.broken(e)

static func _back(e: Enemy) -> void:
	e.health.invulnerable = false
	e.visible = true

## It has fallen: some go off a moment later, where all can see it coming.
static func fell(e: Enemy) -> void:
	FoeTricks.fell(e)
	if e.uncounted or not e.def.has("last"):
		return
	Hazard.cast(e.get_parent(), e.global_position, "circle", {"warn": e.def.last, "dur": 0.35, "r": e.def.aoe, "dmg": e._dmg() * 0.8, "col": e.def.color})

static func think(e: Enemy, p: Node2D, to: Vector2, way: Vector2, clear: bool) -> void:
	var d := e.def
	var dist := to.length()
	var dir := to.normalized()
	var spd := d.speed as float
	var ready := e.cd <= 0.0 and clear and dist <= (d.range as float)
	if e.state == "tele":
		e.velocity = Vector2.ZERO
	match d.behavior as String:
		"burst":
			match e.state:
				"move":
					e.velocity = way * spd
					if ready: e._begin_tele(dir)
				"tele":
					e.velocity = dir * spd * 0.35
					if e.state_t <= 0.0:
						Hazard.cast(e.get_parent(), e.global_position, "circle", {"warn": 0.03, "dur": 0.35, "r": d.aoe, "dmg": e._dmg(), "col": d.color})
						e.def = d.duplicate()
						e.def.erase("last")
						e.health.take_damage(1e12)
		"leap":
			match e.state:
				"move":
					e.velocity = way * spd if dist > 110.0 or not clear else -dir * spd * 0.4
					if ready:
						e._begin_tele(dir)
						e.aim = p.global_position
						_mark(e, e.aim, "circle", {"warn": (d.tele as float) + AIR, "dur": 0.3, "r": d.aoe})
				"tele":
					if e.state_t <= 0.0:
						e.state = "leap"
						e.state_t = AIR
						e.leap_v = (e.aim - e.global_position) / AIR
				"leap":
					e.velocity = e.leap_v
					e.hop = sin(PI * clampf(e.state_t / AIR, 0.0, 1.0)) * 80.0
					if e.state_t <= 0.0:
						e.hop = 0.0
						e.marks.clear()
						e._end_attack()
		"beam":
			match e.state:
				"move":
					_keep(e, way, dir, dist, clear)
					if ready: e._begin_tele(dir)
				"tele":
					if e.state_t > HOLD: e.tele_dir = dir
					elif e.marks.is_empty():
						_mark(e, e.global_position, "beam", {"warn": HOLD, "dur": 0.45, "a0": e.tele_dir.angle(), "len": 640.0, "w": 26.0, "skip": 20.0})
					if e.state_t <= 0.0:
						e.marks.clear()
						e._end_attack()
		"quake":
			match e.state:
				"move":
					e.velocity = way * spd if dist > (d.aoe as float) * 0.7 or not clear else Vector2.ZERO
					if ready and dist < d.aoe:
						e._begin_tele(dir)
						_mark(e, e.global_position, "circle", {"warn": d.tele, "dur": 0.3, "r": d.aoe})
				"tele":
					if e.state_t <= 0.0:
						if d.get("spikes", false):
							for k in 5:
								for i in 4:
									_mark(e, e.global_position + Vector2.from_angle(dir.angle() + TAU * k / 5.0) * ((d.aoe as float) + 40.0 + 58.0 * i), "circle", {"skin": "ice", "warn": 0.3 + 0.1 * i, "dur": 0.35, "r": 32.0, "dmg": 0.7})
						else:
							var g := randf() * TAU
							_mark(e, e.global_position, "ring", {"warn": 0.05, "dur": 1.3, "v": 230.0, "r0": d.aoe, "thick": 22.0, "gaps": [[g, 0.5], [g + 2.1, 0.5], [g + 4.2, 0.5]], "dmg": 0.7})
						Fx.shake(e, 5.0, 0.2)
						e.marks.clear()
						e._end_attack()
		"blink":
			match e.state:
				"move":
					e.velocity = way * spd if dist > 230.0 or not clear else dir.orthogonal() * spd * 0.7
					if ready:
						if dist <= (d.reach as float): e._begin_tele(dir)
						else:
							Fx.burst(e.get_parent(), e.global_position, d.color as Color, 14, 60.0)
							if d.has("pool"): _mark(e, e.global_position, "circle", {"warn": 0.4, "dur": d.pool, "r": 58.0, "dmg": 0.4, "tick": 0.7, "effect": "chill"})
							e.state = "gone"
							e.state_t = GONE
							e.health.invulnerable = true
							e.visible = false
				"gone":
					e.velocity = Vector2.ZERO
					if e.state_t <= 0.0:
						var rm := e.get_parent() as Room
						var at := p.global_position - ((p as Player).facing if p is Player else dir) * 62.0
						if rm != null and (rm.solid_at(at) or not rm.map.clear_line(p.global_position, at)): at = rm._free(p.global_position + dir.orthogonal() * 50.0)
						e.global_position = at
						_back(e)
						Stage.jumped(e)      # once it is visible: the engine ignores this for hidden things
						Fx.ring(e.get_parent(), at, 60.0, d.color as Color, 0.3)
						e._begin_tele((p.global_position - at).normalized())
				"tele":
					if e.state_t <= 0.0:
						if dist <= (d.reach as float) + 14.0 and absf(e.tele_dir.angle_to(to)) < 1.2: e._strike(p, e._dmg(), e.global_position)
						e._end_attack()
		"call", "mend":
			match e.state:
				"move":
					_keep(e, way, dir, dist, clear)
					if not ready: return
					e._begin_tele(dir)
					e.errand = _errand(e)
					if e.errand.is_empty():
						AoeZone.spawn(e.get_parent(), p.global_position, d.aoe as float, d.tele as float, e._dmg(), d.color as Color).art = d.get("spell", "")
				"tele":
					if e.state_t <= 0.0:
						if d.behavior == "call": _breed(e)
						else: _heal(e)
						e.errand = []
						e._end_attack()

## Back when he comes near, after him when he goes, round him between.
static func _keep(e: Enemy, way: Vector2, dir: Vector2, dist: float, clear: bool) -> void:
	var pref := e.def.pref as float
	var spd := e.def.speed as float
	if dist > pref + 40.0 or not clear: e.velocity = way * spd
	elif dist < pref - 70.0: e.velocity = -dir * spd
	else: e.velocity = dir.orthogonal() * spd * 0.5

## What it could do better than throw something: the places of its brood, or who needs mending.
static func _errand(e: Enemy) -> Array:
	var rm := e.get_parent() as Room
	if rm == null:
		return []
	if e.def.behavior == "call":
		e.brood = e.brood.filter(func(x: Variant) -> bool: return is_instance_valid(x))
		var out: Array = []
		for i in mini(2, (e.def.most as int) - e.brood.size()):
			out.append(rm._free(e.global_position + Vector2.from_angle(e.tele_dir.angle() + (0.8 if i == 0 else -0.8)) * 56.0))
		return out
	return rm.enemies.filter(func(x: Variant) -> bool:
		return is_instance_valid(x) and x != e and not x is Boss and not (x as Enemy).health.is_dead() and (x as Enemy).health.current < (x as Enemy).health.max_health * 0.85 and (x as Enemy).global_position.distance_to(e.global_position) < 330.0).slice(0, 4)

static func _breed(e: Enemy) -> void:
	for at in e.errand:
		var x := (e.get_parent() as Room).add_enemy(e.def.brood as String, at as Vector2)
		x.uncounted = true      # they can be bred without end: worth nothing
		Fx.burst(e.get_parent(), at as Vector2, e.def.color as Color, 12, 50.0)
		e.brood.append(x)

static func _heal(e: Enemy) -> void:
	for x in e.errand:
		if not is_instance_valid(x) or (x as Enemy).health.is_dead(): continue
		var h := (x as Enemy).health
		h.current = minf(h.current + h.max_health * (0.22 if (x as Enemy).kind == "" else 0.05), h.max_health)
		Fx.beam(e.get_parent(), e.global_position, ((x as Enemy).global_position - e.global_position).normalized(), e.global_position.distance_to((x as Enemy).global_position), 3.0, e.def.color as Color, 0.25)
		Fx.ring(e.get_parent(), (x as Enemy).global_position, 40.0, Color(0.5, 1.0, 0.5), 0.4)
