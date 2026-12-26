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
	for k in powers:
		var p: Dictionary = powers[k]
		if p.has("wheel"):
			_wheel = p
		if p.has("tune"):
			tunes.append(p.tune)
		if p.has("mods") and not p.has("while"):
			player.mods.set_layer("legend_" + k, p.mods as Dictionary)
	player.skills.tunes = tunes
	player.skills.refresh()

func clear() -> void:
	for k in powers:
		if not (powers[k].has("mods") and not powers[k].has("while")):
			player.mods.set_layer("legend_" + k, {})
	_buffs.clear()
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

## What the HUD shows of powers that keep time: [name, colour, how far along 0-1, whether it is upon him].
func clocks() -> Array:
	var out: Array = []
	if not _wheel.is_empty():
		var every: float = _wheel.every
		out.append([hour().to_upper(), SkillsData.EL_COL[hour()], 1.0 - fmod(_t, every) / every, true])
	for k in powers:
		var p: Dictionary = powers[k]
		if p.has("shout"):
			var on: bool = _buffs.has(k)
			out.append([p.shout, Color(0.78, 0.35, 1.0), clampf(((_buffs[k][1] as float) - _t) / (p.dur as float) if on else 1.0 - (_every.get(k, 0.0) as float) / (p.every as float), 0.0, 1.0), on])
	var sk := player.skills
	if not sk._vow.is_empty(): out.append(["UNDYING", sk._vow.col, 1.0, true])
	if sk._beast_hold > 0.0: out.append([(ClassData.FORMS[sk.form].name as String).to_upper(), ClassData.FORMS[sk.form].color, sk._beast_hold / 12.0, true])
	return out

func in_great() -> bool:
	return _t - _r_at < GREAT_S

func holds(cond: String) -> bool:
	var h := player.health
	match cond:
		"moving": return player.velocity.length() > 60.0
		"still": return player.velocity.length() < 20.0
		"hurt": return h.current < h.max_health * 0.4
		"whole": return h.current > h.max_health * 0.85
		"crowd": return _near >= 4
		"rich": return player.weapons.power >= 75.0
		"unhurt": return _t - _hurt_at > 4.0
		"great": return in_great()
		"beast": return player.skills.form != ""
		"man": return player.skills.form == ""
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
	if p.has("cast"):
		_cast(p.cast as String, p.mult as float, at, d)
	if p.has("cycle"):
		var i: int = _count.get(k, 0)
		_count[k] = i + 1
		_cast(p.cycle[i % (p.cycle as Array).size()] as String, p.mult as float, at, d)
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
		player.health.heal(player.health.max_health * (p.heal as float) * (player.weapons.coef if p.get("on", "") == "hit" else 1.0))
	if p.has("power"):
		player.weapons.power = minf(player.weapons.power + (p.power as float), WeaponController.POWER_MAX)
	if p.has("cool"):
		player.skills.cool(p.cool[0] as String, (p.cool[1] as float) * (player.weapons.coef if p.get("on", "") == "hit" else 1.0))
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
			var n := 1.0 if p["while"] != "per" and holds(p["while"] as String) else 0.0
			if p["while"] == "per":
				n = minf({"ally": player.helpers.allies.size(), "sentry": player.skills.sentries(), "burning": _burning}[p.per], p.cap as float)
			_lend(k, p.mods as Dictionary, n)
		elif p.get("on", "") == "tick" and _foe != null and is_instance_valid(_foe):
			_every[k] = (_every.get(k, 0.0) as float) - delta
			if (_every[k] as float) <= 0.0:
				_every[k] = p.every as float
				_try(k, p, null, {})
	for k in _buffs.keys():
		if _t > (_buffs[k][1] as float):
			_buffs.erase(k)
			if powers.has(k):
				_lend(k, powers[k].buff as Dictionary, 0.0)
