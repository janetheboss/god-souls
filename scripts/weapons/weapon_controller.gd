class_name WeaponController
extends Node
## Runs weapon attack logic from WeaponsData. Appearance/VFX are separate (Fx); form only tints.
## Damage timing: attacks resolve after def.windup via a small action queue.

signal hit_landed(target: Node2D, amount: float, crit: bool)
signal special_used

## Power (0-100) pays for skills: every swing or shot that lands fills it by its own weight, so fast weapons gain no faster.
const POWER_MAX := 100.0
const POWER_PER_S := 13.0      ## for a weapon that never misses
const POWER_REGEN := 2.5
const LEECH_PER_S := 0.05
var _leech_left: float = 0.0
const SKILL_LEECH := 0.3       ## skills hit many: they steal this share of the life a blow would
var power: float = 50.0
var skill_hit: bool = false    ## the hit being reported came from a skill (relics and sets weigh it less)
var power_share: float = 1.0    ## what the demon's terms leave of it
var _paid: bool = false        ## this swing has already given its Power

const DASH_WINDOW := 0.3

var player: Player
var weapon_id: String = ""
var def: Dictionary = {}
var form_index: int = 0
var ammo: int = 0
var reload_left: float = 0.0
var charging: bool = false
var charge: float = 0.0
var total_hits: int = 0
var rng := RandomNumberGenerator.new()
var anim: float = 0.0          ## 1 -> 0 swing animation progress (read by Player._draw)
var anim_dur: float = 0.25
var anim_side: float = 1.0
var anim_special: bool = false
var anim_skill: bool = false    ## it only looks like the special: a skill is being cast
var anim_step: int = 0          ## combo step (0-based) of the current basic swing
var anim_dash: bool = false     ## the current basic swing started inside the dash window
var _cd: float = 0.0
var swing_t: float = 0.0        ## seconds since the current swing started
var _buffer_t: float = 0.0      ## a tap during the cooldown, kept briefly so tapped combos chain like held ones
var _buffer_dir: Vector2 = Vector2.ZERO
const BUFFER := 0.15
const PLANT_MIN := 0.1          ## shots with no windup still plant him this long, so the shot reads
var _special_cd: float = 0.0
var _combo: int = 0
var _combo_t: float = 0.0
var _queue: Array = []
var last_heavy: bool = false     ## the hit just landed was a heavy attack (see is_heavy)
var frenzy: int = 0              ## claws: hits in a row (def.frenzy): faster slashes and healing; lost after a pause
var _frenzy_t: float = 0.0

## The swing's blow has landed: from here moving cuts the follow-through (Player._physics_process).
func swing_landed() -> bool:
	return swing_t >= maxf(float(def.get("windup", 0.0)), PLANT_MIN)

## The game's one meaning of a "heavy attack" (set powers read it): the combo's last hit, or the special.
func _special() -> bool:
	return anim_special and not anim_skill

func is_heavy() -> bool:
	return _special() or anim_step == (def.get("combo", [1.0]) as Array).size() - 1

func equip(id: String) -> void:
	weapon_id = id
	def = WeaponsData.get_def(id)
	ammo = def.get("mag", 0) as int
	reload_left = 0.0
	charging = false
	_cd = 0.0
	_special_cd = 0.0
	_combo = 0
	frenzy = 0
	_queue.clear()

func tier_color() -> Color:
	return WeaponsData.TIER_COLORS[clampi(form_index / 2, 0, 3)]

func form_name() -> String:
	return (def.get("forms", [""]) as Array)[clampi(form_index, 0, 7)] as String

# --- derived stats -------------------------------------------------------------
func _m(stat: String) -> float: return player.mods.total(stat)
func _dmg() -> float: return (def.damage as float) * (1.0 + _m("damage"))
func _reach(base: float) -> float: return base * (1.0 + _m("range"))
func _basic_cd() -> float: return (def.cooldown as float) / (1.0 + _m("attack_speed") + (player.effects.haste() if player.effects != null else 0.0) + frenzy * float(def.get("frenzy", {}).get("speed", 0.0)))
func _special_cooldown(base: float) -> float: return base * (1.0 - _m("special_cd"))

## How far a plain blow reaches from him: near enough to strike without a step.
func arm_length() -> float:
	if def.kind == "slam":
		return _reach(def.offset as float) + _reach(def.range as float) * 0.4
	return _reach(def.get("range", 400.0) as float) * 0.85

func can_act() -> bool:
	return player != null and not player.health.is_dead() and not def.is_empty()

# --- input entry points --------------------------------------------------------
func press_primary(dir: Vector2) -> bool:
	if player.skills != null and player.skills.whirling():
		return false
	if not can_act() or _cd > 0.0 or charging or reload_left > 0.0:
		if _cd > 0.0 and can_act():
			_buffer_t = BUFFER
			_buffer_dir = dir
		return false
	_buffer_t = 0.0
	var kind: String = def.kind
	var d := dir.normalized() if dir != Vector2.ZERO else player.facing
	player.facing = d
	var dash := player.dash_since < DASH_WINDOW
	var dash_def: Dictionary = def.dash
	var mult := 1.0
	if dash:
		mult = dash_def.get("mult", 1.0) as float
		if dash_def.get("reload", false) as bool and def.has("mag"):
			ammo = def.mag
	_cd = _basic_cd()
	if _combo_t <= 0.0:
		_combo = 0
	var combo: Array = def.get("combo", [1.0]) as Array
	var cm: float = combo[_combo % combo.size()] as float
	anim_step = _combo % combo.size()
	anim_dash = dash
	_combo = (_combo + 1) % combo.size()
	_combo_t = 0.8
	_start_anim(false, _basic_cd())
	Sfx.play("attack_" + weapon_id)
	match kind:
		"arc":
			if def.has("step"):   # claws: every slash drives him forward into the foe
				player.lunge(d, def.step as float)
			_later(def.windup, func() -> void: _arc(player.global_position, d, _reach(def.range), def.arc, _dmg() * mult * cm, _combo_color()))
		"thrust":
			var fin: Dictionary = def.get("finisher", {})
			if not fin.is_empty() and anim_step == combo.size() - 1:   # last hit of the combo: a wide sweep instead of a thrust
				_later(def.windup, func() -> void: _arc(player.global_position, d, _reach(fin.range), fin.arc, _dmg() * mult * cm, _combo_color()))
			else:
				_later(def.windup, func() -> void: _line(d, _reach(def.range), def.width, _dmg() * mult * cm))
		"slam":
			_later(def.windup, func() -> void:
				var at := player.global_position + d * _reach(def.offset)
				_impact(at, _reach(def.range), _circle(at, _reach(def.range), _dmg() * mult * cm, 120.0), false))
		"projectile":
			if def.has("mag"):
				if ammo <= 0:
					start_reload()
					return false
				ammo -= 1
			var n: int = 1 + int(_m("proj_count")) + (dash_def.get("extra_count", 0) as int if dash else 0)
			_fire(d, n, def.spread, def.speed, _dmg() * mult, def.pierce as int + int(_m("pierce")), _spread_for(n))
			var rec: float = def.get("recoil", 0.0) as float
			if rec > 0.0:
				player.lunge(-d, rec)
	return true

func press_special(dir: Vector2) -> bool:
	if not can_act() or _special_cd > 0.0 or charging or reload_left > 0.0:
		return false
	if player.set_fx != null and player.set_fx.owns_special():   # Tempest set: the bow's special becomes the barrage
		if not player.set_fx.tempest_special(dir):
			return false
		special_used.emit()
		_special_cd = _special_cooldown(def.special.cooldown as float)
		return true
	var sp: Dictionary = def.special
	player.facing = dir.normalized() if dir != Vector2.ZERO else player.facing
	if (sp.charge as float) > 0.0:
		charging = true
		charge = 0.0
		return true
	_fire_special(1.0)
	return true

func release_special() -> void:
	if not charging:
		return
	charging = false
	var r := clampf(charge / (def.special.charge as float), 0.0, 1.0)
	charge = 0.0
	_fire_special(0.35 + 0.65 * r)

func start_reload() -> void:
	if def.has("mag") and reload_left <= 0.0 and ammo < (def.mag as int):
		reload_left = def.reload as float
		Sfx.play("reload")

# --- special attacks -----------------------------------------------------------
func _fire_special(power: float) -> void:
	special_used.emit()
	var sp: Dictionary = def.special
	var d := player.facing
	var dmg := _dmg() * (sp.mult as float) * power
	_special_cd = _special_cooldown(sp.cooldown as float)
	anim_dash = false
	_start_anim(true, 0.35)
	Sfx.play("special_" + weapon_id)
	match sp.type as String:
		"spin":
			_arc(player.global_position, d, _reach(sp.range), 360.0, dmg, tier_color())
		"charge_thrust":
			player.lunge(d, 90.0)
			_line(d, _reach(sp.range), 40.0, dmg)
		"shockwave":
			_impact(player.global_position, _reach(sp.radius), _circle(player.global_position, _reach(sp.radius), dmg, sp.knockback as float), true)
		"charge_shot":
			var n := 1 + int(_m("proj_count"))
			_fire(d, n, 0.0, sp.speed, dmg, (sp.pierce as int) + int(_m("pierce")), _spread_for(n))
			Fx.shake(player, 3.0 + 6.0 * power, 0.2)
			player.lunge(-d, 10.0 + 20.0 * power)
		"fan":   # fan the hammer: every round left in the cylinder, fast and loose, then the reload
			if ammo <= 0:
				start_reload()
				_special_cd = 0.0
				return
			var shots := ammo
			for i in shots:
				_later((sp.interval as float) * i, func() -> void:
					if ammo <= 0 or reload_left > 0.0:
						return
					ammo -= 1
					_fire(player.facing, 1 + int(_m("proj_count")), sp.spread as float, def.speed, dmg, def.pierce as int + int(_m("pierce")), _spread_for(1 + int(_m("proj_count"))))
					player.lunge(-player.facing, 6.0)
					Fx.shake(player, 4.0, 0.08)
					Sfx.play("attack_gun"))
			_later((sp.interval as float) * shots + 0.05, start_reload)
		"flurry":
			var hits: int = sp.hits
			for i in hits:
				_later(0.06 * i, func() -> void: _arc(player.global_position, d, _reach(sp.range), 120.0, dmg, tier_color()))
		"pounce":   # leap onto the closest foe and shred it: a flurry of slashes, the last one a heavy cross
			var ptgt := _nearest_target(sp.seek as float)
			var pplan := lunge_plan(d, center_of(ptgt) - player.global_position if ptgt != null else Vector2.ZERO, ptgt != null, sp.lunge as float)
			var pd := pplan[0] as Vector2
			player.lunge(pd, pplan[1] as float)
			var nh: int = sp.hits
			for i in nh:
				var last := i == nh - 1
				_later(0.1 + 0.045 * i, func() -> void:
					_arc(player.global_position, pd.rotated(0.35 * (1.0 if i % 2 == 0 else -1.0)), _reach(sp.range), 150.0, dmg * (2.0 if last else 1.0), _combo_color())
					if last:
						Fx.shake(player, 7.0, 0.2)
						Fx.hitstop(player, 0.07))
		"lunge":
			var tgt := _nearest_target(sp.seek as float)
			var plan := lunge_plan(d, center_of(tgt) - player.global_position if tgt != null else Vector2.ZERO, tgt != null, sp.lunge as float)
			d = plan[0] as Vector2
			player.lunge(d, plan[1] as float)
			_later(0.08, func() -> void: _arc(player.global_position, d, _reach(sp.range), 130.0, dmg, Color(1.0, 0.5, 0.2), sp.burn as float))
		"pull":
			_arc(player.global_position, d, _reach(sp.range), sp.arc, dmg, tier_color(), 0.0, sp.stop as float)

## Closest damageable target within `seek` px (by body gap), or null.
func _nearest_target(seek: float) -> Node2D:
	var best: Node2D = null
	var best_gap := seek
	for t in _targets():
		var g := gap(t, player.global_position)
		if g < best_gap:
			best_gap = g
			best = t
	return best

## Claws special: aim at the closest enemy instead of the cursor and stop next to it (never longer than max_len). Returns [direction, distance].
static func lunge_plan(aim: Vector2, to_enemy: Vector2, has_enemy: bool, max_len: float) -> Array:
	if not has_enemy or to_enemy.length() < 1.0:
		return [aim, max_len]
	return [to_enemy.normalized(), minf(max_len, maxf(to_enemy.length() - 40.0, 0.0))]

# --- hit shapes ----------------------------------------------------------------
func _targets() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for n in player.get_tree().get_nodes_in_group("damageable"):
		out.append(n as Node2D)
	return out

## Targets expose body_c (offset of the body centre from their origin) and body_rx/body_ry (half extents of the
## sprite's body), so hits land on the whole body, not just the feet. Others fall back to a circle at the origin.
static func center_of(t: Node2D) -> Vector2:
	var c: Variant = t.get("body_c")
	return t.global_position + (c as Vector2 if c != null else Vector2.ZERO)

## Distance from point p to the target's body ellipse (<= 0 when inside).
static func gap(t: Node2D, p: Vector2) -> float:
	var rx: Variant = t.get("body_rx")
	if rx == null:
		var r: Variant = t.get("hit_radius")
		return p.distance_to(t.global_position) - (r as float if r != null else 18.0)
	var ry := t.get("body_ry") as float
	var q := p - center_of(t)
	q.y *= (rx as float) / maxf(ry, 1.0)   # squash the ellipse into a circle of radius rx
	return q.length() - (rx as float)

func _radius_of(t: Node2D) -> float:
	var rx: Variant = t.get("body_rx")
	if rx != null:
		return ((rx as float) + (t.get("body_ry") as float)) * 0.5
	var r: Variant = t.get("hit_radius")
	return r as float if r != null else 18.0

func _arc(origin: Vector2, d: Vector2, rng_len: float, arc_deg: float, dmg: float, col: Color, burn: float = 0.0, pull_stop: float = 0.0) -> void:
	if weapon_id == "claws":   # three parallel gashes, not a blade's crescent
		Fx.claw(player.get_parent(), origin + d * rng_len * 0.55, d, rng_len, col, anim_side)
	else:
		Fx.slash(player.get_parent(), origin, d, rng_len, arc_deg, col)
	var half := deg_to_rad(arc_deg) * 0.5
	for t in _targets():
		var to := center_of(t) - origin
		var g := gap(t, origin)
		if g <= rng_len and (arc_deg >= 360.0 or g <= 12.0 or absf(d.angle_to(to)) <= half + asin(clampf(_radius_of(t) / maxf(to.length(), 1.0), 0.0, 1.0))):   # the body's angular width counts
			if _hit(t, dmg, origin, burn) and pull_stop > 0.0 and t.has_method("pull_to"):
				t.pull_to(origin + d * pull_stop)

func _line(d: Vector2, length: float, width: float, dmg: float) -> void:
	var o := player.global_position
	Fx.beam(player.get_parent(), o, d, length, width, tier_color())
	for t in _targets():
		var to := center_of(t) - o
		var r := _radius_of(t)
		var along := to.dot(d)
		if along > -r and along <= length + r and absf(to.cross(d)) <= width * 0.5 + r:
			_hit(t, dmg, o)

## Returns how many targets were hit.
func _circle(center: Vector2, radius: float, dmg: float, kb: float) -> int:
	dmg *= 1.0 + _m("area_dmg")
	Fx.ring(player.get_parent(), center, radius, tier_color())
	var hits := 0
	for t in _targets():
		if gap(t, center) <= radius and _hit(t, dmg, center):
			hits += 1
			if t.has_method("knockback"):
				t.knockback((t.global_position - center).normalized() * kb)
	return hits

## Hammer weight: every slam shakes the screen and throws up a shock ring and debris; a slam that connects freezes for a beat.
func _impact(center: Vector2, radius: float, hits: int, big: bool) -> void:
	var fx := player.get_parent()
	Fx.shake(player, 16.0 if big else 9.0, 0.38 if big else 0.26)
	Fx.ring(fx, center, radius * 0.55, Color(1.0, 0.85, 0.5), 0.22)
	Fx.burst(fx, center, Color(0.55, 0.45, 0.35), 16 if big else 11, radius * 0.6)
	Fx.burst(fx, center, Color(1.0, 0.7, 0.3), 8, radius * 0.35)
	player.queue_redraw()   # physics barely ticks during the hit-stop: draw the impact frame now so the freeze holds it
	if hits > 0 and (big or is_heavy()):   # a freeze on every basic slam stutters a held chain: finishers and specials only
		Fx.hitstop(player, 0.11 if big else 0.075)

## Sword/bow weight (def.feel): a connecting hit freezes, shakes, flashes and shoves the target; harder hits push all of it further.
func _feel(t: Node2D, amount: float, from: Vector2) -> void:
	var f: Dictionary = def.get("feel", {})
	if f.is_empty():
		return
	var s := feel_scale(amount, _dmg())
	var at := center_of(t)
	Fx.ring(player.get_parent(), at, 22.0 * s, Color(1.0, 0.95, 0.8), 0.14)
	Fx.burst(player.get_parent(), at, Color(1.0, 0.95, 0.85), int(6 * s), 30.0 * s)
	Fx.shake(player, (f.shake as float) * s, 0.14 + 0.05 * s)
	if t.has_method("knockback"):
		t.knockback((t.global_position - from).normalized() * (f.kb as float) * s)
	player.queue_redraw()   # physics barely ticks during the hit-stop: draw the contact frame now
	if is_heavy() or s > 1.5:   # finishers, specials and big crits freeze; basic hits flow (a held chain would stutter)
		Fx.hitstop(player, (f.stop as float) * s)

## 1 for a plain hit; finishers, crits, dash hits and charged shots go up to 2.5.
static func feel_scale(amount: float, base: float) -> float:
	return clampf(amount / maxf(base, 0.01), 1.0, 2.5)

func _spread_for(n: int) -> float:
	return 12.0 if n > 1 else 0.0

func _fire(d: Vector2, n: int, random_spread: float, speed: float, dmg: float, pierce: int, fan_deg: float) -> void:
	for i in n:
		var off := 0.0
		if n > 1:
			off = deg_to_rad(lerpf(-fan_deg, fan_deg, float(i) / float(n - 1)))
		off += deg_to_rad(rng.randf_range(-random_spread, random_spread)) * (0.3 if n > 1 else 1.0)
		var v := d.rotated(off) * speed * (1.0 + _m("proj_speed"))
		Projectile.spawn(player.get_parent(), player.global_position + d * 18.0, v, dmg, tier_color(), false, pierce,
			func(t: Node2D, amount: float) -> void: _hit(t, amount, player.global_position)).lift = 48.0

## Applies one hit: crit, lifesteal, burn, signals. Returns true if damage landed.
func skill_hit_on(t: Node2D, dmg: float, from: Vector2) -> bool:
	skill_hit = true
	var ok := _hit(t, dmg, from, 0.0, true)
	skill_hit = false
	return ok

## The body language of a skill: the weapon's special, as far as it is painted.
func show_heavy(dur: float = 0.35) -> void:
	var was := _paid
	anim_dash = false
	_start_anim(true, dur)
	anim_skill = true
	_paid = was

## Life won by striking, LEECH_PER_S of his life a second at most: damage grows without end, so this must not.
func _leech(amount: float) -> void:
	var got := minf(amount, _leech_left)
	if got > 0.0:
		_leech_left -= got
		player.health.heal(got)

func _gain_power() -> void:
	if _paid:
		return
	_paid = true
	power = minf(power + clampf(POWER_PER_S * (def.cooldown as float), 1.5, 14.0) * (1.6 if _special() else 1.0) * (1.0 + _m("power_gain")) * power_share, POWER_MAX)

func _hit(t: Node2D, dmg: float, from: Vector2, extra_burn: float = 0.0, quiet: bool = false) -> bool:
	if not is_instance_valid(t) or not t.has_method("take_hit"):
		return false
	var crit := rng.randf() < _m("crit")
	last_heavy = is_heavy() and not skill_hit
	var amount := dmg * (2.0 if crit else 1.0) * (1.0 + (_m("special_dmg") if _special() and not skill_hit else 0.0))
	if player.set_fx != null:
		amount *= player.set_fx.hit_mult(t, last_heavy)
	var stab := weapon_id == "daggers" and t is Enemy and (t as Enemy).is_behind(from)
	if stab:
		amount *= 1.4 if t is Boss else 2.0   # daggers' risk/reward: slip behind a target for double damage
	if not t.take_hit(amount, from):
		return false
	total_hits += 1
	if not skill_hit:
		_gain_power()
	var fz: Dictionary = def.get("frenzy", {})
	if not fz.is_empty() and not skill_hit:
		frenzy = mini(frenzy + 1, fz.max as int)
		_frenzy_t = fz.decay as float
		_leech(fz.heal as float)
		if frenzy == (fz.max as int):
			Fx.ring(player.get_parent(), player.global_position, 30.0, Color(0.9, 0.1, 0.1), 0.2)
	var life := _m("lifesteal")
	if life > 0.0:
		_leech(amount * life * (SKILL_LEECH if skill_hit else 1.0))
	var burn := _m("burn") + extra_burn
	if burn > 0.0 and t.has_method("ignite"):
		t.ignite(burn, 3.0)
	Fx.popup(player.get_parent(), center_of(t), ("BACKSTAB " if stab else "") + str(int(round(amount))), Color(1, 0.55, 0.9) if stab else (Color(1, 0.82, 0.2) if crit else Color.WHITE), crit)
	if stab:
		Fx.ring(player.get_parent(), t.global_position, 36.0, Color(1, 0.55, 0.9), 0.25)
		Fx.shake(player, 2.5, 0.12)
	Fx.burst(player.get_parent(), t.global_position, tier_color(), 5, 22.0)
	if t is Enemy:
		Fx.spray(player.get_parent(), center_of(t), (t.global_position - from).normalized(), 7 if crit else 3)
	if crit:
		Sfx.play("crit")
	if not quiet:   # a barrage's dozens of arrows would freeze and shake the screen on every one
		_feel(t, amount, from)
	Sfx.play("hit")
	hit_landed.emit(t, amount, crit)
	return true

func _start_anim(special: bool, dur: float) -> void:
	anim = 1.0
	anim_special = special
	anim_skill = false
	anim_dur = clampf(dur, 0.12, 0.4)
	anim_side = -anim_side
	swing_t = 0.0
	_paid = false

func _combo_color() -> Color:
	if weapon_id == "claws":   # bright steel, running red as the frenzy builds
		return Color(0.95, 0.96, 1.0).lerp(Color(1.0, 0.2, 0.15), float(frenzy) / maxf(float(def.get("frenzy", {}).get("max", 1)), 1.0))
	return tier_color()

func _later(t: float, cb: Callable) -> void:
	if t <= 0.0:
		cb.call()
	else:
		_queue.append([t, cb])

func _process(delta: float) -> void:
	anim = maxf(anim - delta / anim_dur, 0.0)
	swing_t += delta
	power = minf(power + POWER_REGEN * delta, POWER_MAX)
	var most := player.health.max_health * LEECH_PER_S
	_leech_left = minf(_leech_left + most * delta, most)
	_cd = maxf(_cd - delta, 0.0)
	if _buffer_t > 0.0:
		_buffer_t -= delta
		if _cd <= 0.0 and _buffer_t > 0.0 and press_primary(_buffer_dir):
			_buffer_t = 0.0
	_special_cd = maxf(_special_cd - delta, 0.0)
	_combo_t = maxf(_combo_t - delta, 0.0)
	if frenzy > 0:
		_frenzy_t -= delta
		if _frenzy_t <= 0.0:
			frenzy = 0
	if charging:
		charge += delta
	if reload_left > 0.0:
		reload_left -= delta
		if reload_left <= 0.0:
			ammo = def.mag as int
	for q in _queue.duplicate():
		q[0] = (q[0] as float) - delta
		if (q[0] as float) <= 0.0:
			_queue.erase(q)
			(q[1] as Callable).call()
