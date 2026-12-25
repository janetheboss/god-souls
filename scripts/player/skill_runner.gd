class_name SkillRunner
extends Node2D
## The hero's spells (SkillsData), child of the Player: twelve he knows, four on the bar. Casting spends Power (WeaponController.power) and
## starts a cooldown; each shape is a few lines here, and what stays on the ground is a SkillField owned by the room, so it dies with the floor.
## Items and sets use the same shapes through play() with "proc" set: those cost nothing, move nobody and set nothing else off.

signal cast_done(s: Dictionary)

const SWAY := {"burn": 0.35, "poison": 0.3, "plague": 0.3, "doom": 1.6, "stun": 1.3, "chill": 2.5}   ## seconds of blows (a second, or at death), or seconds
const DOOM_R := 125.0

var player: Player
var bar: Array[String] = []        ## the ids on Q W E R
var gems: Dictionary = {}          ## what is learned (GemData)
var tunes: Array = []              ## what worn items and sets change: {"spell": whose, "mult": x, "times": {}, "add": {}, "set": {}} (LegendFx)
var cd: Dictionary = {}            ## id -> seconds left
var hop: float = 0.0               ## how high a leap lifts him now (Player draws it)
var _made: Dictionary = {}         ## spell id -> it, as enhancements and items leave it: all twelve
var form: String = ""              ## the shape of beast the druid is in
var _whirl: Dictionary = {}
var _whirl_t: float = 0.0
var _tick: float = 0.0
var _orbits: Dictionary = {}       ## id -> [ability, seconds left, seconds to the next tick]: what circles him
var _cries: Dictionary = {}        ## id -> [spell, seconds left]: what lends him strength for a while, each by itself
var _bands: Dictionary = {}        ## id -> [spell, its helpers]: he has its mods while one of them stands
var _strafe: Dictionary = {}
var _strafe_t: float = 0.0
var _leap_t: float = 0.0
var _leap_d: float = 0.01
var _soon: Array = []              ## [seconds, callable], dropped when the floor changes
var _t: float = 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	z_index = 3
	rng.randomize()
	player.weapons.killed.connect(_on_killed)

func setup(cls: String, tree: Dictionary) -> void:
	clear()
	cd.clear()
	gems = tree
	bar.assign((tree.get("bar", ClassData.get_def(cls).bar) as Array).filter(func(id: String) -> bool: return not SkillsData.spell(cls, id).is_empty()))
	refresh()

## Works them out again after enhancements, items or sets changed. What is cooling down goes on cooling down.
func refresh() -> void:
	_made.clear()
	for raw in SkillsData.of(player.weapons.cls):
		var s := SkillsData.with_rune(raw as Dictionary, SkillsData.rune_of(raw.id as String, gems))
		for t in tunes:
			if SkillsData.meant(t.spell as String, s): tune(s, t as Dictionary)
		_made[s.id] = s

## times and add change only what the spell has.
static func tune(s: Dictionary, t: Dictionary) -> void:
	s["mult"] = (s.get("mult", 0.0) as float) * (t.get("mult", 1.0) as float)
	for k in t.get("times", {}):
		if s.has(k):
			var v: float = (s[k] as float) * (t.times[k] as float)
			s[k] = roundi(v) if s[k] is int and k == "n" else v
	for k in t.get("add", {}):
		if s.has(k): s[k] = s[k] + t.add[k]
	s.merge(t.get("set", {}) as Dictionary, true)

## Everything in the air ends: a new floor, a new weapon, death.
func clear() -> void:
	_soon.clear()
	_whirl = {}
	_strafe = {}
	_orbits.clear()
	hop = 0.0
	_leap_t = 0.0
	for id in _cries.keys(): _end_cry(id as String)
	for id in _bands.keys(): _end_band(id as String)
	change("")

## Stunned: his turning stops.
func stop_whirl() -> void:
	_whirl = {}
	_strafe = {}

func _end_cry(id: String) -> void:
	_cries.erase(id)
	player.mods.set_layer("cry_" + id, {})
	player.apply_mods()

func _end_band(id: String) -> void:
	_bands.erase(id)
	player.mods.set_layer("band_" + id, {})
	player.apply_mods()

## The spell on place i of the bar, and any of the twelve by its id.
func def(i: int) -> Dictionary:
	return _made.get(bar[i], {}) as Dictionary if i < bar.size() else {}

func made(id: String) -> Dictionary:
	return _made.get(id, {}) as Dictionary

func cooldown(i: int) -> float:
	return (def(i).cd as float) * (1.0 - player.mods.total("special_cd"))

## Seconds off the cooldown of a spell, a tag's spells or ("*") all.
func cool(who: String, sec: float) -> void:
	for id in _made:
		if SkillsData.meant(who, _made[id] as Dictionary):
			cd[id] = maxf((cd.get(id, 0.0) as float) - sec, 0.0)

func cost(i: int) -> float:
	return (def(i).cost as float) * (1.0 - player.mods.total("cost_red"))

## "" when slot i can be cast now, else what is missing.
func missing(i: int) -> String:
	var s := def(i)
	if s.is_empty():
		return "empty"
	if (cd.get(s.id, 0.0) as float) > 0.0:
		return "cooldown"
	if player.weapons.power < cost(i):
		return "power"
	return ""

func cast(i: int, aim: Vector2) -> bool:
	if player.health.is_dead() or player.stun_t > 0.0 or player.is_dashing() or player.flying() or missing(i) != "":
		return false
	var s := def(i)
	if player.root_t > 0.0 and s.shape in ["leap", "rush", "blink", "strikes"]:
		return false
	player.weapons.power -= cost(i)
	cd[s.id] = cooldown(i)
	var d := aim.normalized() if aim.length() > 2.0 else player.facing
	player.facing = d
	player.weapons.show_move(s.move as String, (s.dur as float) if s.shape in ["whirl", "strafe"] else 0.4, s.shape as String)
	play(s, d, aim)
	Sfx.play("special_" + player.weapons.weapon_id)
	cast_done.emit(s)
	return true

const HIS: Array[String] = ["leap", "rush", "blink", "strikes", "cry", "hunt", "smoke", "form"]      ## shapes that move or change him: nobody can do them for him
## A spell goes off once more for nothing (an item's gift). It tells nobody, so it cannot ask for another.
func again(id: String) -> void:
	var s := made(id)
	if s.is_empty(): return
	if s.shape in HIS:
		cool(id, 99.0)   # what moves or changes him is simply ready again
		return
	_later(0.18, func() -> void: free_cast(id, 1.0))

## A spell of his, whether on the bar or not, goes off for nothing: at his place, or where the nearest foe stands.
func free_cast(id: String, share: float) -> void:
	var s := made(id)
	if s.is_empty() or s.shape in HIS: return
	var foe := player.weapons._nearest_target(620.0)
	var me := player.global_position
	var d := (foe.global_position - me).normalized() if foe != null else player.facing
	var p := _stand_in(s, share)
	proc(p, (foe.global_position if foe != null else me + d * 160.0) if p.shape in ["field", "rain", "sentry"] and not s.get("round", false) else me, d)

## Someone else does what he has just done: every one of his watchers and serpents ("sentry") or helpers ("ally").
func mimic(s: Dictionary, who: String, share: float) -> void:
	if s.shape in HIS: return
	var them: Array = player.helpers.allies if who == "ally" else player.get_parent().get_children().filter(func(n: Node) -> bool: return n is SkillField and (n as SkillField).s.shape == "sentry" and not n.is_queued_for_deletion())
	for i in them.size():
		var o: Node2D = them[i]
		_later(0.1 + 0.05 * i, func() -> void:
			if not is_instance_valid(o): return
			var foe: Node2D = null
			var bd := 560.0
			for t in player.weapons._targets():
				var q := t.global_position.distance_to(o.global_position)
				if q < bd:
					bd = q
					foe = t
			if foe == null: return
			var p := _stand_in(s, share)
			p["coef"] = 0.0
			proc(p, foe.global_position if p.shape in ["field", "rain"] else o.global_position, (foe.global_position - o.global_position).normalized()))

## A spell as it is when it goes off without him: what is bound to his own body becomes one stroke of the same worth.
func _stand_in(s: Dictionary, share: float) -> Dictionary:
	var p := s.duplicate()
	p["mult"] = (s.get("mult", 0.0) as float) * share
	p.erase("round")
	match s.shape as String:
		"whirl": p.merge({"shape": "nova", "mult": (p.mult as float) * (s.dur as float) / (s.tick as float) * 0.6}, true)
		"strafe": p.merge({"shape": "volley", "n": 5, "spread": 20.0, "speed": 1000.0}, true)
		"orbit": p.merge({"shape": "nova", "mult": (p.mult as float) * 3.0}, true)
	return p

## Any shape, from the hero or (procs) from "at".
func play(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	match s.shape as String:
		"whirl": _whirl_start(s)
		"wave": _wave(s, d)
		"volley": _volley(s, d)
		"leap": _leap(s, d, aim)
		"rush": _rush(s, d)
		"blink": _blink(s, d, aim)
		"nova": _nova(s)
		"cone": _cone(s, d)
		"pull": _pull(s)
		"smoke": _smoke(s)
		"chain": _chain(s, d, aim)
		"orbit": _orbit_start(s)
		"cry": _cry_start(s)
		"spiral": _spiral(s, d)
		"strikes": _strikes(s, aim)
		"hunt": _hunt(s)
		"field", "rain", "sentry": _ground(s, d, aim)
		"orb": _orb(s, d)
		"bomb": _bomb(s, d)
		"strafe": _strafe_start(s)
		"form": change("" if form == (s.form as String) else s.form as String, s)

## Set off by an item or a set, at a place: no cost, no movement, and nothing it hits sets off anything more.
func proc(s: Dictionary, at: Vector2, d: Vector2 = Vector2.RIGHT) -> void:
	var p := s.duplicate()
	p["proc"] = true
	p["at"] = at
	play(p, d, at - player.global_position)

func _from(s: Dictionary) -> Vector2:
	return s.at if s.has("at") else player.global_position

## He fights as he walks: nothing plants him.
func whirling() -> bool:
	return not _whirl.is_empty() or not _strafe.is_empty()

# --- hitting -------------------------------------------------------------------------------------------------------
func damage(s: Dictionary) -> float:
	var great: float = player.mods.total("special_dmg") if s.get("tag", "") in ["power", "great"] else 0.0
	return player.weapons.second() * (s.get("mult", 0.0) as float) * (1.0 + (0.0 if s.has("proc") else player.mods.total("skill_dmg") + great))

func hit(t: Node2D, s: Dictionary, from: Vector2, share: float = 1.0) -> bool:
	var ok := player.weapons.hit_with(t, damage(s) * share, from, "proc" if s.has("proc") else (s.get("id", "spell") as String), s.get("coef", 1.0) as float, s.get("heavy", false) as bool, s.get("el", "") as String)
	if ok:
		sway(t, s)
	return ok

func sway(t: Node2D, s: Dictionary) -> void:
	var how: String = s.get("sway", "")
	var e := t as Enemy
	if how == "" or e == null or e.health.is_dead():
		return
	var v: float = SWAY[how]
	var sec := player.weapons.second()
	match how:
		"burn": e.ignite(sec * v * player.legend.swell("fire"), 3.0)
		"poison": e.add_status("poison", sec * v * player.legend.swell("shadow"), 4.0)
		"plague":
			e.add_status("poison", sec * v * player.legend.swell("shadow"), 4.0)
			e.add_status("plague", 0.0, 4.0)
		"doom": e.add_status("doom", 0.0, 5.0)
		"stun": e.stun(v)
		"chill": e.chill_t = maxf(e.chill_t, v)

## A Bursting Wound bursts when its bearer dies; a plague passes to those nearby.
func _on_killed(t: Node2D, _src: String) -> void:
	var e := t as Enemy
	if e == null:
		return
	var at := e.global_position
	if e.status.has("doom"):
		_later(0.06, func() -> void:
			_boom(at, DOOM_R, SkillsData.BLOOD)
			area(at, DOOM_R, {"mult": SWAY.doom, "sway": "doom", "id": "wound", "el": "fire", "coef": 0.2}))
	if e.status.has("plague"):
		for o in player.weapons._targets():
			if o != t and o is Enemy and o.global_position.distance_to(at) < 170.0:
				sway(o, {"sway": "plague"})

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
	var n: int = s.get("n", 1)
	for i in n:
		var w := d.rotated(deg_to_rad((s.get("spread", 0.0) as float) * (float(i) / maxi(n - 1, 1) - 0.5))) if n > 1 else d
		var o := _from(s)
		var p := Projectile.spawn(player.get_parent(), o + w * 30.0, w * (s.speed as float), 0.0, s.col as Color, false, 999,
			func(t: Node2D, _a: float) -> void: hit(t, s, o))
		p.radius = (s.w as float) * 0.5
		p.wave = s.w as float
		p.look = s.get("look", "crest")
		p.life = (s.len as float) / (s.speed as float)
	if not s.has("proc"): Fx.shake(player, 5.0, 0.18)

func _volley(s: Dictionary, d: Vector2) -> void:
	var n: int = s.n
	var spread := deg_to_rad(s.spread as float)
	for i in n:
		var a := TAU * i / n if (s.spread as float) >= 360.0 else lerpf(-spread * 0.5, spread * 0.5, float(i) / maxi(n - 1, 1))
		var p := Projectile.spawn(player.get_parent(), _from(s) + d.rotated(a) * 18.0, d.rotated(a) * (s.speed as float), 0.0, s.col as Color, false, s.pierce as int,
			func(t: Node2D, _a: float) -> void: hit(t, s, player.global_position))
		p.lift = 40.0
		p.life = s.get("life", 0.9)
		p.look = s.get("look", "arrow" if player.weapons.weapon_id == "bow" else "orb")
	if not s.has("proc"): Fx.shake(player, 4.0, 0.15)

func _leap(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	var to := _reach(d, minf(s.dist as float, maxf(aim.length(), 60.0)))
	_leap_d = 0.34
	_leap_t = _leap_d
	player.fling(to - player.global_position, _leap_d)
	_later(_leap_d + 0.01, func() -> void:
		var at := player.global_position
		hop = 0.0
		_boom(at, s.r as float, s.col as Color)
		player.health.heal(player.health.max_health * (s.get("heal", 0.0) as float))
		area(at, s.r as float, s, 160.0))

func _rush(s: Dictionary, d: Vector2) -> void:
	var from := player.global_position
	var to := _reach(d, s.dist as float)
	player.fling(to - from, 0.16)
	_later(0.12, func() -> void:
		var l := from.distance_to(to) + 40.0
		var sp := Fx.solid(player.get_parent())
		if sp:   # the blade's path through them: two long cuts, and the floor torn open under it
			for i in 5: sp.cracks(from + d * l * (i + 0.5) / 5.0, (s.w as float) * 0.62, s.col as Color, 1.3)
			sp.slash(from + d * l * 0.5, d, l * 0.55, 120.0, s.col as Color, 0.24, 1.0, 0.55, 30.0)
			sp.slash(from + d * l * 0.5, d, l * 0.55, 120.0, s.col as Color, 0.24, -1.0, -0.55, 30.0)
			sp.sparks(from + d * l * 0.6, 26.0, 26, l * 0.5, s.col as Color, d)
		else: Fx.beam(player.get_parent(), from, d, l, s.w as float, s.col as Color, 0.3)
		for t in player.weapons._targets():
			var rel := WeaponController.center_of(t) - from
			var r := player.weapons._radius_of(t)
			if rel.dot(d) > -r and rel.dot(d) < l + r and absf(rel.cross(d)) < (s.w as float) * 0.5 + r:
				hit(t, s, from)
		Fx.shake(player, 6.0, 0.2))

func _blink(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	var from := player.global_position
	var far: float = s.dist
	var to := _reach(d, minf(far, maxf(aim.length(), 60.0)))
	if s.get("seek", false):   # out of a foe's shadow: behind the one nearest the aim
		var best: Node2D = null
		var bd := 130.0
		for t in player.weapons._targets():
			var q := t.global_position.distance_to(from + aim)
			if t is Enemy and q < bd and t.global_position.distance_to(from) < far + 60.0:
				bd = q
				best = t
		if best != null:
			var way := (best.global_position - from).normalized()
			to = _reach(way, from.distance_to(best.global_position) + 42.0)
			if to.distance_to(best.global_position) > 90.0:
				to = _reach(way, from.distance_to(best.global_position) - 36.0)
	Fx.burst(player.get_parent(), from, s.col as Color, 14, 60.0)
	if s.get("seek", false) and Fx.solid(player.get_parent()) != null: Spells.now.smoke(from, 30.0, 9, 44.0, Color(0.1, 0.06, 0.16, 0.75), 0.8)
	player.global_position = to
	Stage.jumped(player)
	player.velocity = Vector2.ZERO
	player.health.grace(0.25)
	_boom(from if s.get("leave", false) else to, s.r as float, s.col as Color)
	if s.has("open"):      # what he has cut from behind stands open to him, and he faces it
		for t in player.weapons._targets():
			if t is Enemy and WeaponController.gap(t, to) <= (s.r as float): (t as Enemy).add_status("open", 0.0, s.open as float)
		var near := player.weapons._nearest_target(120.0)
		if near != null: player.facing = (near.global_position - to).normalized()
	area(from if s.get("leave", false) else to, s.r as float, s)

## All round him (or a place). wait: it comes a moment later. times: again and again. heal: a share of his life.
func _nova(s: Dictionary) -> void:
	var wait: float = s.get("wait", 0.0)
	for i in s.get("times", 1) as int:
		var go := func() -> void:
			var at := _from(s)
			_boom(at, s.r as float, s.col as Color, s.has("proc"))
			area(at, s.r as float, s, s.get("kb", 0.0) as float)
			if s.has("heal") and not s.has("proc"): player.health.heal(player.health.max_health * (s.heal as float) / (s.get("times", 1) as int))
		if wait + 0.45 * i <= 0.0: go.call()
		else:
			if i == 0 and wait > 0.0:
				Fx.ring(player.get_parent(), _from(s), s.r as float, s.col as Color, maxf(wait, 0.15))
				if Fx.solid(player.get_parent()) != null: Auras.bell(_from(s), Spells.now, s.col as Color, wait)
			_later(wait + 0.45 * i, go)

func _cone(s: Dictionary, d: Vector2) -> void:
	var o := _from(s)
	Fx.slash(player.get_parent(), o, d, s.r as float, s.arc as float, s.col as Color, 0.22)
	Fx.slash(player.get_parent(), o, d.rotated(0.35), (s.r as float) * 0.8, s.arc as float, Color.WHITE, 0.14)
	var half := deg_to_rad(s.arc as float) * 0.5
	var n := 0
	for t in player.weapons._targets():
		if WeaponController.gap(t, o) <= (s.r as float) and (half >= PI or WeaponController.gap(t, o) < 10.0 or absf(d.angle_to(WeaponController.center_of(t) - o)) <= half + 0.2) and hit(t, s, o):
			n += 1
			if (s.get("kb", 0.0) as float) > 0.0 and t.has_method("knockback"): t.knockback((t.global_position - o).normalized() * (s.kb as float))
	if n > 0: Fx.shake(player, 3.0, 0.1)

func _spiral(s: Dictionary, d: Vector2) -> void:
	for i in s.n as int:
		var f := SkillField.lay(player.get_parent(), self, s, _from(s))
		f.turn = d.angle() + TAU * i / (s.n as int)

## Seven strikes from seven shadows: he is nowhere until the last, then stands beside the one it fell on.
## From back to back: each foe in reach once before any of them twice, he himself behind it, blades down.
func _strikes(s: Dictionary, aim: Vector2) -> void:
	var n: int = s.n
	var gap := 0.11
	var o := player.global_position
	var done: Array = []
	player.fling(Vector2.ZERO, gap * n + 0.05)
	player.health.grace(gap * n + 0.3)
	for i in n:
		_later(gap * i, func() -> void:
			var foes := player.weapons._targets().filter(func(t: Node2D) -> bool: return t is Enemy and not (t as Enemy).asleep and t.global_position.distance_to(o) < (s.r as float))
			var at := o + aim.limit_length(200.0)
			if not foes.is_empty():
				var fresh := foes.filter(func(t: Node2D) -> bool: return not done.has(t))
				if fresh.is_empty():
					done.clear()
					fresh = foes
				fresh.sort_custom(func(x: Node2D, y: Node2D) -> bool: return x.global_position.distance_squared_to(player.global_position) < y.global_position.distance_squared_to(player.global_position))
				var t := fresh[0] as Enemy
				done.append(t)
				at = t.global_position
				var side := -t.face_dir.normalized() * (t.hit_radius + 30.0) if t.face_dir != Vector2.ZERO else Vector2.RIGHT * 44.0
				if done.size() > 1 and foes.size() == 1: side = side.rotated(TAU * i / n)
				var was := player.global_position
				if _room() == null or not _room().solid_at(at + side):
					player.global_position = at + side
					Stage.jumped(player)
					player.facing = -side.normalized()
				if Fx.solid(player.get_parent()) != null: Spells.now.smoke(was, 30.0, 5, 30.0, Color(0.1, 0.06, 0.16, 0.7), 0.5)
				Fx.spray(player.get_parent(), at, player.facing, 9)
			player.weapons.show_move(s.move as String, gap * 1.6, "strikes")
			for k in 2: Fx.slash(player.get_parent(), player.global_position, player.facing.rotated(0.5 - k), 100.0, 110.0, s.col as Color, 0.2)
			Fx.shake(player, 5.0, 0.1)
			area(at, s.hit_r as float, s))

# --- unseen --------------------------------------------------------------------------------------------------------
const AMBUSH := 2.5            ## how much harder the blow he comes out of hiding with
var _hide_t: float = 0.0       ## seconds he is still unseen
var _shown: bool = false       ## he has struck: seen again once this blow is over

func hidden() -> bool:
	return _hide_t > 0.0

## The blow that gives him away counts whole, all it strikes in that moment too.
func reveal() -> void:
	if _shown: return
	_shown = true
	_later(0.03, func() -> void:
		_hide_t = 0.0
		_shown = false)

## A bomb of smoke at his feet: it hurts, hides him, and those round him lose him.
func _smoke(s: Dictionary) -> void:
	var at := _from(s)
	var sp := Fx.solid(player.get_parent())
	var ash := (s.col as Color).lerp(Color(0.2, 0.2, 0.24), 0.72)
	if sp != null:
		for i in 9:
			_later((s.dur as float) * i / 9.0, func() -> void: sp.smoke(at, 14.0, 14 if i == 0 else 7, (s.r as float) * 1.5, Color(ash.r, ash.g, ash.b, 0.8), 1.5))
		sp.ring(at, s.r as float, ash.lightened(0.1), 0.35)
	else: Fx.ring(player.get_parent(), at, s.r as float, s.col as Color, 0.4)
	Fx.shake(player, 4.0, 0.15)
	area(at, s.r as float, s)
	if s.has("proc"): return
	_hide_t = s.hide as float
	_shown = false
	for t in player.weapons._targets():
		if t is Enemy: (t as Enemy).lose()

## They come, and as long as one of them stands he has what the spell lends him. Called again, new ones take the old ones' places.
func _hunt(s: Dictionary) -> void:
	if _bands.has(s.id):
		for a in _bands[s.id][1]:
			if is_instance_valid(a): (a as Ally).queue_free()
		_end_band(s.id as String)
	var them: Array = []
	for i in s.n as int:
		var a := player.helpers.call_ally(s.kind as String, s.dur as float)
		if a != null: them.append(a)
	_bands[s.id] = [s, them]
	player.mods.set_layer("band_" + (s.id as String), s.get("mods", {}) as Dictionary)
	player.apply_mods()
	player.health.heal(player.health.max_health * (s.get("heal", 0.0) as float))
	var sp := Fx.solid(player.get_parent())
	if sp: sp.pillar(player.global_position, 40.0, s.col as Color, 0.6)
	Fx.ring(player.get_parent(), player.global_position, 110.0, s.col as Color, 0.4)

func _pull(s: Dictionary) -> void:
	var at := _from(s)
	Fx.ring(player.get_parent(), at, s.r as float, s.col as Color, 0.3)
	for t in player.weapons._targets():
		var away := t.global_position.distance_to(at)
		if t is Enemy and not t is Boss and away <= (s.r as float) and away > 60.0:
			(t as Enemy).knockback((at - t.global_position).normalized() * sqrt(3000.0 * (away - 55.0)))   # knockback slows by 1500 a second: this lands them at his feet, and walls stop them
	_later(0.4, func() -> void:
		var c: Vector2 = s.at if s.has("at") else player.global_position
		_boom(c, 165.0, s.col as Color)
		area(c, 165.0, s))

func _chain(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	var at := _from(s) + Vector2(0, -30)
	var done := {}
	var look := _from(s) + d * clampf(aim.length(), 80.0, 420.0)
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
	var sp := Fx.solid(player.get_parent())
	if sp and not _orbits.has(s.id):
		var id: String = s.id
		var on := func() -> bool: return _orbits.has(id)
		if s.get("swarm", false): sp.swarm(player, (s.n as int) * 2, s.r as float, s.col as Color, on)
		else: sp.circle(player, s.n as int, s.r as float, s.col as Color, 4.2, on)
	_orbits[s.id] = [s, s.dur as float, 0.0]

func _cry_start(s: Dictionary) -> void:
	_cries[s.id] = [s, s.dur as float]
	player.mods.set_layer("cry_" + (s.id as String), s.get("mods", {}) as Dictionary)
	player.apply_mods()
	player.health.heal(player.health.max_health * (s.get("heal", 0.0) as float))
	if s.has("ward"): player.health.ward = maxf(player.health.ward, player.health.max_health * (s.ward as float))
	var r := maxf(s.get("r", 0.0) as float, 90.0)
	var sp := Fx.solid(player.get_parent())
	if sp:
		sp.pillar(player.global_position, 46.0, s.col as Color, 0.8)
		sp.cracks(player.global_position, r * 0.7, s.col as Color, 2.2)
	for i in 3:
		_later(0.09 * i, func() -> void: Fx.ring(player.get_parent(), player.global_position, r * (0.5 + 0.25 * i), s.col as Color, 0.4))
	for t in player.weapons._targets():
		if WeaponController.gap(t, player.global_position) <= (s.get("r", 0.0) as float):
			sway(t, s)
	Fx.shake(player, 7.0, 0.3)

## The druid in another shape, or ("") himself again: how he strikes, what he is made of and how he looks change with it.
func change(to: String, s: Dictionary = {}) -> void:
	if to == form and s.is_empty(): return
	form = to
	player.weapons.shape(to)
	player.mods.set_layer("form", s.get("mods", {}) as Dictionary if to != "" else {})
	var life := player.health.current / maxf(player.health.max_health, 1.0)
	player.apply_mods()
	player.health.current = player.health.max_health * life      # as hurt as he was
	if s.is_empty(): return
	var at := player.global_position
	var sp := Fx.solid(player.get_parent())
	if sp:
		sp.pillar(at, 52.0, s.col as Color, 0.7)
		sp.smoke(at, 24.0, 12, 60.0, (s.col as Color).darkened(0.6), 0.8)
	_boom(at, s.r as float, s.col as Color)
	area(at, s.r as float, s, 120.0)

## A thing that wanders off and does its work as it goes (SkillField moves it).
func _orb(s: Dictionary, d: Vector2) -> void:
	var n: int = s.get("n", 1)
	for i in n:
		var w := d.rotated(deg_to_rad((s.get("spread", 0.0) as float) * (float(i) / maxi(n - 1, 1) - 0.5))) if n > 1 else d
		var f := SkillField.lay(player.get_parent(), self, s, _from(s) + w * 36.0)
		f.go = w * (s.speed as float)

## It flies, and bursts where it meets anyone, or rock, or the end of its way.
func _bomb(s: Dictionary, d: Vector2) -> void:
	var n: int = s.get("n", 1)
	for i in n:
		var w := d.rotated(deg_to_rad((s.get("spread", 0.0) as float) * (float(i) / maxi(n - 1, 1) - 0.5))) if n > 1 else d
		var p := Projectile.spawn(player.get_parent(), _from(s) + w * 20.0, w * (s.speed as float), 0.0, s.col as Color, false, 0)
		p.lift = 40.0
		p.radius = 11.0
		p.life = s.life as float
		p.look = "fireball"
		p.on_end = func(at: Vector2) -> void:
			_boom(at, s.r as float, s.col as Color, true)
			area(at, s.r as float, s, 60.0)
			if s.has("leaves"):
				var rest := s.duplicate()
				rest.erase("leaves")
				rest.merge(s.leaves as Dictionary, true)
				rest["mult"] = (s.leaves.mult as float) * (s.mult as float) / maxf(SkillsData.find(s.id as String).get("mult", 1.0) as float, 0.01)
				SkillField.lay(player.get_parent(), self, rest, at)

func _strafe_start(s: Dictionary) -> void:
	_strafe = s
	_strafe_t = s.dur as float
	_tick = 0.0

## One moment of shooting on the run: an arrow for each of the nearest foes he can see.
func _strafe_shot() -> void:
	var s := _strafe
	var rm := _room()
	var o := player.global_position
	var foes := player.weapons._targets().filter(func(t: Node2D) -> bool: return t.global_position.distance_to(o) < (s.r as float) and (rm == null or rm.sees(o, t.global_position)))
	foes.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(o) < b.global_position.distance_squared_to(o))
	for i in s.n as int:
		var d := player.facing.rotated(rng.randf_range(-0.12, 0.12))
		if not foes.is_empty():
			d = ((foes[i % foes.size()] as Node2D).global_position - o).normalized()
			if i == 0: player.facing = d
		var p := Projectile.spawn(player.get_parent(), o + d * 18.0, d * 1150.0, 0.0, s.col as Color, false, s.pierce as int, func(t: Node2D, _a: float) -> void: hit(t, s, o))
		p.lift = 40.0
		p.life = 0.6
		p.look = "arrow"
	player.weapons.show_move(s.move as String, 0.2, "strafe")

func _ground(s: Dictionary, d: Vector2, aim: Vector2) -> void:
	var at: Vector2 = s.at if s.has("at") else _reach(d, clampf(aim.length(), 0.0, 520.0))
	if s.get("round", false): at = player.global_position
	if s.has("row"):      # a wall: so many side by side, across his way
		var side := d.orthogonal()
		for i in s.row as int:
			var p := at + side * ((s.r as float) * 1.2 * (i - ((s.row as int) - 1) * 0.5))
			if _room() == null or not _room().solid_at(p): SkillField.lay(player.get_parent(), self, s, p)
		return
	if s.shape == "sentry":   # so many at a time: the oldest makes way
		var mine := player.get_parent().get_children().filter(func(n: Node) -> bool: return n is SkillField and (n as SkillField).s.shape == "sentry" and not n.is_queued_for_deletion())
		while mine.size() >= (s.get("max", 1) as int):
			(mine.pop_front() as Node).queue_free()
	SkillField.lay(player.get_parent(), self, s, at)

func sentries() -> int:
	return player.get_parent().get_children().filter(func(n: Node) -> bool: return n is SkillField and (n as SkillField).s.shape == "sentry" and not n.is_queued_for_deletion()).size()

## A blow that lands with weight: ring, rubble, shake.
func _boom(at: Vector2, r: float, col: Color, small: bool = false) -> void:
	var par := player.get_parent()
	var sp := Fx.solid(par)
	if sp:
		sp.impact(at, r, col, small)
		if not small: Fx.shake(player, 9.0, 0.26)
		return
	Fx.ring(par, at, r, col, 0.32)
	Fx.ring(par, at, r * 0.6, col.lightened(0.4), 0.2)
	Fx.burst(par, at, col, 14, r * 0.8)
	if small:
		return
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
	if not _strafe.is_empty():
		_strafe_t -= delta
		_tick -= delta
		if _tick <= 0.0:
			_tick += _strafe.rate as float
			_strafe_shot()
		if _strafe_t <= 0.0: _strafe = {}
	for id in _bands.keys():      # none of them stands any more
		if not (_bands[id][1] as Array).any(func(a: Variant) -> bool: return is_instance_valid(a) and not (a as Ally).is_queued_for_deletion()): _end_band(id as String)
	var back := player.mods.total("regen")
	if back > 0.0: player.health.heal(player.health.max_health * back * delta)
	if not _whirl.is_empty():
		_whirl_t -= delta
		_tick -= delta
		if _tick <= 0.0:
			_tick = _whirl.tick as float
			player.weapons.show_move(_whirl.move as String, 0.3, "whirl")
			Fx.slash(player.get_parent(), player.global_position, Vector2.from_angle(_t * 13.0), _whirl.r as float, 360.0, _whirl.col as Color, 0.2)
			area(player.global_position, _whirl.r as float, _whirl)
		if _whirl_t <= 0.0:
			_whirl = {}
	for k in _orbits.keys():
		var o: Array = _orbits[k]
		o[1] -= delta
		o[2] -= delta
		if o[2] <= 0.0:
			o[2] = o[0].tick as float
			area(player.global_position, (o[0].r as float) + (0.0 if o[0].get("swarm", false) else 26.0), o[0])
		if o[1] <= 0.0:
			_orbits.erase(k)
	for id in _cries.keys():
		_cries[id][1] -= delta
		if _cries[id][1] <= 0.0: _end_cry(id as String)
	queue_redraw()

func _draw() -> void:
	for k in _orbits if Fx.solid(player.get_parent()) == null else {}:
		var _orbit: Dictionary = _orbits[k][0]
		var _orbit_t: float = _orbits[k][1]
		var c: Color = _orbit.col
		var fade := clampf(_orbit_t / 0.4, 0.0, 1.0)
		if _orbit.get("swarm", false):   # locusts: a restless cloud, not a ring
			for i in _orbit.n as int:
				var h := fposmod(i * 0.618, 1.0)
				var sa := _t * (2.0 + 3.0 * h) * (1.0 if i % 2 == 0 else -1.0) + i * 2.4
				var sr := (_orbit.r as float) * (0.35 + 0.65 * absf(sin(_t * (0.7 + h) + i)))
				var sp := Vector2(cos(sa), sin(sa) * 0.62) * sr + Vector2(0, -24.0 + 8.0 * sin(_t * 9.0 + i))
				draw_line(sp, sp - Vector2(-sin(sa), cos(sa) * 0.62) * 9.0 * (1.0 if i % 2 == 0 else -1.0), Color(c.r, c.g, c.b, 0.85 * fade), 3.0)
				draw_circle(sp, 2.6, Color(0.12, 0.16, 0.05, fade))
		for i in 0 if _orbit.get("swarm", false) else _orbit.n as int:
			var a := _t * 4.2 + TAU * i / (_orbit.n as int)
			var at := Vector2(cos(a) * (_orbit.r as float), sin(a) * (_orbit.r as float) * 0.62 - 26.0)
			var dir := Vector2(-sin(a), cos(a) * 0.62).normalized()
			var side := dir.orthogonal()
			draw_colored_polygon(PackedVector2Array([at - dir * 26.0 - side * 5.0, at + dir * 26.0, at - dir * 26.0 + side * 5.0, at - dir * 17.0]), Color(c.r, c.g, c.b, 0.85 * fade))
			draw_line(at - dir * 22.0, at + dir * 24.0, Color(1, 1, 1, 0.8 * fade), 1.5)
			draw_line(at - dir * 60.0, at - dir * 20.0, Color(c.r, c.g, c.b, 0.25 * fade), 6.0)
	for id in _cries:
		draw_set_transform(Vector2(0, 17), 0.0, Vector2(1.0, 0.36))
		var c2: Color = _cries[id][0].col
		for i in 3:
			var k := fmod(_t * 0.8 + i / 3.0, 1.0)
			draw_arc(Vector2.ZERO, 18.0 + 26.0 * k, 0.0, TAU, 30, Color(c2.r, c2.g, c2.b, 0.7 * (1.0 - k)), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
