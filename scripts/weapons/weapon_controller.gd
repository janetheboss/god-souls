class_name WeaponController
extends Node
## Runs weapon attack logic from WeaponsData. Appearance/VFX are separate (Fx); form only tints.
## Damage timing: attacks resolve after def.windup via a small action queue.

signal hit_landed(target: Node2D, amount: float, crit: bool)
## Power (0-100; a class may call it something else: ClassData.FUEL) pays for skills: every swing or shot that lands fills it by its own weight, so fast weapons gain no faster.
const POWER_MAX := 100.0
const POWER_PER_S := 20.0      ## for a weapon that never misses
var _drain_left: float = 0.0      ## what the battle mage may still drink this second (LegendFx.drain)
var _drunk_t: float = 0.0
const SKILL_LEECH := 0.3       ## skills hit many: they steal this share of the life a blow would
var power: float = 50.0:
	set(v):
		if not Twin.fits(power, _power2): touched = true      # changed since the game last wrote it
		power = v
		_power2 = Twin.of(v)
var _power2: float = Twin.of(50.0)
var touched: bool = false          ## somebody else has changed it (Referee)
var fuel: Dictionary = ClassData.FUEL[""]      ## what it is called with him, and how it comes back
## Where the hit being dealt comes from: "" a plain blow, a spell's id, or "proc" (set off by an item or a set). Procs are
## told to nobody, so nothing they do can set off another; only what they kill counts.
var source: String = ""
var coef: float = 1.0          ## how much this hit counts for things that happen on hit
var element: String = ""   ## of the ability or proc now landing (SkillsData.ELEMENTS); a plain blow has its weapon's
var _heavy_src: bool = false
signal killed(t: Node2D, source: String)   ## a foe has died, by whatever hand: a blow, fire, poison, a helper (Enemy tells it, once)
var skill_hit: bool:
	get: return source != ""
var power_share: float = 1.0    ## what the demon's terms leave of it
var _paid: bool = false        ## this swing has already given its Power

const DASH_WINDOW := 0.3

var player: Player
var cls: String = ""            ## whose blows these are (ClassData)
var weapon_id: String = ""      ## the arm he holds (WeaponsData)
var form: String = ""           ## the druid's shape of beast, whose blows go their own way
var def: Dictionary = {}:
	set(v):
		def = v
		_def2 = hash([v, Twin._k])
var _def2: int = 0
var form_index: int = 0
var ammo: int = 0
var reload_left: float = 0.0
var total_hits: int = 0
var rng := RandomNumberGenerator.new()
var anim: float = 0.0          ## 1 -> 0 swing animation progress (read by Player._draw)
var anim_dur: float = 0.25
var anim_side: float = 1.0
var anim_special: bool:
	get: return anim_move == "special"
var anim_move: String = ""      ## an ability is being cast: the painted move he does
var anim_shape: String = ""     ## and the ability's shape (SkillsData), for the 3D body
var anim_step: int = 0          ## combo step (0-based) of the current basic swing
var anim_dash: bool = false     ## the current basic swing started inside the dash window
var _cd: float = 0.0
var swing_t: float = 9.0        ## seconds since the current swing started
var _buffer_t: float = 0.0      ## a tap during the cooldown, kept briefly so tapped combos chain like held ones
var _buffer_dir: Vector2 = Vector2.ZERO
const BUFFER := 0.15
const PLANT_MIN := 0.1          ## shots with no windup still plant him this long, so the shot reads
var _combo: int = 0
var _combo_t: float = 0.0
var _queue: Array = []
var last_heavy: bool = false     ## the hit just landed was a heavy attack (see is_heavy)
var frenzy: int = 0              ## claws: hits in a row (def.frenzy): faster slashes and healing; lost after a pause
var _frenzy_t: float = 0.0

## The swing's blow has landed: from here moving cuts the follow-through (Player._physics_process).
func swing_landed() -> bool:
	return swing_t >= maxf(float(def.get("windup", 0.0)), PLANT_MIN)

## The game's one meaning of a "heavy attack" (set powers read it): the combo's last hit, or an ability marked heavy.
func is_heavy() -> bool:
	return anim_step == (def.get("combo", [1.0]) as Array).size() - 1

func equip(id: String, of: String = "") -> void:
	cls = of
	fuel = ClassData.fuel_of(of)
	ClassData.fuel = fuel
	form = ""
	hold(id)

## Another arm in the same hands: nothing else about him changes.
func hold(id: String) -> void:
	weapon_id = id
	_ready_arm()

func shape(to: String) -> void:
	form = to
	_ready_arm()

func _ready_arm() -> void:
	def = WeaponsData.get_def(weapon_id, cls, form)
	if form == "" and player != null and player.legend != null and player.legend.blade: def = WeaponsData.hand_to_hand(def, cls)
	ammo = def.get("mag", 0) as int
	reload_left = 0.0
	_cd = 0.0
	_combo = 0
	frenzy = 0
	_queue.clear()

func tier_color() -> Color:
	return WeaponsData.TIER_COLORS[clampi(form_index / 2, 0, 3)]

func form_name() -> String:
	return (def.get("forms", [""]) as Array)[clampi(form_index, 0, 7)] as String

# --- derived stats -------------------------------------------------------------
func _m(stat: String) -> float: return player.mods.total(stat)
func _dmg() -> float: return (def.damage as float) * (1.0 + _m("damage")) * (1.0 + _m("might"))
func _reach(base: float) -> float: return base * (1.0 + _m("range"))
func _basic_cd() -> float: return (def.cooldown as float) / (player.boons.worth("haste") if player.boons != null else 1.0) / (1.0 + _m("attack_speed") + (player.effects.haste() if player.effects != null else 0.0) + frenzy * float(def.get("frenzy", {}).get("speed", 0.0)))
## What one second of plain blows is worth: the measure of every spell, the same whatever he holds.
func second() -> float: return (ClassData.get_def(cls).dps as float if cls != "" else (def.damage as float) / (def.cooldown as float)) * (1.0 + _m("damage")) * (1.0 + _m("might")) * (1.0 + _m("attack_speed") * 0.5)

## How far a plain blow reaches from him: near enough to strike without a step.
func arm_length() -> float:
	if def.kind == "slam":
		return _reach(def.offset as float) + _reach(def.range as float) * 0.4
	return _reach(def.get("range", 400.0) as float) * 0.85

func can_act() -> bool:
	return player != null and not player.health.is_dead() and player.stun_t <= 0.0 and not def.is_empty()

## Stunned in the middle of it: the blow, and what was to follow it, is lost.
func broken() -> void:
	_queue.clear()
	_buffer_t = 0.0
	anim = 0.0

# --- input entry points --------------------------------------------------------
func press_primary(dir: Vector2) -> bool:
	var heard := _loud()
	var did := _press(dir)
	Spells.unsay(heard)
	return did

## His plain blows come many a second: they are never as loud as the first cast of a spell (Spells.say).
func _loud() -> Array: return Spells.say(0.7 if player.lead else SkillRunner.OTHERS, not player.lead)

func _press(dir: Vector2) -> bool:
	if player.skills != null and player.skills.whirling():
		return false
	if not can_act() or _cd > 0.0 or reload_left > 0.0:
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
	_start_anim(_basic_cd())
	Sfx.play("attack_" + weapon_id)
	if player.legend != null: player.legend.fire("swing", null)
	match kind:
		"arc":
			if def.has("step"):   # claws: every slash drives him forward into the foe
				player.lunge(d, def.step as float)
			var wide: float = (def.arcs as Array)[anim_step] if def.has("arcs") else def.arc
			if def.has("slip") and anim_step == combo.size() - 1 and _slip(d):   # past it, and into its back
				_later(SLIP + 0.02, func() -> void: _arc(player.global_position, player.facing, _reach(def.range), wide, _dmg() * mult * cm, _combo_color()))
			else:
				_later(def.windup, func() -> void: _arc(player.global_position, d, _reach(def.range), wide, _dmg() * mult * cm, _combo_color()))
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

const SLIP := 0.07      ## seconds he takes to be behind his foe

## The last of the dagger blows: he goes by the foe before him and turns on its back. False when there is none, or no room behind it.
func _slip(d: Vector2) -> bool:
	var from := player.global_position
	var t := _nearest_target(_reach(def.range))
	if not t is Enemy or player.root_t > 0.0 or player.skills == null: return false
	var way := (t.global_position - from).normalized()
	if way == Vector2.ZERO or absf(way.angle_to(d)) > 1.1: return false
	var far := from.distance_to(t.global_position) + float(t.get("hit_radius")) + (def.slip as float)
	var to := player.skills._reach(way, far)
	if from.distance_to(to) < far - 14.0: return false      # a wall at its back
	player.fling(to - from, SLIP)
	player.facing = -way
	var sp := Fx.solid(player.get_parent())
	if sp != null: sp.smoke(from, 20.0, 4, 26.0, Color(0.12, 0.08, 0.16, 0.6), 0.45)
	return true

func start_reload() -> void:
	if def.has("mag") and reload_left <= 0.0 and ammo < (def.mag as int):
		reload_left = def.reload as float
		Sfx.play("reload")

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

# --- hit shapes ----------------------------------------------------------------
## Everything that can be struck, listed once a tick (and once a drawn frame: the freed go between them) and again after each
## death: a crowded fight asks hundreds of times. Read only.
var _seen: Array[Node2D] = []
var _seen_at := Vector3i(-1, -1, 0)
func _targets() -> Array[Node2D]:
	var now := Vector3i(Engine.get_physics_frames(), Engine.get_process_frames(), int(Engine.is_in_physics_frame()))      # who falls in the last step is gone in the picture after it
	var n := player.get_tree().get_node_count_in_group("damageable")
	if now != _seen_at or n != _seen.size():
		_seen_at = now
		_seen = []
		for t in player.get_tree().get_nodes_in_group("damageable"):
			_seen.append(t as Node2D)
	return _seen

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

## Whom a thing at p could touch that reaches so far, asked roughly but fast: thirty hammers among a hundred foes ask this in every step. gap() says it exactly.
static func about(tree: SceneTree, p: Vector2, reach: float) -> Array[Node2D]:
	var f := Engine.get_physics_frames()
	if f != _about_at or tree.get_node_count_in_group("damageable") != _who.size():
		_about_at = f
		_who.clear()
		_mid.clear()
		_wide.clear()
		for n in tree.get_nodes_in_group("damageable"):
			var t := n as Node2D
			var rx: Variant = t.get("body_rx")
			var r: Variant = t.get("hit_radius") if rx == null else rx
			_who.append(t)
			_mid.append(center_of(t) if rx != null else t.global_position)
			_wide.append(Vector2(r as float if r != null else 18.0, 1.0 if rx == null else maxf(1.0, (t.get("body_ry") as float) / maxf(rx as float, 1.0))))
	var out: Array[Node2D] = []
	for i in _mid.size():
		var far := (reach + _wide[i].x) * _wide[i].y + 40.0      # 40: what it may have moved since the step began
		if absf(_mid[i].x - p.x) < far and absf(_mid[i].y - p.y) < far and is_instance_valid(_who[i]): out.append(_who[i])
	return out
static var _who: Array = []
static var _mid := PackedVector2Array()
static var _wide := PackedVector2Array()      ## how wide it is, and how much taller than wide
static var _about_at: int = -1

func _radius_of(t: Node2D) -> float:
	var rx: Variant = t.get("body_rx")
	if rx != null:
		return ((rx as float) + (t.get("body_ry") as float)) * 0.5
	var r: Variant = t.get("hit_radius")
	return r as float if r != null else 18.0

func _arc(origin: Vector2, d: Vector2, rng_len: float, arc_deg: float, dmg: float, col: Color, burn: float = 0.0, pull_stop: float = 0.0) -> void:
	if def.has("quake"): _impact(origin + d * rng_len * 0.55, 90.0, 0, is_heavy())      # the bear: the floor feels it too
	if form == "" and def.has("hand") and Fx.solid(player.get_parent()) != null: ChainFx.lash(Spells.now, origin, d, rng_len, arc_deg if anim_step < 2 else 360.0, col, 0.26, 1.0 if anim_step % 2 == 0 else -1.0)      # the battle mage: right, left, both
	elif weapon_id == "claws" or form != "":   # three parallel gashes, not a blade's crescent
		if anim_move != "":
			Fx.claw(player.get_parent(), origin + d * rng_len * 0.55, d, rng_len, col, anim_side)
		else:   # with the hand that strikes: right, left, both
			if anim_step != 1: Fx.claw(player.get_parent(), origin + d * rng_len * 0.55, d, rng_len, col, -1.0)
			if anim_step != 0: Fx.claw(player.get_parent(), origin + d * rng_len * 0.55, d, rng_len, col, 1.0)
	elif weapon_id == "daggers" and Fx.solid(player.get_parent()) != null and anim_move == "":
		var knives := Spells.now
		match anim_step:      # a throat, a belly, all round him, a back
			0: knives.slash(origin, d, rng_len, 120.0, col, 0.12, -1.0, 0.12, 52.0)
			1: knives.slash(origin, d, rng_len, 90.0, col, 0.12, 1.0, -1.1, 26.0)
			2:
				knives.slash(origin, d, rng_len * 0.95, 340.0, col, 0.17, -1.0, 0.1, 40.0)
				knives.slash(origin, -d, rng_len * 0.8, 300.0, Color.WHITE, 0.14, -1.0, -0.1, 26.0)
			_:
				knives.slash(origin, d, rng_len * 1.05, 80.0, col, 0.16, -1.0, 1.25, 40.0)
				knives.slash(origin, d, rng_len * 1.05, 80.0, col, 0.16, 1.0, -1.25, 40.0)
				knives.sparks(origin + d * rng_len * 0.6, 40.0, 10, 60.0, col, d, 0.3)
	elif weapon_id == "sword" and Fx.solid(player.get_parent()) != null and anim_move == "":   # its light goes the way the blade does: across, back, straight down
		var sp := Spells.now
		match anim_step:
			0: sp.slash(origin, d, rng_len, arc_deg * 1.15, col, 0.19, -1.0, 0.22)
			1: sp.slash(origin, d, rng_len, arc_deg * 1.15, col, 0.19, 1.0, -0.22)
			_:
				sp.slash(origin, d, rng_len * 1.05, arc_deg * 1.15, col, 0.2, -1.0, -1.2, 26.0, -0.3)
				var at := origin + d * rng_len * 0.72      # it ends in the floor
				sp.cracks(at, 38.0, col, 0.9)
				sp.rubble(at, 5, 46.0, 3.5)
				sp.smoke(at, 5.0, 4, 34.0, Color(0.42, 0.38, 0.34, 0.25), 0.5)
	else:
		Fx.slash(player.get_parent(), origin, d, rng_len, arc_deg, col)
		if def.has("hand") and Fx.solid(player.get_parent()) != null:      # the blade is fire
			for i in 3: Spells.now.fire(origin + d.rotated((i - 1) * 0.6) * rng_len * 0.7, 34.0, 7, 46.0, col, 0.45)
	var half := deg_to_rad(arc_deg) * 0.5
	for t in _targets():
		var to := center_of(t) - origin
		var g := gap(t, origin)
		if g <= rng_len and (arc_deg >= 360.0 or g <= 12.0 or absf(d.angle_to(to)) <= half + asin(clampf(_radius_of(t) / maxf(to.length(), 1.0), 0.0, 1.0))):   # the body's angular width counts
			if _hit(t, dmg, origin, burn) and pull_stop > 0.0 and t.has_method("pull_to"):
				if not player.far: t.pull_to(origin + d * pull_stop)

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
	Fx.ring(player.get_parent(), center, radius, tier_color())
	var hits := 0
	for t in _targets():
		if gap(t, center) <= radius and _hit(t, dmg, center):
			hits += 1
			if t.has_method("knockback"):
				player.shove(t, (t.global_position - center).normalized() * kb)
	return hits

## Hammer weight: every slam shakes the screen and throws up a shock ring and debris; a slam that connects freezes for a beat.
func _impact(center: Vector2, radius: float, hits: int, big: bool) -> void:
	var fx := player.get_parent()
	Fx.shake(player, 16.0 if big else 9.0, 0.38 if big else 0.26)
	Fx.ring(fx, center, radius * 0.55, Color(1.0, 0.85, 0.5), 0.22)
	Fx.burst(fx, center, Color(0.55, 0.45, 0.35), 16 if big else 11, radius * 0.6)
	Fx.burst(fx, center, Color(1.0, 0.7, 0.3), 8, radius * 0.35)

## Sword/bow weight (def.feel): a connecting hit shakes, flashes and shoves the target; harder hits push all of it further.
func _feel(t: Node2D, amount: float, from: Vector2) -> void:
	var f: Dictionary = def.get("feel", {})
	if f.is_empty():
		return
	var s := feel_scale(amount, _dmg())
	var at := center_of(t)
	Fx.ring(player.get_parent(), at, 22.0 * s, Color(1.0, 0.95, 0.8), 0.14)
	Fx.burst(player.get_parent(), at, Color(1.0, 0.95, 0.85), int(6 * s), 30.0 * s)
	Fx.shake(player, (f.shake as float) * s, 0.14 + 0.05 * s)
	if t.has_method("knockback") and not (player.legend != null and player.legend.voiced):      # whoever lives by his blows would only run after them
		player.shove(t, (t.global_position - from).normalized() * (f.kb as float) * s)

## 1 for a plain hit; finishers, crits, dash hits and charged shots go up to 2.5.
static func feel_scale(amount: float, base: float) -> float:
	return clampf(amount / maxf(base, 0.01), 1.0, 2.5)

func _spread_for(n: int) -> float:
	return 12.0 if n > 1 else 0.0

func _fire(d: Vector2, n: int, random_spread: float, speed: float, dmg: float, pierce: int, fan_deg: float) -> void:
	var sp := Fx.solid(player.get_parent())
	if sp != null and weapon_id == "crossbow":      # sparks off the lath
		var at := player.global_position + d * 46.0
		sp.sparks(at, 50.0, 6, 58.0, Color(1.0, 0.8, 0.45), d, 0.14)
		sp.stage.spark(at, Color(1.0, 0.7, 0.35), 150.0, 1.6, 0.07)
	for i in n:
		var off := 0.0
		if n > 1:
			off = deg_to_rad(lerpf(-fan_deg, fan_deg, float(i) / float(n - 1)))
		off += deg_to_rad(rng.randf_range(-random_spread, random_spread)) * (0.3 if n > 1 else 1.0)
		var v := d.rotated(off) * speed * (1.0 + _m("proj_speed"))
		var p := Projectile.spawn(player.get_parent(), player.global_position + d * 18.0, v, dmg, tier_color() if form == "" and not def.has("look") else def.color as Color, false, pierce,
			func(t: Node2D, amount: float) -> void: _hit(t, amount, player.global_position))
		p.lift = 48.0
		p.look = def.get("look", "arrow" if weapon_id in ["bow", "crossbow"] else "bullet")
		if def.has("look"): p.radius = 9.0

## Applies one hit: crit, lifesteal, burn, signals. Returns true if damage landed.
func hit_with(t: Node2D, dmg: float, from: Vector2, src: String, co: float = 1.0, heavy: bool = false, el: String = "") -> bool:
	var was := [source, coef, _heavy_src, element]
	source = src
	coef = co
	_heavy_src = heavy
	element = el
	var ok := _hit(t, dmg, from, 0.0, true)
	source = was[0]
	coef = was[1]
	_heavy_src = was[2]
	element = was[3]
	return ok

## The body language of an ability: one of the weapon's painted moves.
func show_move(move: String, dur: float = 0.32, shape: String = "") -> void:
	var was := _paid
	anim_dash = false
	_start_anim(dur)
	anim_move = move
	anim_shape = shape
	_paid = was

## Claws: in a frenzy he feels less of it.
func toughness() -> float: return frenzy * float((def.get("frenzy", {}) as Dictionary).get("guard", 0.0))

## The battle mage drinks from every blow and spell, whatever deals it; most() of his life a second, for his damage grows without end.
func _drink(amount: float, t: Node2D) -> void:
	var got := minf(amount, _drain_left)
	if got <= 0.0 or player.health.current >= player.health.max_health: return
	_drain_left -= got
	player.health.heal(got)
	if _drunk_t <= 0.0 and Fx.solid(player.get_parent()) != null:
		_drunk_t = 0.16
		ChainFx.drink(Spells.now, t.global_position, player, clampf(got / player.health.max_health * 8.0, 0.0, 1.0))

func _most() -> float:
	return player.legend.drain_most * (1.5 if player.health.current < player.health.max_health * 0.4 else 1.0) * player.health.max_health if player.legend != null else 0.0

func _gain_power() -> void:
	if _paid:
		return
	_paid = true
	power = minf(power + clampf(POWER_PER_S * (def.cooldown as float), 1.5, 14.0) * (1.0 + _m("power_gain")) * power_share * (fuel.blows as float), POWER_MAX)

func _hit(t: Node2D, dmg: float, from: Vector2, extra_burn: float = 0.0, quiet: bool = false) -> bool:
	if not is_instance_valid(t) or not t.has_method("take_hit"):
		return false
	if player.far: return true      # for show: his own machine has struck it
	var crit := rng.randf() < _m("crit")
	last_heavy = _heavy_src if skill_hit else is_heavy()
	var amount := dmg * (2.0 + _m("crit_dmg") if crit else 1.0) * (player.boons.times() if player.boons != null else 1.0)
	if player.helpers != null:
		amount *= player.helpers.against(t)
	if player.legend != null:
		amount *= player.legend.against(t) * player.legend.swell(element if source != "" else def.get("el", SkillsData.plain_el(weapon_id, cls)) as String)
		if source == "": amount *= (1.0 + _m("plain_dmg")) * player.legend.blows * (1.0 + (_m("skill_dmg") if player.legend.voiced else 0.0))
	var stab := t is Enemy and weapon_id in ["daggers", "knife"] and form == "" and (t as Enemy).is_behind(from)      # from behind with a blade
	var ambush := source != "proc" and player.skills != null and player.skills.hidden()
	if ambush:   # out of the smoke
		amount *= player.skills.AMBUSH
		player.skills.reveal()
	if stab:
		amount *= 1.4 if t is Boss else 2.0   # risk and reward: behind it every blow counts double
	if not t.take_hit(amount, from):
		return false
	total_hits += 1
	if not skill_hit:
		_gain_power()
	var fz: Dictionary = def.get("frenzy", {})
	if not fz.is_empty() and not skill_hit:
		frenzy = mini(frenzy + 1, fz.max as int)
		_frenzy_t = fz.decay as float
		player.health.win(fz.heal as float)
		if frenzy == (fz.max as int):
			Fx.ring(player.get_parent(), player.global_position, 30.0, Color(0.9, 0.1, 0.1), 0.2)
	var life := _m("lifesteal")
	if life > 0.0:
		player.health.win(amount * life * (SKILL_LEECH if skill_hit else 1.0))
	if player.legend != null and player.legend.drain > 0.0: _drink(amount * player.legend.drain, t)
	var burn := _m("burn") + extra_burn
	if burn > 0.0 and t.has_method("ignite"):
		t.ignite(burn, 3.0)
	Fx.hurt(player.get_parent(), t, amount, Color(1, 0.3, 0.32) if ambush else Color(1, 0.55, 0.9) if stab else (Color(1, 0.82, 0.2) if crit else Color.WHITE), 3 if ambush or stab else (2 if crit else (1 if coef > 0.25 else 0)))
	if stab:
		Fx.ring(player.get_parent(), t.global_position, 36.0, Color(1, 0.55, 0.9), 0.25)
		Fx.shake(player, 2.5, 0.12)
	if coef > 0.25:   # a tick needs no sparks
		Fx.burst(player.get_parent(), t.global_position, tier_color(), 5, 22.0)
	if t is Enemy and coef > 0.25:
		Fx.spray(player.get_parent(), t.global_position if Fx.solid(player.get_parent()) != null else center_of(t), (t.global_position - from).normalized(), 7 if crit else 3)
	if crit:
		Sfx.play("crit")
	if not quiet:   # a barrage's dozens of arrows would freeze and shake the screen on every one
		_feel(t, amount, from)
	Sfx.play("hit")
	if source != "proc":
		hit_landed.emit(t, amount, crit)
	return true

func _start_anim(dur: float) -> void:
	anim = 1.0
	anim_move = ""
	anim_shape = ""
	anim_dur = clampf(dur, 0.12, 0.85)
	anim_side = -anim_side
	swing_t = 0.0
	_paid = false

func _combo_color() -> Color:
	if def.has("hand"): return def.color
	if weapon_id in ["daggers", "knife"] and form_index == 0: return def.color
	if weapon_id == "claws":   # bright steel, running red as the frenzy builds
		return Color(0.95, 0.96, 1.0).lerp(Color(1.0, 0.2, 0.15), float(frenzy) / maxf(float(def.get("frenzy", {}).get("max", 1)), 1.0))
	return tier_color()

func _later(t: float, cb: Callable) -> void:
	if t <= 0.0:
		cb.call()
	else:
		_queue.append([t, cb])

func _process(delta: float) -> void:
	var heard := _loud()
	_step(delta)
	Spells.unsay(heard)

func _step(delta: float) -> void:
	anim = maxf(anim - delta / anim_dur, 0.0)
	swing_t += delta
	power = minf(power + ((fuel.regen as float) + _m("power_regen")) * delta, POWER_MAX)
	_drain_left = minf(_drain_left + _most() * delta, _most())
	_drunk_t -= delta
	_cd = maxf(_cd - delta, 0.0)
	if _buffer_t > 0.0:
		_buffer_t -= delta
		if _cd <= 0.0 and _buffer_t > 0.0 and press_primary(_buffer_dir):
			_buffer_t = 0.0
	_combo_t = maxf(_combo_t - delta, 0.0)
	if frenzy > 0:
		_frenzy_t -= delta
		if _frenzy_t <= 0.0:
			frenzy = 0
	if reload_left > 0.0:
		reload_left -= delta
		if reload_left <= 0.0:
			ammo = def.mag as int
	for q in _queue.duplicate():
		q[0] = (q[0] as float) - delta
		if (q[0] as float) <= 0.0:
			_queue.erase(q)
			(q[1] as Callable).call()
