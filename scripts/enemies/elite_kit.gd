class_name EliteKit
extends Node2D
## Runs an elite's (or a guardian's) powers: a child of the enemy that uses each on its own clock while it is awake,
## and draws what the hero must see. Every harmful one is announced on the ground before it hurts.

var powers: Array[String] = []
var foe: Enemy
var shield: float = 0.0            ## seconds of immunity left
var _cd: Dictionary = {}
var _spark: float = 0.0
var _pull: float = -1.0            ## vortex wind-up
var _t: float = 0.0
var thorns: float = 0.0           ## seconds what strikes it is struck back
var anger: int = 0                ## avenger: how many of its pack have fallen
var _risen: bool = false          ## it has shown itself (EliteFx.rise)
var _bodied: bool = false         ## Auras shows it all in 3D
var _tag: Node2D = null            ## name and powers over its head, clear of the creature's outline shader

const PULL_R := 330.0
const WARD_R := 175.0            ## how far the air is thick round one with an Arrow Ward
const K := {"tethering": 9.0, "tidal": 14.0, "ringing": 16.0, "molten": 8.0, "burst": 24.0, "frozen": 17.0, "mortar": 17.0, "blighted": 10.0, "spark": 9.0, "arcane": 12.0,
	"thunder": 17.0, "orbiter": 12.0, "erupting": 17.0, "firechain": 12.0, "pulsing": 13.0, "toxic": 13.0, "thorned": 6.0, "ground": 9.0, "doom": 30.0, "starfall": 17.0, "bonestorm": 14.0, "cyclone": 10.0, "reaper": 15.0}   ## damage before the floor's threat
var pack: Array = []              ## those it came with (Room._bring)
var _scare: float = 0.0           ## seconds till its blows can frighten him again
static var wards: Array[EliteKit] = []      ## in whose air his shots crawl

func _ready() -> void:
	foe = get_parent() as Enemy
	show_behind_parent = true
	plan(0)
	foe.died.connect(_on_death)
	if not foe is Boss:
		_tag = Node2D.new()
		_tag.z_index = 20
		_tag.draw.connect(_draw_tag)
		add_child(_tag)
	if powers.has("hushing"): wards.append(self)
	if powers.has("vampiric"):
		var hero := foe.player_ref()
		if hero != null:
			hero.hurt_taken.connect(_drink)

func _exit_tree() -> void:
	wards.erase(self)

## When it uses each for the first time: one at once, the rest close behind. turn: which of its pack it is. Each begins with another power, a moment after the one before,
## so that three champions open with three different ones and never all with the same.
const FIRST := 0.45
const NEXT := 1.1
func plan(turn: int) -> void:
	var own := powers.filter(func(p: String) -> bool: return AffixData.POWERS[p].every > 0.0)
	for i in own.size(): _cd[own[(i + turn) % own.size()]] = FIRST + NEXT * i + 0.4 * turn + randf() * 0.3 + (Boss.ENTER + 1.0 if foe is Boss else 0.0)

## How fast a shot of his flies at p: 1, or nearly not at all.
static func hush(p: Vector2) -> float:
	for k in wards:
		if is_instance_valid(k.foe) and not k.foe.asleep and k.foe.global_position.distance_squared_to(p) < WARD_R * WARD_R: return 0.2
	return 1.0

## Those of its pack who live and are near.
func mates() -> Array:
	return pack.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m != foe and not (m as Enemy).health.is_dead() and (m as Enemy).global_position.distance_to(foe.global_position) < 620.0)

## Life Bond: half of a wound goes to the others, as long as there are any.
func share(amount: float) -> float:
	if not powers.has("linked"): return amount
	var them := mates()
	if them.is_empty(): return amount
	for m in them: (m as Enemy).health.take_damage(amount * 0.5 / them.size())
	return amount * 0.5

## A blow of its own has struck him.
func landed(hero: Player) -> void:
	if powers.has("hurling"):
		var d := (hero.global_position - foe.global_position).normalized()
		hero.thrown(d if d != Vector2.ZERO else Vector2.DOWN, 210.0)
	if powers.has("dread") and _scare <= 0.0:
		_scare = 8.0
		hero.frighten(foe.global_position)

## One of its pack fell: Grave Call, Avenger.
func mourn(dead: Enemy = null) -> void:
	if foe.mirror: return
	if powers.has("gravecall") and dead != null and not dead.raised and not dead.banished and not foe.health.is_dead():
		var rm := foe.get_parent() as Room
		var at := dead.global_position
		var id := dead.def_id
		var sp := Fx.solid(rm)
		if sp != null: sp.glyph(at, 62.0, _col("gravecall"), 1.7)
		_later(1.5, func() -> void:
			var up := rm.add_enemy(id, at)
			up.raised = true
			up.health.max_health *= 0.6
			up.health.current = up.health.max_health
			Fx.burst(rm, at, _col("gravecall"), 14, 80.0)
			if sp != null and is_instance_valid(sp): sp.pillar(at, 42.0, _col("gravecall"), 0.6))
	if not powers.has("avenger") or foe.health.is_dead() or anger >= 4:
		return
	anger += 1
	foe.dmg_mult *= 1.3
	foe.size_k *= 1.09
	foe.def = foe.def.duplicate()
	foe.def["speed"] = (foe.def.get("speed", 0.0) as float) * 1.12
	Fx.ring(foe.get_parent(), foe.global_position, 90.0, _col("avenger"), 0.4)

## Stunned: what it was about to do, or was doing itself, is lost.
func broken() -> void:
	_pull = -1.0
	_soon.clear()

## As much as the wound was worth to him, a fifth of that to it: his whole life would give it a fifth of its own. (By the wound, not by the blow: burning ground
## wounds many times a second, and it stood there for ever.)
func _drink(amount: float) -> void:
	if is_instance_valid(foe) and not foe.mirror and not foe.asleep and not foe.health.is_dead() and foe.global_position.distance_to(foe.player_ref().global_position) < 520.0:
		foe.health.heal(foe.health.max_health * (0.07 if foe is Boss else 0.2) * minf(amount / foe.player_ref().health.max_health, 1.0))
		Fx.ring(foe.get_parent(), foe.global_position, 46.0, _col("vampiric"), 0.35)

func _col(p: String) -> Color:
	return AffixData.POWERS[p].color as Color

## A patch of ground that is struck after `delay`; more: what else the Hazard should know (skin, dur, effect).
func _zone(at: Vector2, r: float, delay: float, dmg: float, p: String, more: Dictionary = {}) -> Hazard:
	var rm := foe.get_parent() as Room
	if rm != null and rm.solid_at(at) and not foe is Boss:
		return null
	return Hazard.cast(foe.get_parent(), at, "circle", {"r": r, "warn": delay, "dmg": dmg, "dur": 0.42, "tick": 0.5, "col": _col(p)}.merged(more, true))

func _more(kind: String, at: Vector2, d: Dictionary, p: String) -> Hazard:
	return Hazard.cast(foe.get_parent(), at, kind, {"col": _col(p), "dmg": K.get(p, 10.0)}.merged(d, true), foe)

## Those who fight beside it, near enough to matter.
func _pack() -> Array:
	return foe.get_tree().get_nodes_in_group("enemy").filter(func(o) -> bool: return o != foe and not (o as Enemy).asleep and (o as Enemy).global_position.distance_to(foe.global_position) < 620.0)

func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _tag != null:
		_tag.queue_redraw()
	if not _bodied and Fx.solid(foe.get_parent()) != null and Stage.turn():
		_bodied = true
		Auras.elite(self, Spells.now)
	if not _risen and _bodied and not foe.asleep and foe.visible:
		_risen = true
		if not foe is Boss and not foe.health.is_dead(): EliteFx.rise(foe, Spells.now)
	if foe.mirror:      # its powers are at work elsewhere; here only the light of them runs on
		shield = maxf(shield - delta, 0.0)
		thorns = maxf(thorns - delta, 0.0)
		return
	if foe.asleep or foe.health.is_dead() or foe.stun_t > 0.0:   # stunned: none of its powers either
		return
	shield = maxf(shield - delta, 0.0)
	thorns = maxf(thorns - delta, 0.0)
	_scare = maxf(_scare - delta, 0.0)
	for q in _soon.duplicate():
		q[0] = (q[0] as float) - delta
		if (q[0] as float) <= 0.0:
			_soon.erase(q)
			(q[1] as Callable).call()
	_spark = maxf(_spark - delta, 0.0)
	var hero := foe.player_ref()
	if hero == null or hero.health.is_dead():
		return
	var to := hero.global_position - foe.global_position
	if _pull >= 0.0:
		_pull += delta
		if _pull >= 0.8:
			_pull = -1.0
			if to.length() < PULL_R and not hero.flying():
				hero.drag(-to.normalized() * maxf(to.length() - 60.0, 0.0))
				Sfx.play("special_hammer")
	for p in powers:
		var every := AffixData.POWERS[p].every as float
		if every <= 0.0:
			continue
		_cd[p] = (_cd[p] as float) - delta
		if (_cd[p] as float) <= 0.0 and to.length() < 760.0:
			_cd[p] = every * randf_range(0.85, 1.2)
			_use(p, hero, to)

func _use(p: String, hero: Player, to: Vector2) -> void:
	match p:
		"molten":
			if foe.velocity.length() > 15.0:
				_zone(foe.global_position, 34.0, 0.7, K.molten, p, {"dur": 2.4})
		"frozen":      # balls of ice come down, and a moment later they burst into spikes
			for i in 3:
				var at := hero.global_position + Vector2.from_angle(TAU * i / 3.0 + randf()) * randf_range(20.0, 60.0 if i == 0 else 130.0)
				if _zone(at, 62.0, 1.1, K.frozen * 0.7, p, {"skin": "ice", "effect": "chill", "lob": foe.global_position}) == null: continue
				var turn := randf() * TAU
				_later(1.35, func() -> void: for k in 4: for j in 2: _zone(at + Vector2.from_angle(turn + PI * 0.5 * k) * (70.0 + 52.0 * j), 32.0, 0.45 + 0.1 * j, K.frozen * 0.6, p, {"skin": "ice"}))
		"vortex":      # the floor turns under him; then it closes its hand
			if to.length() < 420.0:
				_more("well", foe.global_position, {"warn": 0.7, "dur": 2.2, "pull": 135.0, "reach": PULL_R + 60.0, "r": 30.0, "dmg": 8.0, "tick": 0.7}, p)
				_later(2.5, func() -> void: if foe.global_position.distance_to(hero.global_position) < PULL_R and not hero.flying(): _pull = 0.0)
				Sfx.play("enemy_telegraph")
		"jailer":      # irons, and a chain to the place where they closed
			var cell := hero.global_position
			_zone(cell, 62.0, 0.95, 4.0, p, {"skin": "chain", "effect": "root"})
			_more("leash", cell, {"warn": 1.5, "dur": 3.0, "r": 165.0, "dmg": 6.0, "tick": 0.6}, p)
		"teleporter":
			if to.length() > 130.0:
				var rm := foe.get_parent() as Room
				var at := hero.global_position + Vector2.from_angle(randf() * TAU) * 100.0
				if rm == null or not rm.solid_at(at):
					Fx.burst(foe.get_parent(), foe.global_position, _col(p), 12, 50.0)
					var sp4 := Fx.solid(foe.get_parent())
					if sp4 != null: for q in [foe.global_position, at]:
						sp4.column(q, 90.0, 320.0, _col(p), 0.5)
						sp4.wisp(q, 44.0, 74.0, _col(p), 0.5)
						sp4.star(q, 40.0, 70.0, _col(p), 0.2)
					_zone(foe.global_position, 78.0, 0.8, 13.0, p)      # what it leaves behind goes off
					foe.global_position = at
					Stage.jumped(foe)
					foe.cd = maxf(foe.cd, 0.6)   # never strikes the moment it lands
					Fx.ring(foe.get_parent(), at, 60.0, _col(p), 0.4)
		"shielding":
			shield = 1.2 if foe is Boss else 2.2
			var held := mates()      # one of its pack stands under it too; when it breaks, splinters
			if not held.is_empty() and (held[0] as Enemy).kit != null: ((held[0] as Enemy).kit as EliteKit).shield = maxf((held[0] as Enemy).kit.shield, 1.4)
			_later(shield, func() -> void: _more("ring", foe.global_position, {"warn": 0.25, "dur": 0.9, "v": 260.0, "r0": 40.0, "thick": 20.0, "gaps": [[0.0, 0.5], [2.1, 0.5], [4.2, 0.5]], "dmg": 10.0}, p))
			Sfx.play("special_sword")
		"mortar":      # four in a row, walking over him
			if to.length() > 170.0:
				var step := Vector2.from_angle(randf() * TAU) * 64.0
				for i in 4: _zone(hero.global_position + step * (i - 1.5), 54.0, 0.95 + 0.22 * i, K.mortar, p, {"skin": "stone", "lob": foe.global_position})
		"blighted":
			_zone(hero.global_position, 82.0, 1.0, K.blighted, p, {"dur": 4.2, "skin": "plague", "go": hero.velocity.limit_length(1.0) * 42.0})      # it creeps the way he was going
		"arcane":
			var rm3 := foe.get_parent() as Room      # it stands beside him, and its ray begins on the side away from him
			var side := Vector2.from_angle(randf() * TAU) * 120.0
			var by_him := hero.global_position + side
			if rm3 != null: by_him = rm3._free(by_him)
			var sp3 := Fx.solid(foe.get_parent())
			if sp3 != null: EliteFx.sentry(by_him, sp3, _col(p), 7.0)
			_more("beam", by_him, {"warn": 0.9, "dur": 6.0, "n": 2, "a0": side.angle() + PI * 0.5, "spin": 0.95 if randf() < 0.5 else -0.95, "len": 300.0, "w": 22.0, "skip": 10.0, "tick": 0.5}, p)
		"thunder":
			for i in 5:
				_later(0.55 * i, func() -> void:
					if i < 4: _zone(hero.global_position + hero.velocity * 0.25 + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 46.0), 58.0, 0.75, K.thunder, p, {"skin": "storm", "effect": "stun"})
					else:      # the last one forks
						var hit := hero.global_position
						_zone(hit, 66.0, 0.9, K.thunder, p, {"skin": "storm", "effect": "stun"})
						for k in 3: _more("beam", hit, {"skin": "storm", "warn": 1.0, "dur": 0.3, "a0": TAU * k / 3.0 + _t, "len": 260.0, "w": 24.0, "skip": 50.0}, p))
		"orbiter":
			_more("orbit", hero.global_position + Vector2.from_angle(randf() * TAU) * 60.0, {"skin": "storm", "warn": 0.9, "dur": 6.5, "n": 4, "rr": 14.0, "r0": 175.0, "r1": 62.0, "sway": 18.0, "spin": 1.9, "a0": randf() * TAU}, p)
		"erupting":
			var run := [foe.global_position, to.angle()]      # a crack that bends after him
			for i in 11: _later(0.12 * i, func() -> void:
				run[1] = (run[1] as float) + clampf(angle_difference(run[1], (hero.global_position - (run[0] as Vector2)).angle()), -0.2, 0.2)
				run[0] = (run[0] as Vector2) + Vector2.from_angle(run[1]) * 62.0
				_zone(run[0], 42.0, 0.7, K.erupting, p, {"dur": 1.3}))
		"firechain":
			var near := _pack()
			near.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_to(foe.global_position) < b.global_position.distance_to(foe.global_position))
			for o in near.slice(0, 3):
				_more("line", foe.global_position, {"a": foe, "b": o, "w": 16.0, "warn": 0.8, "dur": 3.4, "tick": 0.6}, p)
		"walling":
			if to.length() < 420.0 and foe.get_parent() is Room:
				Barrier.raise(foe.get_parent() as Room, hero.global_position + to.normalized() * 92.0, to.angle() + PI * 0.5, _col(p))
				for i in 4: _zone(foe.global_position.lerp(hero.global_position, 0.4 + 0.2 * i), 44.0, 0.9 + 0.14 * i, 12.0, p, {"skin": "stone"})      # and stones come for whoever stands before it
		"pulsing":
			var heart := _more("ball", foe.global_position, {"skin": "ice", "warn": 0.7, "dur": 7.0, "v": to.normalized() * 118.0, "home": 1.5, "r": 27.0, "bounce": 99, "effect": "chill", "tick": 1.1}, p)
			for i in 3: _later(1.9 + 1.7 * i, func() -> void: if is_instance_valid(heart) and not foe.health.is_dead(): _more("ring", heart.global_position, {"skin": "ice", "warn": 0.3, "dur": 0.8, "v": 200.0, "r0": 30.0, "thick": 18.0, "gaps": [[_t, 0.8], [_t + PI, 0.8]], "effect": "chill", "dmg": 9.0}, p))      # it beats
		"toxic":
			_more("beam", foe.global_position, {"warn": 0.95, "dur": 2.4, "n": 4, "a0": to.angle() + 0.5, "spin": 0.5 if randf() < 0.5 else -0.5, "len": 400.0, "w": 30.0, "skip": 26.0, "tick": 0.6}, p)
		"illusion":
			var room := foe.get_parent() as Room
			if room != null and foe.health.current < foe.health.max_health * 0.85:
				for i in 2:
					var twin := room.add_enemy(foe.def_id, foe.global_position + Vector2.from_angle(randf() * TAU) * 80.0)
					twin.uncounted = true
					twin.size_k = foe.size_k
					twin.modulate = Color(1, 1, 1, 0.55)
					twin.health.max_health = foe.health.max_health * 0.04
					twin.health.current = twin.health.max_health
					twin.dmg_mult = foe.dmg_mult * 0.4
					twin.died.connect(func(x: Enemy) -> void: _zone(x.global_position, 74.0, 0.7, 11.0, p))      # struck down, it bursts
					Fx.ring(room, twin.global_position, 60.0, _col(p), 0.4)
		"doors":      # one under him, the other before its teeth; whoever stands in one comes out of the other
			var rm2 := foe.get_parent() as Room
			var there := rm2._free(foe.global_position + to.normalized() * (foe.hit_radius + 60.0)) if rm2 != null else foe.global_position
			var a := _zone(hero.global_position, 46.0, 1.0, 0.0, p, {"dur": 5.0, "skin": "door", "leads": there})
			var b := _zone(there, 46.0, 1.0, 0.0, p, {"dur": 5.0, "skin": "door", "leads": hero.global_position})
			if a != null and b != null:
				a.h["twin"] = b
				b.h["twin"] = a
		"ground":
			for i in 3:
				_later(0.6 * i, func() -> void:
					var at := hero.global_position
					_zone(at, 66.0, 0.85, K.ground, p, {"dur": 3.4})
					_later(1.5, func() -> void: for k in 2: _zone(at + Vector2.from_angle(_t * 3.0 + PI * k) * 92.0, 44.0, 0.7, K.ground, p, {"dur": 2.2})))      # it spreads
		"starfall":
			for i in 5:
				_later(0.42 * i, func() -> void:
					var where := hero.global_position + hero.velocity * 0.2 + Vector2.from_angle(randf() * TAU) * (0.0 if i == 0 else randf_range(0.0 if i % 2 == 0 else 60.0, 120.0))
					var sp6 := Fx.solid(foe.get_parent())
					if _zone(where, 62.0, 1.15, K.starfall, p, {"dur": 1.0}) != null and sp6 != null: sp6.fall(where, 62.0, _col(p), 1.15))
		"bonestorm":
			var g := randf() * TAU
			_more("ring", foe.global_position, {"skin": "bone", "warn": 0.9, "dur": 1.9, "v": 215.0, "r0": 46.0, "thick": 24.0, "gaps": [[g, 0.42], [g + 2.1, 0.42], [g + 4.2, 0.42]]}, p)
			_later(2.2, func() -> void: _more("ring", foe.global_position, {"skin": "bone", "warn": 0.5, "dur": 1.75, "v": -230.0, "r0": 440.0, "thick": 24.0, "gaps": [[g + 1.0, 0.42], [g + 3.1, 0.42], [g + 5.2, 0.42]]}, p))      # and home again
		"cyclone":
			for i in 2:
				_more("ball", foe.global_position + to.normalized().rotated(0.9 - 1.8 * i) * 50.0, {"skin": "wind", "warn": 0.9, "dur": 6.0, "v": to.normalized().rotated(0.6 - 1.2 * i) * 135.0, "home": 0.75, "r": 34.0, "bounce": 99, "tick": 0.9}, p)
		"reaper":
			for i in 3:
				_more("fling", foe.global_position, {"warn": 0.75, "dur": 1.7, "d": to.normalized().rotated(0.55 * (i - 1)), "len": 430.0, "curve": 90.0 * (i - 1), "r": 30.0}, p)
		"doom":
			var sp7 := Fx.solid(foe.get_parent())
			if sp7 != null: _later(2.0, func() -> void: if is_instance_valid(sp7): sp7.charge(hero.global_position, 0.6, _col(p)))
			_zone(hero.global_position, 118.0, 2.6, K.doom, p, {"mark": true, "chase": 235.0, "lock": 0.6})
			_later(2.15, func() -> void: _zone(hero.global_position, 250.0, 1.15, K.doom * 0.5, p, {"hole": 135.0}))      # whoever ran too far meets its edge
		"thorned":
			thorns = 2.4
			if foe.kind != "guard": _zone(foe.global_position, 150.0, 0.8, 13.0, p, {"skin": "thorn", "hole": 70.0})
		"tethering":      # a chain between him and it
			_more("leash", foe.global_position, {"on": foe, "warn": 0.9, "dur": 4.0, "r": 215.0, "tick": 0.55}, p)
		"tidal":      # blades of water, one after another, each a little beside the last
			for i in 3: _later(0.5 * i, func() -> void:
				var way := (hero.global_position - foe.global_position).angle() + (i - 1) * 0.5
				_more("ring", foe.global_position, {"warn": 0.7, "dur": 1.9, "v": 290.0, "r0": 40.0, "thick": 26.0, "gaps": [[way + PI, PI - 0.5]]}, p))
		"ringing":      # near it, then far from it, then near
			for i in 3: _later(0.6 * i, func() -> void: _zone(foe.global_position, 150.0 if i % 2 == 0 else 300.0, 0.95, K.ringing, p, {"hole": 0.0 if i % 2 == 0 else 150.0}))
			Sfx.play("special_sword")

var _soon: Array = []
func _later(sec: float, cb: Callable) -> void:
	_soon.append([sec, cb])

## The foe was struck. False = the blow does nothing (shield).
func struck() -> bool:
	if shield > 0.0:
		return false
	if thorns > 0.0 and _spark <= 0.0:
		_spark = 0.35
		var hero := foe.player_ref()
		if hero != null and hero.global_position.distance_to(foe.global_position) < 230.0:
			hero.hurt(K.thorned, foe.global_position)
	if powers.has("electrified") and _spark <= 0.0 and randf() < 0.4:
		_spark = 0.8
		Fx.ring(foe.get_parent(), foe.global_position, 70.0, _col("electrified"), 0.25)
		var a := randf() * TAU
		for i in 5:
			var d := Vector2.from_angle(a + TAU * i / 5.0)
			Projectile.spawn(foe.get_parent(), foe.global_position + d * foe.hit_radius, d * 230.0, K.spark, _col("electrified"), true)
	return true

func _on_death(_e: Enemy) -> void:
	if not foe.fading and powers.has("molten"):
		_zone(foe.global_position, 120.0, 1.3, K.burst, "molten")

func _draw_tag() -> void:
	if not foe.titled:
		return
	var bar := -foe.hit_radius * (4.2 if foe.def.behavior == "charger" else 6.4)
	var top := minf(-(float(foe._sprite_info.get("top_h", 90.0)) - float(foe._sprite_info.get("feet", foe.hit_radius))), bar) - 10.0
	var f := UiTheme.display()
	for ln in [[foe.display_name, 17, Color(1.0, 0.85, 0.4) if foe.kind == "leader" else Color(0.6, 0.82, 1.0), -17.0], [AffixData.names(powers), 14, Color(1.0, 0.95, 0.85), 0.0]]:
		var w := f.get_string_size(ln[0] as String, HORIZONTAL_ALIGNMENT_LEFT, -1, ln[1] as int).x
		var at := Vector2(-w * 0.5, top + (ln[3] as float))
		_tag.draw_string_outline(f, at, ln[0] as String, HORIZONTAL_ALIGNMENT_LEFT, -1, ln[1] as int, 5, Color(0, 0, 0, 0.9))
		_tag.draw_string(f, at, ln[0] as String, HORIZONTAL_ALIGNMENT_LEFT, -1, ln[1] as int, ln[2] as Color)

func _draw() -> void:
	if foe == null or _bodied:
		return
	var r := foe.hit_radius
	draw_set_transform(Vector2(0, r + 6.0), 0.0, Vector2(1.0, 0.34))
	for i in powers.size():   # one slow ring of light per power, so what it can do is visible from afar
		var c := _col(powers[i])
		var a := _t * (0.9 + 0.25 * i) * (1.0 if i % 2 == 0 else -1.0)
		draw_arc(Vector2.ZERO, r * 1.7 + i * 7.0, a, a + TAU * 0.72, 30, Color(c.r, c.g, c.b, 0.75), 3.0)
	draw_circle(Vector2.ZERO, r * 1.7, Color(_col(powers[0]).r, _col(powers[0]).g, _col(powers[0]).b, 0.14))
	if _pull >= 0.0:
		var k := _pull / 0.8
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var vc := _col("vortex")
		for i in 3:
			draw_arc(Vector2.ZERO, PULL_R * (1.0 - fmod(k + i / 3.0, 1.0)), 0.0, TAU, 48, Color(vc.r, vc.g, vc.b, 0.6), 3.0)
		draw_arc(Vector2.ZERO, PULL_R, 0.0, TAU, 48, Color(vc.r, vc.g, vc.b, 0.9), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if powers.has("electrified") or powers.has("thunder") or powers.has("orbiter"):   # lightning crawls over it
		var ec := _col("electrified")
		for i in 2:
			var a2 := randf() * TAU
			var q := Vector2(cos(a2) * r * 1.2, -r * 1.2 + sin(a2) * r * 1.5)
			var pts := PackedVector2Array([q])
			for j in 4:
				q += Vector2(randf_range(-11, 11), randf_range(-11, 11))
				pts.append(q)
			draw_polyline(pts, Color(ec.r, ec.g, ec.b, 0.4), 6.0)
			draw_polyline(pts, Color(1, 1, 1, 0.9), 1.5)
	if powers.has("molten") or powers.has("erupting") or powers.has("firechain"):   # it burns
		for i in 5:
			var h := fposmod(_t * 1.1 + i * 0.21, 1.0)
			var gl := r * 1.1 * (1.0 - h)
			var mc := _col("erupting")
			draw_texture_rect(WeaponArt.glow(), Rect2(Vector2(sin(i * 2.1 + _t * 2.0) * r * 0.9 - gl, -r * 3.4 * h - gl + r), Vector2(gl, gl) * 2.0), false, Color(mc.r, mc.g + 0.2 * (1.0 - h), mc.b, 0.6 * (1.0 - h)))
	if powers.has("frozen") or powers.has("pulsing"):   # frost falls from it
		for i in 5:
			var h2 := fposmod(_t * 0.6 + i * 0.21, 1.0)
			draw_circle(Vector2(sin(i * 2.4) * r * 1.3, -r * 3.0 * (1.0 - h2) + r), 2.5, Color(0.8, 0.95, 1.0, 0.8 * sin(h2 * PI)))
	if thorns > 0.0:
		for i in 12:
			var d3 := Vector2.from_angle(TAU * i / 12.0 + _t)
			draw_line(Vector2(0, -r) + d3 * r * 1.7, Vector2(0, -r) + d3 * r * 2.5, Color(1.0, 0.35, 0.3, 0.9), 4.0)
	if anger > 0:
		draw_texture_rect(WeaponArt.glow(), Rect2(Vector2(-r * 3.0, -r * 4.0), Vector2(r * 6.0, r * 6.0)), false, Color(1.0, 0.12, 0.08, minf(0.2 * anger, 0.7)))
	if shield > 0.0:
		var sc := _col("shielding")
		draw_circle(Vector2(0, -r), r * 2.3, Color(sc.r, sc.g, sc.b, 0.22))
		draw_arc(Vector2(0, -r), r * 2.3, 0.0, TAU, 40, Color(1, 1, 1, 0.8), 2.5)
