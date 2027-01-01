class_name LegendFx
extends Node2D
## Runs what the worn legendaries and set tiers do (LegendData), child of the Player. Listens to blows, kills, casts and the
## rest; what it sets off is a "proc" and sets nothing further off.

var player: Player
var powers: Dictionary = {}        ## name -> power (LegendData.worn)
var rng := RandomNumberGenerator.new()
var _count: Dictionary = {}        ## name -> times it was asked (every nth), or its place in a cycle
var _rest: Dictionary = {}         ## name -> when it may go off again
var _buffs: Dictionary = {}        ## name -> [stacks, until]
var _every: Dictionary = {}        ## name -> seconds to its next tick
var _t: float = 0.0
var _hurt_at: float = -99.0
var _r_at: float = -99.0
var _look: float = 0.0
var _near: int = 0                 ## awake foes close by, counted a few times a second
var _burning: int = 0
var _foe: Node2D = null            ## the nearest of them
const GREAT_S := 12.0
const NEAR := 190.0             ## what is within arm's reach
const CHAIN := 260.0            ## and what within the battle mage's, whose arm goes on in a chain
var drain: float = 0.0          ## the share of his damage that heals him, and how much of his life a second at most (WeaponController)
var drain_most: float = 0.0
var _stacks: Dictionary = {}       ## stack id (LegendData.STACKS) -> [how many, until, {what: until} where each thing counts once]
var _stay: Dictionary = {}         ## stack id -> how long it stays, if something makes it stay longer
var _lifts: Array = []             ## the powers that make a spell stronger for each of something
var blast: Dictionary = {"mult": 1.0, "r": 1.0, "pass_on": 0}      ## how the marks burst (SkillRunner._burst)
var blows: float = 1.0             ## how much harder his plain blows strike
var voiced: bool = false           ## and what he wears for his spells counts for them too
var blade: bool = false            ## he fights hand to hand with magic (WeaponController)
var _stars: Node3D = null
var _swirl: SkillField = null      ## the tornado he stands in
var _wheel: Dictionary = {}        ## the Mantle of Empedocles' power while he wears it
var _was: String = ""              ## the element it last stood at

func _ready() -> void:
	rng.randomize()
	var w := player.weapons
	w.hit_landed.connect(_on_hit)
	w.killed.connect(_on_killed)
	player.hurt_taken.connect(func(_a: float) -> void:
		_hurt_at = _t
		fire("hurt", null))
	player.drank.connect(func() -> void: fire("potion", null))
	player.dashed.connect(func() -> void: fire("dash", null))
	player.orb_taken.connect(func() -> void: fire("orb", null))
	player.skills.cast_done.connect(_on_cast)
	w.hit_landed.connect(func(_who: Node2D, _a: float, _c: bool) -> void:      # what is fed by striking stays as long as he strikes
		for id in _stacks:
			if LegendData.STACKS[id].get("fed", false): _stacks[id][1] = _t + (_stacks[id][3] as float))
	player.health.saver = _refuse_death

## Everything now worn. What was counted for things still worn goes on; what came off is taken back.
func wear(now: Dictionary) -> void:
	for k in powers:
		if not now.has(k):
			_buffs.erase(k)
			player.mods.set_layer("legend_" + k, {})
	powers = now
	var tunes: Array = []
	_wheel = {}
	_stay = {}
	_lifts = []
	blows = 1.0
	voiced = false
	drain = 0.0
	drain_most = 0.0
	blast = {"mult": 1.0, "r": 1.0, "pass_on": 0}
	var hand := powers.values().any(func(p: Dictionary) -> bool: return p.has("blade"))
	if hand != blade:
		blade = hand
		player.weapons._ready_arm()
	if is_instance_valid(_swirl) and not powers.values().any(func(p: Dictionary) -> bool: return p.has("swirl")): _swirl.queue_free()
	for id in _stacks.keys(): if not powers.values().any(func(p: Dictionary) -> bool: return p.get("stack", "") == id): _stacks.erase(id)
	for k in powers:
		var p: Dictionary = powers[k]
		if p.has("keep"): _stay[p.keep] = maxf(_stay.get(p.keep, 0.0) as float, p.stay as float)
		if p.has("lift"): _lifts.append(p)
		if p.has("blows"): blows *= p.blows as float
		if p.get("voiced", false): voiced = true
		if p.has("drain"):
			drain += p.drain as float
			drain_most += p.most as float
		if p.has("blast"):
			blast.mult = (blast.mult as float) * (p.blast as float)
			blast.r = (blast.r as float) * (p.get("r", 1.0) as float)
			blast.pass_on = int(blast.pass_on) + int(p.get("pass_on", 0))
		if p.has("wheel"):
			_wheel = p
		if p.has("tune"):
			tunes.append(p.tune)
		if p.has("mods") and not p.has("while"):
			player.mods.set_layer("legend_" + k, p.mods as Dictionary)
	player.skills.tunes = tunes
	player.skills.close = powers.values().any(func(p: Dictionary) -> bool: return p.has("close"))
	player.skills.refresh()

func clear() -> void:
	for k in powers:
		if not (powers[k].has("mods") and not powers[k].has("while")):
			player.mods.set_layer("legend_" + k, {})
	_buffs.clear()
	_stacks.clear()
	_count.clear()
	_rest.clear()
	_every.clear()
	_hurt_at = -99.0
	_r_at = -99.0

## The element of the hour ("" without the mantle), and how much more a blow of element el deals now.
func hour() -> String:
	if _wheel.is_empty(): return ""
	var them := SkillsData.elements(player.weapons.cls)
	return them[int(_t / (_wheel.every as float)) % them.size()]

func swell(el: String) -> float:
	if player.weapons.cls == "mage": el = SkillsData.KIN.get(el, el)
	return (1.0 + (_wheel.wheel as float) if el != "" and el == hour() else 1.0) * (1.0 + player.mods.total("el_" + el))      # el_: the magic circle he stands in

# --- stacks --------------------------------------------------------------------------------------------------------
func stack(id: String) -> int:
	return _stacks[id][0] if _stacks.has(id) else 0

## One more of it (what: the thing that counts once, where each does), and it stays from now. Full: what waits for that goes off, and they are gone.
func _add_stack(p: Dictionary, what: Array = []) -> void:
	var id: String = p.stack
	var stay := maxf(p.stay as float, _stay.get(id, 0.0) as float)
	var most: int = p.max
	if not _stacks.has(id): _stacks[id] = [0, 0.0, {}, stay]
	var st: Array = _stacks[id]
	st[1] = _t + stay
	st[3] = stay
	if what.is_empty(): st[0] = mini(int(st[0]) + 1, most)
	else:
		for w in what: st[2][w] = _t + stay
		st[0] = mini((st[2] as Dictionary).size(), most)
	if int(st[0]) < most: return
	var waits := powers.keys().filter(func(k: String) -> bool: return powers[k].get("full", "") == id)
	if waits.is_empty(): return
	_stacks.erase(id)
	for k in waits: _try(k, powers[k] as Dictionary, null, {})

## How many there are now of what a power counts.
func count(per: String) -> float:
	if per.begins_with("stack:"): return stack(per.substr(6))
	match per:
		"ally": return player.helpers.allies.size()
		"sentry": return player.skills.sentries()
		"burning": return _burning
		"near": return _near
		"fuel": return player.weapons.power
	return 0.0

## How much harder this spell strikes for all he has of it now.
func lift(s: Dictionary) -> float:
	var more := 0.0
	for p in _lifts:
		if (p.lift as Array).any(func(who: String) -> bool: return SkillsData.meant(who, s)): more += minf(count(p.per as String), p.cap as float) * (p.each as float)
	return 1.0 + more

## What he has saved up goes into this one cast.
func spend(s: Dictionary) -> float:
	var much := 1.0
	for k in powers:
		var p: Dictionary = powers[k]
		if p.has("spend") and SkillsData.meant(p.of as String, s) and stack(p.spend as String) > 0:
			much *= 1.0 + (p.each as float) * stack(p.spend as String)
			Fx.popup(player.get_parent(), player.global_position + Vector2(0, -110), "x%d" % roundi(much), LegendData.STACKS[p.spend].col as Color, true)
			_stacks.erase(p.spend)
	return much

## The druid has another shape: he was the one, he is the other.
func turned(was: String, now: String) -> void:
	_shapes = [was if was != "" else "man", now if now != "" else "man"]
	fire("change", null)
var _shapes: Array = []

## What the HUD shows of powers that keep time: [name, colour, how far along 0-1, whether it is upon him], and of stacks also [picture, how many].
func clocks() -> Array:
	var out: Array = player.skills.standing()
	var others := {}      # who came by an item or a set: kind -> whose picture
	for k: String in powers:
		if powers[k].has("ally"): others[powers[k].ally[0]] = k.get_slice("/", 0) if k.contains("/") and not k.contains(":") else RelicsData.pieces(k.get_slice(":", 0))[0]
	for kind in others:
		var n: int = player.helpers.of_kind(kind as String)
		if n > 0: out.append([HelpersData.ALLIES[kind].name, HelpersData.ALLIES[kind].color, 1.0, true, others[kind], str(n)])
	for id in _stacks:
		var row: Dictionary = LegendData.STACKS[id]
		if stack(id) > 0: out.append([row.name, row.col, clampf(((_stacks[id][1] as float) - _t) / (_stacks[id][3] as float), 0.0, 1.0), true, row.icon, str(stack(id))])
	for a in player.helpers.allies:
		if is_instance_valid(a) and a.def.has("gift"): out.append([a.def.gift_name, a.def.color, 1.0 - clampf(a._gift_t / a.gift_every(), 0.0, 1.0), a._gift_t <= 0.0])
	for k in powers:
		var much: float = powers[k].get("now", 0.0)
		if powers[k].has("dream"): out.append(["DREAM" if much > 0.0 else "NO DREAM: A SET BONUS IS ACTIVE", Color(0.7, 0.6, 1.0), 1.0, much > 0.0, "a_morpheus", "+%d%%" % roundi(much * 100.0) if much > 0.0 else ""])
	if not _wheel.is_empty():
		var every: float = _wheel.every
		out.append([hour().to_upper(), SkillsData.EL_COL[hour()], 1.0 - fmod(_t, every) / every, true])
	for k in powers:
		var p: Dictionary = powers[k]
		if p.has("shout"):
			var on: bool = _buffs.has(k)
			out.append([p.shout, Color(0.78, 0.35, 1.0), clampf(((_buffs[k][1] as float) - _t) / (p.dur as float) if on else 1.0 - (_every.get(k, 0.0) as float) / (p.every as float), 0.0, 1.0), on])
	for k in player.boons.blessed: out.append([Boons.BLESSINGS[k].word, Boons.BLESSINGS[k].col, 1.0, true, Boons.BLESSINGS[k].icon, "%+d%%" % roundi((player.boons.worth(k) - 1.0) * 100.0)])
	var sk := player.skills
	if sk._beast_hold > 0.0 and not sk._cries.values().any(func(q: Array) -> bool: return q[0].has("turns")): out.append([(ClassData.FORMS[sk.form].name as String).to_upper(), ClassData.FORMS[sk.form].color, sk._beast_hold / 12.0, true])
	return out

func in_great() -> bool:
	return _t - _r_at < GREAT_S

## Is it one of his four, or the dash of his class?
func _has(spell: String) -> bool:
	return player.skills.bar.has(spell) or SkillsData.DASH.get(player.weapons.cls, "") == spell

func holds(cond: String) -> bool:
	var h := player.health
	match cond:
		"moving": return player.velocity.length() > 60.0
		"still": return player.velocity.length() < 20.0
		"hurt": return h.current < h.max_health * 0.4
		"whole": return h.current > h.max_health * 0.85
		"knife": return player.weapons.weapon_id in ["daggers", "knife"]
		"ground": return player.mods.layer("shelter") == player.skills.made("hallowed_ground").get("shelter", {}) and player.mods.layer("shelter") != {}
		"crowd": return _near >= 4
		"heavy": return stack("wrath") >= 10
		"rich": return player.weapons.power >= 75.0
		"unhurt": return _t - _hurt_at > 4.0
		"great": return in_great()
		"beast": return player.skills.form != ""
		"man": return player.skills.form == ""
		"caster": return player.skills.form in ["", "stag"]
		"bear", "wolf", "stag": return player.skills.form == cond
		"boss":
			var rm := player.get_parent() as Room
			return rm != null and rm.boss != null and is_instance_valid(rm.boss)
	return false

func _on_hit(t: Node2D, _amount: float, crit: bool) -> void:
	fire("hit", t)
	if crit:
		fire("crit", t)

func _on_killed(t: Node2D, _src: String) -> void:
	fire("kill", t)
	if t is Enemy and (t as Enemy).elite:
		fire("elite", t)

func _on_cast(s: Dictionary) -> void:
	if s.tag == "great":
		_r_at = _t
	fire("cast", null, s)

func fire(what: String, t: Node2D, s: Dictionary = {}) -> void:
	for k in powers.keys():
		var p: Dictionary = powers.get(k, {})
		if p.get("on", "") == what:
			_try(k, p, t, s)

func _try(k: String, p: Dictionary, t: Node2D, s: Dictionary) -> void:
	var w := player.weapons
	if p.has("of") and not SkillsData.meant(p.of as String, s):
		return
	if p.has("by") and (w.source != "" if p.by == "plain" else not SkillsData.meant(p.by as String, player.skills.made(w.source))):
		return
	if p.has("need") and not holds(p.need as String):
		return
	if p.has("uses") and stack(p.uses as String) < 1:
		return
	if _t < (_rest.get(k, -1.0) as float):
		return
	var on_hit: bool = p.on in ["hit", "crit"]
	if p.has("n"):
		_count[k] = (_count.get(k, 0.0) as float) + (w.coef if on_hit else 1.0)
		if (_count[k] as float) < float(p.n):
			return
		_count[k] = 0.0
	if p.has("chance") and rng.randf() >= (p.chance as float) * (w.coef if on_hit else 1.0):
		return
	if p.has("icd"):
		_rest[k] = _t + (p.icd as float)
	_do(k, p, t, s)

func _do(k: String, p: Dictionary, t: Node2D, s: Dictionary) -> void:
	var me := player.global_position
	var at := me
	if p.get("at", "foe") == "foe":
		if t != null and is_instance_valid(t):
			at = t.global_position
		elif _foe != null and is_instance_valid(_foe):
			at = _foe.global_position
	var d := (at - me).normalized() if at.distance_to(me) > 4.0 else player.facing
	if p.has("uses"):
		_stacks[p.uses][0] = stack(p.uses as String) - 1
		if stack(p.uses as String) < 1: _stacks.erase(p.uses)
		at = me      # they are his: it is about him that they whirl
	if p.has("cast"):
		_cast(p.cast as String, p.mult as float, at, d)
	if p.has("cycle"):
		var i: int = _count.get(k, 0)
		_count[k] = i + 1
		_cast(p.cycle[i % (p.cycle as Array).size()] as String, p.mult as float, at, d)
	if p.has("stack"):
		var of: String = LegendData.STACKS[p.stack].get("of", "")
		_add_stack(p, [] if of == "" else _shapes if of == "shape" else [s.get("id", "")] if of == "spell" else [s.get("el", "")] if s.get("el", "") != "" else [])
	if p.has("next"): player.skills._next = maxf(player.skills._next, p.next as float)
	if p.has("refund"): player.weapons.power = minf(player.weapons.power + player.skills.paid * (p.refund as float), WeaponController.POWER_MAX)
	if p.has("pop"): player.skills.pop(t)
	if p.has("play"):
		player.skills.free_cast(p.play as String, p.mult as float)
	if p.has("mimic"):
		player.skills.mimic(s, p.mimic as String, p.mult as float)
	if p.has("sway") and t != null and is_instance_valid(t):
		player.skills.sway(t, p)
	if p.has("buff"):
		var b: Array = _buffs.get(k, [0, 0.0])
		_buffs[k] = [mini(int(b[0]) + 1, int(p.get("max", 1))), _t + (p.dur as float)]
		_lend(k, p.buff as Dictionary, _buffs[k][0])
	if p.has("shout"):
		Fx.ring(player.get_parent(), me, 150.0, Color(0.78, 0.35, 1.0), 0.5)
		Fx.popup(player.get_parent(), me + Vector2(0, -110), p.shout as String, Color(0.86, 0.5, 1.0), true)
	if p.has("ward"):
		player.health.ward = maxf(player.health.ward, player.health.max_health * (p.ward as float))
		Fx.ring(player.get_parent(), me, 60.0, Color(1.0, 0.86, 0.45), 0.35)
	if p.has("heal"):
		var much := player.health.max_health * (p.heal as float)
		if p.get("on", "") in ["hit", "kill"]: player.health.win(much * (player.weapons.coef if p.on == "hit" else 1.0))
		else: player.health.heal(much)
	if p.has("power"):
		player.weapons.power = minf(player.weapons.power + (p.power as float), WeaponController.POWER_MAX)
	if p.has("cool"):
		player.skills.cool(p.cool[0] as String, (p.cool[1] as float) * (player.weapons.coef if p.get("on", "") == "hit" else 1.0), SkillsData.DASH.get(player.weapons.cls, "") as String if p.get("on", "") == "dash" else "")
	if p.has("ally"):
		player.helpers.call_ally(p.ally[0] as String, p.ally[1] as float)
	if p.get("recast", false):
		player.skills.again(s.get("id", "") as String)

func _cast(what: String, mult: float, at: Vector2, d: Vector2) -> void:
	var s: Dictionary = (LegendData.PROCS[what] as Dictionary).duplicate()
	s["mult"] = mult
	s["id"] = "proc_" + what
	if s.shape in ["field", "orbit"]:
		s["coef"] = 0.1
	player.skills.proc(s, at, d)

func _lend(k: String, m: Dictionary, times: float) -> void:
	var out: Dictionary = {}
	if times > 0.0:
		for st in m:
			out[st] = (m[st] as float) * times
	if player.mods.layer("legend_" + k) != out:
		player.mods.set_layer("legend_" + k, out)
		if m.has("max_health"):
			player.apply_mods()

## More damage to a foe in some state (WeaponController._hit).
func against(t: Node2D) -> float:
	var m := 1.0
	var e := t as Enemy
	if e == null:
		return m
	for k in powers:
		var p: Dictionary = powers[k]
		if p.has("vs") and is_so(e, p.vs as String):
			m += p.more as float
	return m

func is_so(e: Enemy, state: String) -> bool:
	match state:
		"burning": return e.is_burning()
		"poisoned": return e.is_poisoned()
		"held": return e.chill_t > 0.0 or e.stun_t > 0.0
		"whole": return e.health.current >= e.health.max_health
		"dying": return e.health.current < e.health.max_health * 0.3
		"elite": return e.elite or e is Boss
		"doomed": return e.status.has("doom")
		"near": return e.global_position.distance_to(player.global_position) < (CHAIN if player.skills.close else NEAR) + e.hit_radius
		"marked": return e.status.has("brand_burst")
		"far": return e.global_position.distance_to(player.global_position) > 300.0
	return false

## Health asks before he dies. True: he does not.
func _refuse_death() -> bool:
	if player.skills.refuse_death(): return true
	for k in powers:
		var p: Dictionary = powers[k]
		if p.has("save") and _t >= (_rest.get(k, -1.0) as float):
			_rest[k] = _t + (p.cd as float)
			player.health.current = player.health.max_health * (p.save as float)
			player.health.grace(2.0)
			_cast("fire", 4.0, player.global_position, Vector2.RIGHT)
			Fx.popup(player.get_parent(), player.global_position + Vector2(0, -100), "NOT YET", Color(1.0, 0.7, 0.3), true)
			return true
	return false

func _physics_process(delta: float) -> void:
	_t += delta
	if player.health.is_dead() or powers.is_empty():
		return
	if hour() != _was:
		_was = hour()
		if _was != "":
			Fx.ring(player.get_parent(), player.global_position, 70.0, SkillsData.EL_COL[_was], 0.4)
	_look -= delta
	if _look <= 0.0:
		_look = 0.15
		_near = 0
		_burning = 0
		_foe = null
		var bd := 620.0
		for t in player.weapons._targets():
			var e := t as Enemy
			var far := t.global_position.distance_to(player.global_position)
			if e != null and (e.asleep or e.health.is_dead()):
				continue
			if far < 230.0: _near += 1
			if e != null and e.is_burning() and far < 500.0: _burning += 1
			if far < bd:
				bd = far
				_foe = t
	for k in powers:
		var p: Dictionary = powers[k]
		if p.has("while"):
			var n := 1.0 if (_has(p.spell as String) if p["while"] == "have" else p["while"] != "per" and holds(p["while"] as String)) else 0.0
			if p["while"] == "per": n = minf(count(p.per as String), p.cap as float)
			_lend(k, p.mods as Dictionary, n)
		elif p.get("on", "") == "tick" and _foe != null and is_instance_valid(_foe):
			_every[k] = (_every.get(k, 0.0) as float) - delta
			if (_every[k] as float) <= 0.0:
				_every[k] = p.every as float
				_try(k, p, null, {})
	for id in _stacks.keys():
		var st: Array = _stacks[id]
		for w in st[2].keys():
			if _t <= (st[2][w] as float): continue
			st[2].erase(w)
			st[0] = (st[2] as Dictionary).size()
		if _t > (st[1] as float) or int(st[0]) <= 0: _stacks.erase(id)
	_storm()
	if stack("star") > 0 and not is_instance_valid(_stars) and Fx.solid(player.get_parent()) != null: _stars = Spells.now.stars(player, LegendData.STACKS.star.col, stack.bind("star"))
	for k in _buffs.keys():
		if _t > (_buffs[k][1] as float):
			_buffs.erase(k)
			if powers.has(k):
				_lend(k, powers[k].buff as Dictionary, 0.0)

## The tornado: as long as there are stacks it turns about him, each of them striking all around, twice a second.
func _storm() -> void:
	var w := {}
	for k in powers: if powers[k].has("swirl"): w = powers[k]
	var n := stack(w.swirl as String) if not w.is_empty() else 0
	var up: bool = is_instance_valid(_swirl) and not _swirl.is_queued_for_deletion() and _swirl.get_parent() == player.get_parent()
	if n <= 0:
		if up and _swirl._t < (_swirl.s.dur as float): _swirl.s["dur"] = _swirl._t      # it dies down
		_swirl = null
		return
	if not up:
		_swirl = SkillField.lay(player.get_parent(), player.skills, {"id": "proc_swirl", "proc": true, "his": true, "round": true, "shape": "field", "look": "tornado", "el": "storm", "r": 145.0, "tick": 0.5, "dur": 9999.0, "coef": 0.0,
			"mult": 0.0, "kb": 0.0, "col": LegendData.STACKS[w.swirl].col}, player.global_position)
	_swirl.s["mult"] = (w.each as float) * n
