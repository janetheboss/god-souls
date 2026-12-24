class_name SetSigns
extends Node2D
## What each six-piece set is about: something it gathers, and the moment it lets go. Child of the Player, worn through LegendFx
## ({"sign": set} in LegendData.SETS counts the tiers). (2) begins the gathering, (4) feeds or guards it, (6) is the release.
## All it deals is a "proc": it sets nothing else off. Damage is in seconds of plain blows times POWER, which tests/bench_sets.gd keeps level.

const N: Dictionary = {
	"berserker": {"cost": 0.01, "cap": 0.6, "r": 300.0, "mult": 5.0},
	"cyber": {"cap": 5, "wait": 1.0, "mult": 1.1},
	"waste": {"cap": 40, "r": 110.0, "dur": 7.0, "mult": 0.5, "most": 3},
	"holy": {"cap": 12, "mult": 0.10, "fling": 3, "spear": 1.1},
	"dragon": {"cap": 5, "r": 130.0, "mult": 1.3, "spread": 2},
	"demon": {"r": 110.0, "mult": 0.9, "end": 2.2},
	"metal": {"beats": 8, "r": 235.0, "mult": 0.3, "rise": 0.18, "end": 3.0, "each": 0.35},
	"revenant": {"r": 95.0, "mult": 0.55},
	"bell": {"most": 3, "dur": 14.0, "r": 190.0, "mult": 0.8, "rise": 0.25, "tolls": 5, "end": 4.0},
	"wildhunt": {"mult": 0.4, "cap": 5, "each": 0.08},
	"tempest": {"cap": 12, "mult": 0.32},
	"eye": {"mult": 0.4, "column": 1.4},
	"phoenix": {"cap": 20, "r": 110.0, "mult": 0.22},
	"verdict": {"r": 165.0, "half": 0.7, "mult": 5.0},
	"star": {"cap": 7, "r": 125.0, "mult": 1.7},
	"storms": {"cap": 5, "dur": 7.0, "r": 85.0, "mult": 0.35, "line": 0.4},
	"faces": {"few": 2, "many": 4, "mult": 0.3},
	"names": {"cap": 7, "pull": 420.0, "write": 3, "r": 105.0, "mult": 0.5},
	"jade": {"cap": 10, "r": 260.0, "mult": 0.32, "heal": 0.01, "seed": 3},
	"brood": {"r": 230.0, "nest": 6, "dur": 14.0},
	"moon": {"cap": 8, "r": 420.0, "n": 6, "mult": 1.5},
}
## Raised or lowered until every set of a weapon is worth the same (bench_sets).
const POWER: Dictionary = {"berserker": 2.5, "cyber": 6, "waste": 6, "holy": 5, "dragon": 4, "demon": 3, "metal": 4, "revenant": 1.8, "bell": 4, "wildhunt": 4.5, "tempest": 0.8, "eye": 3, "phoenix": 2.6, "verdict": 3.5, "star": 3, "storms": 2.3, "faces": 2.8, "names": 4.5, "jade": 5, "brood": 1, "moon": 3.1}
static var trial: float = 1.0      ## bench_sets tries other strengths
const EL: Dictionary = {"berserker": "shadow", "cyber": "storm", "waste": "fire", "holy": "shadow", "dragon": "fire", "demon": "shadow", "metal": "storm", "revenant": "shadow", "bell": "storm", "wildhunt": "frost", "tempest": "storm",
	"eye": "shadow", "phoenix": "fire", "verdict": "fire", "star": "storm", "storms": "storm", "faces": "shadow", "names": "shadow", "jade": "shadow", "brood": "shadow", "moon": "frost"}
## What the HUD calls the thing gathered.
const WORD: Dictionary = {"berserker": "BLOOD DEBT", "waste": "RED STORM", "holy": "BONES", "metal": "BEATS", "bell": "BELLS", "star": "STARS", "storms": "STORMS", "moon": "MOON", "brood": "BROOD", "wildhunt": "THE PACK", "cyber": "MARKS", "names": "NAMES",
	"dragon": "EMBERS", "tempest": "ARROWS", "phoenix": "DEBTS", "verdict": "BRANDS", "jade": "TEETH", "faces": "FACES"}

var player: Player
var tiers: Dictionary = {}         ## set id -> 1, 2, 3
var on_foe: Dictionary = {}        ## foe's id -> [foe, set id, how many, shown]
var made: Array = []               ## things standing on the floor: {"kind", "node", "t", "tick", "n"}
var have: float = 0.0              ## what he himself carries: bones, stars, debt, the moon, the storm
var _rest: float = 0.0             ## a pause before the next release
var _still: float = 0.0            ## since the last rush (cyber)
var _tick: float = 0.0
var _seven: float = 0.0
var _prey: Enemy = null
var _halo: bool = false
var _room: Node = null
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	player.weapons.hit_landed.connect(_on_hit)
	player.weapons.killed.connect(_on_kill)
	player.skills.cast_done.connect(_on_cast)
	player.dashed.connect(func() -> void: if has("storms"): _storm(player.global_position))
	player.hurt_taken.connect(func(a: float) -> void: if has("berserker"): _owe(a / player.health.max_health))

func wear(now: Dictionary) -> void:
	if now.keys() != tiers.keys(): clear()
	tiers = now

func clear() -> void:
	for m in made: if is_instance_valid(m.node): (m.node as Node).queue_free()
	made.clear()
	on_foe.clear()
	have = 0.0
	_prey = null
	_known.clear()

func has(sid: String, tier: int = 1) -> bool:
	return int(tiers.get(sid, 0)) >= tier

static func num(sid: String, key: String) -> float:
	return (N[sid][key] as float) * ((POWER.get(sid, 1.0) as float) * trial if key in ["mult", "end", "each", "half", "column", "spear", "line"] and not (sid == "wildhunt" and key == "each") else 1.0)

func col(sid: String) -> Color:
	return RelicsData.SETS[sid].color

# --- what they are made of -----------------------------------------------------------------------------------------
func foes(at: Vector2, r: float) -> Array:
	return player.weapons._targets().filter(func(t: Node2D) -> bool: return t is Enemy and not (t as Enemy).asleep and not (t as Enemy).health.is_dead() and WeaponController.gap(t, at) <= r)

func _s(sid: String, mult: float, more: Dictionary = {}) -> Dictionary:
	var s := {"shape": "nova", "r": 100.0, "mult": mult, "col": col(sid), "el": EL[sid], "id": "sign", "coef": 0.1, "proc": true}
	s.merge(more, true)
	return s

func blast(sid: String, at: Vector2, r: float, mult: float, more: Dictionary = {}) -> void:
	player.skills.proc(_s(sid, mult, more.merged({"r": r})), at)

func strike(sid: String, e: Node2D, mult: float, more: Dictionary = {}) -> void:
	if is_instance_valid(e): player.skills.hit(e, _s(sid, mult, more), player.global_position)

## A line of light between two places: hurts what it crosses.
func line(sid: String, a: Vector2, b: Vector2, mult: float, wide: float = 26.0, up: float = 34.0) -> void:
	var sp := Fx.solid(player.get_parent())
	if sp: sp.beam(a, up, b, up, 5.0, col(sid), 0.22, 9.0 if EL[sid] == "storm" else 0.0)
	else: Fx.beam(player.get_parent(), a, (b - a).normalized(), a.distance_to(b), 5.0, col(sid), 0.22)
	for t in player.weapons._targets():
		var c := WeaponController.center_of(t)
		if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) < wide + player.weapons._radius_of(t): strike(sid, t, mult)

func later(sec: float, cb: Callable) -> void:
	player.skills._later(sec, cb)

func pull(at: Vector2, r: float) -> void:
	for e in foes(at, r):
		var away: float = e.global_position.distance_to(at)
		if not e is Boss and away > 60.0: e.knockback((at - e.global_position).normalized() * sqrt(3000.0 * (away - 55.0)))

func count(e: Node2D) -> int:
	return int((on_foe.get(e.get_instance_id(), [null, "", 0]) as Array)[2])

## n more of the set's marks on a foe; they hang about it for all to see.
func mark(sid: String, e: Enemy, n: int = 1) -> int:
	if e == null or not is_instance_valid(e) or e.health.is_dead(): return 0
	var k := e.get_instance_id()
	var row: Array = on_foe.get(k, [e, sid, 0, false])
	row[2] = mini(int(row[2]) + n, int(N[sid].cap))
	on_foe[k] = row
	var sp := Fx.solid(player.get_parent())
	if sp and not row[3]:
		row[3] = true
		Auras.pips(e, sp, int(N[sid].cap), col(sid), e.hit_radius + 16.0, 62.0, 2.2, func() -> int: return count(e) if is_instance_valid(e) else -1, sid in ["names", "cyber", "tempest", "jade"])
	return row[2]

func take(e: Node2D) -> int:
	var n := count(e)
	if n > 0: on_foe[e.get_instance_id()][2] = 0
	return n

func marked() -> Array:
	return on_foe.values().filter(func(r: Array) -> bool: return is_instance_valid(r[0]) and not (r[0] as Enemy).health.is_dead() and int(r[2]) > 0).map(func(r: Array) -> Enemy: return r[0])

## A thing left standing on the floor. It goes with the room.
func stand(kind: String, at: Vector2, sec: float, most: int) -> Dictionary:
	var mine := made.filter(func(m: Dictionary) -> bool: return m.kind == kind)
	while mine.size() >= most:
		var old: Dictionary = mine.pop_front()
		made.erase(old)
		if is_instance_valid(old.node): (old.node as Node).queue_free()
	var n := Node2D.new()
	n.position = at
	player.get_parent().add_child(n)
	var m := {"kind": kind, "node": n, "t": sec, "tick": 0.0, "n": 0}
	made.append(m)
	var sp := Fx.solid(player.get_parent())
	if sp: Auras.standing(n, sp, kind, col(kind), func() -> float: return m.t)
	return m

func things(kind: String) -> Array:
	return made.filter(func(m: Dictionary) -> bool: return m.kind == kind and is_instance_valid(m.node))

func helpers(kind: String = "") -> Array:
	return player.set_fx.allies.filter(func(a: Variant) -> bool: return is_instance_valid(a) and (kind == "" or (a as Ally).kind == kind))

func _say(t: String, sid: String) -> void:
	Fx.popup(player.get_parent(), player.global_position + Vector2(0, -112), t, col(sid), true)

func _carry(n: float, cap: float) -> bool:
	var was := have
	have = minf(have + n, cap)
	return was < cap and have >= cap

# --- each of them --------------------------------------------------------------------------------------------------
func _owe(share: float) -> void:
	have = minf(have + share, N.berserker.cap as float)

## Berserker: all the blood he has lost, given back at once from under their feet.
func _collect_blood() -> void:
	if have < 0.1: return
	var k := have / (N.berserker.cap as float)
	have = 0.0
	var me := player.global_position
	for e in foes(me, num("berserker", "r")):
		var sp := Fx.solid(player.get_parent())
		if sp: sp.spikes(e.global_position, 34.0, 5, 90.0 * (0.6 + k), Color(0.55, 0.02, 0.03), 0.5)
		strike("berserker", e, num("berserker", "mult") * k, {"heavy": true})
	Fx.ring(player.get_parent(), me, num("berserker", "r"), col("berserker"), 0.4)
	player.health.heal(player.health.max_health * 0.25 * k)

## Cyber: the blade goes home, and every cut it made opens.
func _sheathe() -> void:
	var cut := marked()
	if cut.is_empty(): return
	Fx.shake(player, 10.0, 0.25)
	for e in cut:
		var n := take(e)
		var at := WeaponController.center_of(e)
		for i in n: Fx.slash(player.get_parent(), at, Vector2.from_angle(rng.randf() * TAU), 95.0, 80.0, col("cyber"), 0.3)
		strike("cyber", e, num("cyber", "mult") * n, {"heavy": true})
	player.skills.cool(1, 99.0)

## Names: read aloud one after another; each bursts, and hurts who stands beside.
func _read(e: Enemy) -> void:
	var n := take(e)
	var at := e.global_position
	for i in n:
		later(0.09 * i, func() -> void:
			if is_instance_valid(e): at = e.global_position
			blast("names", at, num("names", "r"), num("names", "mult")))

## Dragon: a foe full of embers goes up, and seeds those beside it: a crowd burns down like a fuse.
func _erupt(e: Enemy) -> void:
	take(e)
	var at := e.global_position
	later(0.12, func() -> void:
		blast("dragon", at, num("dragon", "r"), num("dragon", "mult"), {"sway": "burn"})
		for o in foes(at, num("dragon", "r") + 30.0): if o != e: _ember(o, int(N.dragon.spread)))

func _ember(e: Enemy, n: int) -> void:
	if mark("dragon", e, n) >= int(N.dragon.cap) and has("dragon", 3): _erupt(e)

## Verdict: four brands of four elements; the fourth is the sentence.
func _brand(e: Enemy, el: String) -> void:
	var k := e.get_instance_id()
	var got: Dictionary = e.get_meta("brands", {})
	if got.has(el): return
	got[el] = true
	e.set_meta("brands", got)
	on_foe[k] = [e, "verdict", got.size(), on_foe.get(k, [0, 0, 0, false])[3]]
	if not on_foe[k][3]: _brands(e, k)
	if got.size() == 2: strike("verdict", e, num("verdict", "half"))
	if got.size() >= 4:
		e.set_meta("brands", {})
		take(e)
		if has("verdict", 3):
			for i in 4: later(0.07 * i, func() -> void: if is_instance_valid(e): Fx.ring(player.get_parent(), e.global_position, 60.0 + 34.0 * i, SkillsData.EL_COL[SkillsData.ELEMENTS[i]], 0.35))
			blast("verdict", e.global_position, num("verdict", "r"), num("verdict", "mult"), {"heavy": true, "sway": "stun"})

func _brands(e: Enemy, k: int) -> void:
	var sp := Fx.solid(player.get_parent())
	if sp:
		on_foe[k][3] = true
		Auras.pips(e, sp, 4, col("verdict"), e.hit_radius + 16.0, 62.0, 2.2, func() -> int: return count(e) if is_instance_valid(e) else -1, false, SkillsData.ELEMENTS.map(func(x: String) -> Color: return SkillsData.EL_COL[x]))

func _storm(at: Vector2) -> void:
	stand("storms", at, num("storms", "dur"), int(N.storms.cap))
	if has("storms", 3) and things("storms").size() >= int(N.storms.cap):
		var all := things("storms")
		for m in all:      # the ring of storms closes on itself
			var p: Vector2 = m.node.global_position
			later(0.35, func() -> void: blast("storms", p, 150.0, num("storms", "mult") * 5.0, {"sway": "stun"}))
			m.t = 0.3

## The bell he hung rings when the hammers are thrown near it; each toll is louder, the last one brings it down.
func _toll(m: Dictionary) -> void:
	m.n += 1
	var at: Vector2 = m.node.global_position
	var last: bool = has("bell", 3) and m.n >= int(N.bell.tolls)
	var loud: float = (1.0 + (N.bell.rise as float) * (m.n - 1)) * (1.0 if has("bell", 3) else 0.5)
	blast("bell", at, num("bell", "r") * (1.4 if last else 1.0), num("bell", "end") if last else num("bell", "mult") * loud, {"sway": "stun" if last else "", "heavy": last})
	Sfx.play("boss_phase" if last else "aoe_blast")
	if last: m.t = 0.0

func _on_hit(t: Node2D, _amount: float, _crit: bool) -> void:
	var e := t as Enemy
	if e == null or tiers.is_empty(): return
	var src := player.weapons.source
	if src == "proc" or src == "minion": return
	var plain := src == ""
	var by := -1
	var own := SkillsData.of(player.weapons.weapon_id)
	for i in own.size(): if own[i].id == src: by = i
	for sid in tiers:
		match sid:
			"berserker":
				if plain and player.health.current > player.health.max_health * 0.35:
					var paid := player.health.max_health * num("berserker", "cost")
					player.health.current -= paid
					_owe(num("berserker", "cost") * 2.0)
			"cyber": if by == 1: mark(sid, e, 1); _still = 0.0
			"waste":
				if by == 0 and _carry(player.weapons.coef * 2.0, num(sid, "cap")) and has(sid, 3):
					have = 0.0
					stand(sid, e.global_position, num(sid, "dur"), int(N[sid].most))
			"dragon": if plain or by == 1: _ember(e, 1 if plain else 2)
			"tempest": if by != 1: mark(sid, e, 1)
			"phoenix": if by != 1: mark(sid, e, 1)
			"verdict": _brand(e, SkillsData.PLAIN_EL.gun if plain else player.weapons.element)
			"names":
				if plain: mark(sid, e, 1)
				elif by == 0 and count(e) >= int(N[sid].cap) and has(sid, 3): _read(e)
			"jade": if plain or by == 0: mark(sid, e, 1); e.add_status("poison", player.weapons.second() * 0.04 * count(e), 4.0)
			"moon": if plain and _carry(player.weapons.coef, num(sid, "cap")): _say("FULL MOON", sid)
			"faces":
				if plain and _seven > 0.0 and has(sid, 3):
					for a in helpers("double"): if a.global_position.distance_to(e.global_position) < 420.0: strike(sid, e, num(sid, "mult") * 0.25)
			"wildhunt":
				if by == 0 and e == _prey and has(sid, 3) and _rest <= 0.0:
					_rest = 0.5
					for a in helpers():
						(a as Node2D).global_position = e.global_position + Vector2.from_angle(rng.randf() * TAU) * 40.0
						Stage.jumped(a)
						blast(sid, e.global_position, 80.0, num(sid, "mult") * (1.0 + (N[sid].each as float) * have))

func _on_kill(t: Node2D, _src: String) -> void:
	var e := t as Enemy
	if e == null or tiers.is_empty(): return
	var at := e.global_position
	if has("holy"): _carry(1.0, num("holy", "cap"))
	if has("wildhunt") and e == _prey:
		_carry(1.0, num("wildhunt", "cap"))
		_prey = null
	if has("brood", 2) and e.chill_t > 0.0 and rng.randf() < 0.5: player.set_fx.call_ally("skill", "spider", 12.0)
	if has("jade", 3) and count(e) > 0:
		for o in foes(at, 170.0): if o != e: mark("jade", o, int(N.jade.seed))
	on_foe.erase(e.get_instance_id())

func _on_cast(slot: int) -> void:
	if tiers.is_empty(): return
	var me := player.global_position
	var d := player.facing
	for sid in tiers:
		match sid:
			"berserker": if slot == 3 or slot == 1 and has(sid, 3): later(0.14, _collect_blood)
			"cyber": if slot == 1: _still = 0.0
			"holy":
				if slot == 2: _carry(3.0, num(sid, "cap"))
				elif slot == 0 and has(sid, 3) and have >= 1.0:      # the bones go with the thrust
					var n := mini(int(have), int(N[sid].fling))
					have -= n
					for i in n: player.skills.proc(_s(sid, num(sid, "spear"), {"shape": "wave", "w": 44.0, "len": 780.0, "speed": 1150.0, "id": "skewering_line"}), me, d.rotated(0.2 * (i - (n - 1) * 0.5)))
			"demon":
				if slot == 1 and has(sid, 2):
					later(0.36, func() -> void:
						var to := player.global_position
						for a in helpers():
							(a as Node2D).global_position = to + Vector2.from_angle(rng.randf() * TAU) * 60.0
							Stage.jumped(a)
							blast(sid, (a as Node2D).global_position, num(sid, "r"), num(sid, "mult")))
			"metal":
				if slot == 2: stand(sid, me, (N[sid].beats as int) * 0.5 + 0.3, 1)
				elif slot == 1 and has(sid, 3): later(0.36, func() -> void:
					for m in things(sid): if m.node.global_position.distance_to(player.global_position) < num(sid, "r"): m.n = int(N[sid].beats) - 1; m.tick = 0.0)
			"revenant":
				if slot == 0 and has(sid, 3):
					for a in helpers(): player.skills.proc(_s(sid, num(sid, "mult"), {"shape": "spiral", "n": 1, "r": 200.0, "dur": 1.2, "size": 30.0}), (a as Node2D).global_position, d)
				elif slot == 2 and has(sid, 2): for a in helpers(): blast(sid, (a as Node2D).global_position, num(sid, "r"), num(sid, "mult"), {"sway": "stun"})
			"bell":
				if slot == 1: later(0.38, func() -> void: stand(sid, player.global_position, num(sid, "dur"), int(N[sid].most)))
				elif slot == 0: for m in things(sid): if m.node.global_position.distance_to(me) < 340.0: _toll(m)
			"wildhunt":
				if slot == 2:
					var near := foes(me, 620.0)
					near.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.health.max_health > b.health.max_health)
					_prey = near[0] if not near.is_empty() else null
			"tempest": if slot == 1 and has(sid, 3): _recall()
			"phoenix": if slot == 1 and has(sid, 3): _settle()
			"star":
				_carry(2.0 if slot == 3 or player.legend.in_form() else 1.0, num(sid, "cap"))
				if slot == 0 and has(sid, 3) and have >= num(sid, "cap"): _hurl()
			"storms": if slot == 1 and has(sid, 2): _storm(player.global_position)
			"faces":
				if slot == 2: _seven = 8.0
				if has(sid, 2):
					for a in helpers("double"): blast(sid, (a as Node2D).global_position, 110.0, num(sid, "mult"))
			"names":
				if slot == 2 and has(sid, 2):
					pull(me, num(sid, "pull"))
					later(0.45, func() -> void: for e in foes(player.global_position, 210.0): mark(sid, e, int(N[sid].write)))
				elif slot == 3 and has(sid, 3): later(0.7, func() -> void: for e in marked(): _read(e))
			"jade": if slot == 1: later(0.36, _reap)
			"brood":
				if slot == 2 and has(sid, 2):
					for e in foes(me, num(sid, "r")):
						e.chill_t = maxf(e.chill_t, 5.0)
						Fx.ring(player.get_parent(), e.global_position, 30.0, col(sid), 0.4)
			"moon": if slot == 1 and has(sid, 2) and have >= num(sid, "cap"): later(0.38, _moonfall)

## Tempest: every arrow still in them comes back to the string, through whoever stands between.
func _recall() -> void:
	var me := player.global_position
	for e in marked():
		var n := take(e)
		strike("tempest", e, num("tempest", "mult") * n)
		line("tempest", e.global_position, me, num("tempest", "mult") * minf(n, 4.0) * 0.4, 18.0)

func _settle() -> void:
	for e in marked():
		var n := take(e)
		var at: Vector2 = e.global_position
		later(rng.randf() * 0.25, func() -> void: blast("phoenix", at, num("phoenix", "r"), num("phoenix", "mult") * n, {"sway": "burn"}))

func _hurl() -> void:
	var all := foes(player.global_position, 640.0)
	if all.is_empty(): return
	have = 0.0
	for i in int(N.star.cap):
		var e: Enemy = all[i % all.size()]
		later(0.08 * i, func() -> void:
			if not is_instance_valid(e): return
			var at := e.global_position
			var sp := Fx.solid(player.get_parent())
			if sp: sp.beam(player.global_position, 90.0, at, 20.0, 9.0, col("star"), 0.3)
			blast("star", at, num("star", "r"), num("star", "mult")))

## Jade: every tooth sown in them is pulled at once. What the poison would have done, now, and more.
func _reap() -> void:
	var got := 0
	for e in foes(player.global_position, num("jade", "r")):
		var n := take(e)
		if n == 0: continue
		got += 1
		var sp := Fx.solid(player.get_parent())
		if sp: sp.spikes(e.global_position, 26.0, 4, 60.0, col("jade"), 0.6)
		strike("jade", e, num("jade", "mult") * n * (1.0 if has("jade", 3) else 0.35), {"heavy": true})
	if has("jade", 2): player.health.heal(player.health.max_health * minf(num("jade", "heal") * got, 0.1))

func _moonfall() -> void:
	have = num("moon", "cap") if has("moon", 3) and player.legend.in_form() else 0.0
	var all := foes(player.global_position, num("moon", "r"))
	if all.is_empty(): return
	for i in int(N.moon.n):
		var e: Enemy = all[i % all.size()]
		later(0.09 * i, func() -> void:
			if not is_instance_valid(e): return
			Fx.claw(player.get_parent(), e.global_position, Vector2.from_angle(rng.randf() * TAU), 130.0, col("moon"), 1.0 if i % 2 == 0 else -1.0)
			blast("moon", e.global_position, 85.0, num("moon", "mult") * (1.0 if has("moon", 3) else 0.4), {"heavy": true}))

# --- time ----------------------------------------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	if tiers.is_empty() or player.health.is_dead(): return
	if player.get_parent() != _room:      # another floor: nothing comes along but what he carries
		_room = player.get_parent()
		made.clear()
		on_foe.clear()
		_known.clear()
		_prey = null
	_rest = maxf(_rest - delta, 0.0)
	_seven = maxf(_seven - delta, 0.0)
	_tick -= delta
	if has("cyber", 3):
		_still += delta
		if _still > (N.cyber.wait as float): _still = -1e9; _sheathe()
	var beat := _tick <= 0.0
	if beat:
		_tick = 0.4
		for k in on_foe.keys(): if not is_instance_valid(on_foe[k][0]) or (on_foe[k][0] as Enemy).health.is_dead(): on_foe.erase(k)
		var sp := Fx.solid(player.get_parent())
		if sp and not _halo and (has("holy") or has("star") or has("moon")):      # what he carries circles him
			_halo = true
			var sid: String = tiers.keys().filter(func(x: String) -> bool: return x in ["holy", "star", "moon"])[0]
			Auras.pips(player, sp, int(N[sid].cap), col(sid), 58.0, 70.0, 2.6, func() -> int:
				if has(sid): return int(have)
				_halo = false
				return -1, sid == "holy", [], 1.7)
		if has("faces"):
			var want := int(N.faces.many if has("faces", 3) else N.faces.few)
			if helpers("double").size() < want: player.set_fx.call_ally("skill", "double", 20.0)
		if has("holy") and have >= 1.0: player.skills.area(player.global_position, 95.0, _s("holy", num("holy", "mult") * minf(have, 12.0) * 0.4))
		if has("eye", 3): _net()
		if has("storms", 3):
			var all := things("storms")
			for i in all.size() - 1: line("storms", all[i].node.global_position, all[i + 1].node.global_position, num("storms", "line"))
		if has("brood", 3):
			var kids := helpers("spider")
			if kids.size() >= int(N.brood.nest):
				for a in kids:
					Fx.burst(player.get_parent(), (a as Node2D).global_position, col("brood"), 10, 40.0)
					(a as Ally).life = 0.01
				player.set_fx.call_ally("skill", "loom_mother", num("brood", "dur"))
				_say("THE LOOM MOTHER", "brood")
		if has("waste") and player.skills.whirling():
			for e in foes(player.global_position, 260.0): if not e is Boss: e.knockback((player.global_position - e.global_position).normalized() * 150.0)
	for m in made.duplicate():
		m.t = (m.t as float) - delta
		if m.t <= 0.0 or not is_instance_valid(m.node):
			if is_instance_valid(m.node): (m.node as Node).queue_free()
			made.erase(m)
			continue
		m.tick = (m.tick as float) - delta
		if m.tick > 0.0 and m.kind != "waste": continue
		var at: Vector2 = m.node.global_position
		match m.kind as String:
			"storms":
				m.tick = 0.5
				var under := foes(at, 170.0)
				if not under.is_empty():
					var e: Enemy = under[rng.randi() % under.size()]
					var sp := Fx.solid(player.get_parent())
					if sp: sp.shaft(e.global_position, col("storms"))
					player.skills.area(e.global_position, num("storms", "r"), _s("storms", num("storms", "mult")))
			"waste":      # it hunts them
				var all := foes(at, 520.0)
				if not all.is_empty():
					all.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
					(m.node as Node2D).global_position = at.move_toward((all[0] as Enemy).global_position, 190.0 * delta)
				if m.tick <= 0.0:
					m.tick = 0.3
					player.skills.area(at, num("waste", "r"), _s("waste", num("waste", "mult") * 0.5, {"sway": "burn"}))
			"metal":
				m.tick = 0.5
				m.n += 1
				var last: bool = m.n >= int(N.metal.beats)
				var there := foes(at, num("metal", "r"))
				var mult: float = num("metal", "mult") * (1.0 + (N.metal.rise as float) * m.n)
				if last and has("metal", 3): mult = num("metal", "end") + num("metal", "each") * there.size()
				Fx.ring(player.get_parent(), at, num("metal", "r"), col("metal") if m.n % 2 == 0 else Color(1.0, 0.8, 0.3), 0.4)
				player.skills.area(at, num("metal", "r"), _s("metal", mult, {"sway": "stun" if last else "", "heavy": last}))
				if last:
					blast("metal", at, num("metal", "r"), 0.01)
					m.t = 0.0
	_ends()

## Watchers strung together: light runs between them, and what stands inside three of them is seen.
func _net() -> void:
	var at: Array = player.get_parent().get_children().filter(func(n: Node) -> bool: return n is SkillField and (n as SkillField).s.shape == "sentry" and not n.is_queued_for_deletion()).map(func(n: Node2D) -> Vector2: return n.global_position)
	at.append(player.global_position)
	for i in at.size():
		if at.size() > 2 or i == 0: line("eye", at[i], at[(i + 1) % at.size()], num("eye", "mult"))
	if at.size() >= 3 and _rest <= 0.0:
		_rest = 1.0
		for e in foes(player.global_position, 700.0):
			if Geometry2D.is_point_in_polygon(e.global_position, PackedVector2Array(at)):
				var sp := Fx.solid(player.get_parent())
				if sp: sp.pillar(e.global_position, 26.0, col("eye"), 0.5)
				strike("eye", e, num("eye", "column"))

## Demon: a helper whose time is up does not simply go.
var _known: Array = []
func _ends() -> void:
	if not has("demon", 3): return
	for a in _known:
		if not is_instance_valid(a[0]): blast("demon", a[1], num("demon", "r"), num("demon", "end"))
	_known = helpers().map(func(a: Ally) -> Array: return [a, a.global_position])

## For the HUD: [what it is called, its colour, how full, whether it can be let go].
func clocks() -> Array:
	var out: Array = []
	for sid in tiers:
		if not WORD.has(sid): continue
		var n := have
		var cap := float(N[sid].get("cap", N[sid].get("most", N[sid].get("many", N[sid].get("nest", N[sid].get("beats", 1))))))
		match sid:
			"cyber", "dragon", "tempest", "phoenix", "verdict", "names", "jade":
				n = 0.0
				if sid == "verdict": cap = 4.0
				for r in on_foe.values(): n = maxf(n, float(r[2]))
			"bell", "storms": n = things(sid).size()
			"metal": n = things(sid)[0].n if not things(sid).is_empty() else 0.0
			"faces": n = helpers("double").size()
			"brood": n = helpers("spider").size()
		out.append([WORD[sid] if sid in ["berserker", "waste"] else "%s %d" % [WORD[sid], int(n)], col(sid), clampf(n / cap, 0.0, 1.0), n >= cap])
	return out

# --- the words -----------------------------------------------------------------------------------------------------
static func _p(sid: String, key: String, k: float = 1.0) -> String:
	return GemData.num(num(sid, key) * k * 100.0) + "%"

static func text(sid: String, tier: int) -> String:
	var n: Dictionary = N[sid]
	match "%s%d" % [sid, tier]:
		"berserker1": return "Blood Debt: every plain blow spills %s of your life, and all blood you lose is owed to you. Wrath of the Oathbreaker calls the debt in: spikes of it break out under every foe around you (up to %s damage) and a part flows back to you" % [_p(sid, "cost"), _p(sid, "mult")]
		"berserker3": return "Crimson Rush calls the Blood Debt in as well"
		"cyber1": return "Every foe Crimson Rush passes through is marked, up to %d times" % n.cap
		"cyber3": return "Stop rushing for %s s and the blade is sheathed: every mark opens at once (%s damage each), and Crimson Rush is ready again" % [n.wait, _p(sid, "mult")]
		"waste1": return "Reaping Circle drags foes into itself, and every cut feeds the Red Storm"
		"waste3": return "When the Red Storm is full it breaks loose: a red whirlwind that hunts foes down for %d s (%s damage a second, %d at most)" % [int(n.dur), _p(sid, "mult", 1.67), n.most]
		"holy1": return "The bones of the slain circle you, %d at most, and cut what comes near. Grave Bloom raises three more" % n.cap
		"holy3": return "Skewering Line takes %d of the bones with it, each a spear of its own (%s damage)" % [n.fling, _p(sid, "spear")]
		"dragon1": return "Plain blows leave an ember in a foe, Vaulting Thrust two (%d at most)" % n.cap
		"dragon3": return "At %d embers a foe erupts (%s damage around it) and throws %d embers into each foe beside it: a crowd burns down like a fuse" % [n.cap, _p(sid, "mult"), n.spread]
		"demon2": return "Vaulting Thrust takes every helper with you; each lands with a blow of its own (%s damage)" % _p(sid, "mult")
		"demon3": return "A helper that falls or whose time is up bursts (%s damage)" % _p(sid, "end")
		"metal1": return "The Deep Pull raises a stage: %d beats, half a second apart, each louder than the last (from %s damage)" % [n.beats, _p(sid, "mult")]
		"metal3": return "The last beat is the finale: %s damage, and %s more for every foe on the stage. Falling Star on the stage plays it at once" % [_p(sid, "end"), _p(sid, "each")]
		"revenant2": return "The Deep Pull: every helper strikes the ground where it stands (%s damage, stunning)" % _p(sid, "mult")
		"revenant3": return "Circling Bells ring out from every helper too (%s damage)" % _p(sid, "mult")
		"bell1": return "Falling Star leaves a great bell hanging where you land (%d at most). Circling Bells thrown near a bell make it toll (%s damage around it)" % [n.most, _p(sid, "mult", 0.5)]
		"bell3": return "The bells toll twice as hard, and louder every time. The %dth toll brings the bell down: %s damage" % [n.tolls, _p(sid, "end")]
		"wildhunt1": return "Setting down the Watcher names the strongest foe near you the Prey"
		"wildhunt3": return "When Splinter Volley strikes the Prey the whole pack falls on it (%s damage each). Each Prey brought down makes the pack %s stronger, %d times" % [_p(sid, "mult"), GemData.num((n.each as float) * 100.0) + "%", n.cap]
		"tempest1": return "Your arrows stay in the foes they strike, up to %d in each" % n.cap
		"tempest3": return "Vault and Loose calls them all back: each tears free (%s damage) and flies home through whoever stands between" % _p(sid, "mult")
		"eye3": return "Light runs between your Watchers and you, burning what crosses it (%s damage). Whoever stands inside three of you is Seen: %s damage every second" % [_p(sid, "mult"), _p(sid, "column")]
		"phoenix1": return "Every hit is a debt written on the foe, up to %d" % n.cap
		"phoenix3": return "Smoke Step settles all accounts: each foe goes up in fire (%s damage for every debt)" % _p(sid, "mult")
		"verdict1": return "Fire, frost, storm and shadow each leave a brand. The second brand on a foe hurts it (%s damage)" % _p(sid, "half")
		"verdict3": return "A foe with all four brands is sentenced: %s damage to it and all around it" % _p(sid, "mult")
		"star1": return "Every ability hangs a star about you, two in your twelve seconds after Falling Sun (%d at most)" % n.cap
		"star3": return "With %d stars, Dead Man's Ricochet hurls them all, one foe after another (%s damage each)" % [n.cap, _p(sid, "mult")]
		"storms1": return "Every dash leaves a storm standing for %d s that strikes what is under it (%s damage)" % [int(n.dur), _p(sid, "mult")]
		"storms2": return "Shadow Step leaves one too"
		"storms3": return "Lightning runs from storm to storm (%s damage). The %dth storm closes the ring: all of them break at once (%s damage)" % [_p(sid, "line"), n.cap, _p(sid, "mult", 5.0)]
		"faces1": return "%d of your faces always fight beside you" % n.few
		"faces2": return "Whenever you use an ability, every face strikes too (%s damage around it)" % _p(sid, "mult")
		"faces3": return "%d faces. For 8 s after a Smoke Bomb each of them repeats your every plain blow (%s damage)" % [n.many, _p(sid, "mult", 0.25)]
		"names1": return "Every plain blow writes a name on the foe, %d at most" % n.cap
		"names2": return "The smoke of your bomb draws foes in from far around and writes %d names on each" % n.write
		"names3": return "Seven Unspoken Names reads them all: every name on every foe bursts, one after another (%s damage around it). Fan of Knives reads a foe that bears all seven" % _p(sid, "mult")
		"jade1": return "Plain blows and Rending Gale sow a poisoned tooth in a foe, %d at most. Savage Leap reaps them (%s damage for each)" % [n.cap, _p(sid, "mult", 0.35)]
		"jade2": return "Every foe reaped heals %s of your life" % _p(sid, "heal")
		"jade3": return "The harvest deals %s damage for each tooth, and a foe that dies with teeth in it sows %d in each foe beside it" % [_p(sid, "mult"), n.seed]
		"brood2": return "Locust Crown webs every foe around you for 5 s. Half of those who die webbed hatch a spider"
		"brood3": return "When %d spiders walk with you they weave themselves into the Loom Mother: she hunts for %d s" % [n.nest, int(n.dur)]
		"moon1": return "Every plain blow fills the moon; it is full at %d" % n.cap
		"moon2": return "Savage Leap under a full moon becomes Moonfall: %d great claws fall on the foes around you (%s damage each)" % [n.n, _p(sid, "mult", 0.4)]
		"moon3": return "Moonfall deals %s damage a claw, and the moon stays full for 12 s after The Great Hunt" % _p(sid, "mult")
	return ""
