class_name SetEffects
extends Node2D
## The nine set-equipment sets in play. Child of the Player (draws auras around him, grenades in the room).
## Which tier of a set is worn comes from the stat "mech_<set>" (1, 2 or 3), which RunState.refresh adds and removes
## with the pieces, so equipping or unequipping turns every mechanic here on and off by itself.
## Shared parts: one meter per set (SetMechanicsData.METERS), one ultimate at a time (F), summons (C) and pets as Ally
## bodies, and temporary stats (ultimates, Pack Bond, Tempest) added to and taken back from the player's one Modifiers.

var player: Player
var rng := RandomNumberGenerator.new()
var meter: Dictionary = {}          ## set id -> 0..100
var ult_set: String = ""            ## the ultimate running now ("" = none)
var ult_left: float = 0.0
var ult_cd: Dictionary = {}         ## set id -> seconds until it can be used again
var offerings: int = 0              ## Holy Corpse (6): Soul Offerings from executions
var impale: int = 0                 ## Holy Corpse: Sacred Impalement stacks on `_impale_t`
var allies: Array[Ally] = []
var _impale_t: Node2D = null
var _temp: Dictionary = {}          ## key ("ult", "bond", "storm") -> stats added to the player now
var _t: float = 0.0
var _combat_t: float = 99.0         ## seconds since the hero last hit or was hit
var _hurt_cd: float = 0.0           ## Rage from damage taken: at most once per half second
var _hits: int = 0                  ## attacks that landed, for every-Nth powers
var _heavies: int = 0
var _chain: int = 0                 ## Metalhead: hits in a row since he was last hurt
var _ext: float = 0.0               ## Metalhead (6): time added to the ultimate by kills
var _summon_cd: float = 0.0
var _pet_wait: Dictionary = {}      ## pet kind -> seconds until it returns
var _dashed: Dictionary = {}        ## foes passed through in the current dash (Overcharge)
var _heal_used: float = 0.0         ## set healing this second (capped)
var _heal_t: float = 0.0
var _trail: Array[Vector2] = []     ## Cyber Samurai afterimages
var aura: Node3D = null             ## his sigil and auras in 3D (Auras.hero), and what they were built for
var aura_key: String = ""
# Tempest Barrage
var storm_left: float = 0.0
var _storm_shot: float = 0.0
var _storm_n: int = 0
var _storm_k: float = 1.0
var _storm_sway: String = ""
var _storm_spin: float = 0.0
var _storm_foes: Dictionary = {}
var _storm_called: bool = false
var _grenade_t: float = 0.0
var _grenades: Array = []           ## [world pos, time left, kind]

func _ready() -> void:
	rng.randomize()
	z_index = 4
	player.weapons.hit_landed.connect(_on_hit)
	player.weapons.killed.connect(func(t: Node2D, _src: String) -> void: _on_kill(t))
	player.hurt_taken.connect(_on_hurt)   # enemy blows only: hazards neither build Rage nor break the Riff chain
	player.parried.connect(_on_parry)

func tier(sid: String) -> int:
	return int(player.mods.total("mech_" + sid))

func _m(stat: String) -> float:
	return player.mods.total(stat)

func _base() -> float:
	return (player.weapons.def.get("damage", 10.0) as float) * (1.0 + _m("damage")) * (1.0 + _m("might"))

## Sets worn with at least two pieces, in RelicsData order.
func active() -> Array[String]:
	var out: Array[String] = []
	for sid in SetMechanicsData.ULTS.keys() + ["tempest"]:
		if tier(sid) > 0:
			out.append(sid)
	return out

## The meter the HUD shows: the first worn set that has one.
func meter_set() -> String:
	for sid in active():
		if SetMechanicsData.METERS.has(sid):
			return sid
	return ""

func ult_ready(sid: String) -> bool:
	if ult_set != "" or (ult_cd.get(sid, 0.0) as float) > 0.0:
		return false
	if sid == "dragon" and tier(sid) >= 1:
		return (meter.get(sid, 0.0) as float) >= SetMechanicsData.METER_CAP
	if tier(sid) < 3 or not SetMechanicsData.ULTS.has(sid):
		return false
	var u: Dictionary = SetMechanicsData.ULTS[sid]
	if u.has("offerings"):
		return offerings >= (u.offerings as int)
	if u.has("meter"):
		return (meter.get(sid, 0.0) as float) >= (u.meter as float)
	return true

# --- meters ----------------------------------------------------------------------
func gain(sid: String, key: String, times: float = 1.0) -> void:
	if not SetMechanicsData.METERS.has(sid) or tier(sid) < 1 or ult_set == sid:   # a running transformation never refills its own meter
		return
	var g: float = (SetMechanicsData.METERS[sid].gain as Dictionary).get(key, 0.0) as float
	if g <= 0.0:
		return
	var mult := 1.0 + _m("meter_gain") + (_m("rage_gain") if sid == "berserker" else 0.0)
	meter[sid] = clampf((meter.get(sid, 0.0) as float) + g * times * mult, 0.0, SetMechanicsData.METER_CAP)

func _gain_all(key: String, times: float = 1.0) -> void:
	for sid in active():
		gain(sid, key, times)

## Set healing, capped per second so no loop can keep the hero topped up.
func _heal(frac: float) -> void:
	var cap := SetMechanicsData.HEAL_PER_S_CAP * player.health.max_health
	var amt := minf(frac * player.health.max_health, cap - _heal_used)
	if amt > 0.0:
		_heal_used += amt
		player.health.heal(amt)

# --- damage hooks ----------------------------------------------------------------
## Extra damage the worn sets add to one hit of the hero's (WeaponController._hit, before the hit lands).
func hit_mult(t: Node2D, heavy: bool) -> float:
	var m := 1.0
	var e := t as Enemy
	if e != null:
		if e.health.current >= e.health.max_health:
			m += _m("dmg_full")
		if e.status.has("wound") or e.status.has("mark"):
			m += _m("dmg_marked")
		if e.is_burning():
			m += _m("dmg_burning")
		if e.is_poisoned():
			m += _m("dmg_poisoned")
	if tier("holy") >= 2 and t == _impale_t:
		m += impale * (SetMechanicsData.HOLY.stack_dmg4 as float)
	if tier("metal") >= 2:
		m += minf(_chain * (SetMechanicsData.RIFF.chain_step as float), SetMechanicsData.RIFF.chain_max as float)
	return m

func _deal(t: Node2D, dmg: float, from: Vector2, col: Color) -> bool:
	if not is_instance_valid(t) or not t.has_method("take_hit") or not t.take_hit(dmg, from):
		return false
	Fx.popup(player.get_parent(), WeaponController.center_of(t), str(int(round(dmg))), col)
	return true

func _foes() -> Array[Node2D]:
	return player.weapons._targets().filter(func(t: Node2D) -> bool: return t is Enemy)

func _area(at: Vector2, r: float, dmg: float, col: Color, kb: float = 0.0) -> int:
	var n := 0
	Fx.ring(player.get_parent(), at, r, col, 0.3)
	for f in _foes():
		if WeaponController.gap(f, at) <= r and _deal(f, dmg, at, col):
			n += 1
			if kb > 0.0 and f.has_method("knockback"):
				f.knockback((f.global_position - at).normalized() * kb)
	return n

## Every foe along a line from the hero; returns the foes hit (at most `limit`, 0 = all).
func _line(d: Vector2, length: float, width: float, dmg: float, col: Color, limit: int = 0) -> Array[Node2D]:
	var o := player.global_position
	Fx.beam(player.get_parent(), o, d, length, width * 0.5, col, 0.25)
	var hit: Array[Node2D] = []
	var foes := _foes()
	foes.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_to(o) < b.global_position.distance_to(o))
	for f in foes:
		var to := WeaponController.center_of(f) - o
		if to.dot(d) > -10.0 and to.dot(d) <= length and absf(to.cross(d)) <= width * 0.5 + 16.0 and _deal(f, dmg, o, col):
			hit.append(f)
			if limit > 0 and hit.size() >= limit:
				break
	return hit

func _nearest(from: Vector2, within: float) -> Node2D:
	var best: Node2D = null
	var bd := within
	for f in _foes():
		var dd := f.global_position.distance_to(from)
		if dd < bd:
			bd = dd
			best = f
	return best

func _on_hit(t: Node2D, _amount: float, crit: bool) -> void:
	var heavy := player.weapons.last_heavy
	var e := t as Enemy
	_combat_t = 0.0
	_hits += 1
	_chain += 1
	if heavy:
		_heavies += 1
	if active().is_empty():
		return
	_gain_all("heavy" if heavy else "hit", player.weapons.coef)
	if crit:
		_gain_all("crit")
	if t is Boss:
		_gain_all("boss_hit")
	if e != null and e.is_burning():
		gain("dragon", "burning_hit")
	var crowd := 0
	for f in _foes():
		if f.global_position.distance_to(t.global_position) < 120.0:
			crowd += 1
	if crowd >= 3:
		gain("metal", "crowd")
	_holy(t, heavy)
	_dragon(t, heavy)
	_cyber(t, heavy)
	_metal(t, heavy)
	_summoners(t, heavy)

func _on_kill(t: Node2D) -> void:
	var e := t as Enemy
	_gain_all("kill")
	if e != null and e.elite:
		_gain_all("elite_kill")
	if e != null and e.is_burning():
		gain("dragon", "burning_kill")
		if tier("dragon") >= 2 and e.is_poisoned():
			_heal(0.03)
		if ult_set == "dragon":   # Ascension: burning foes explode
			_area(t.global_position, 90.0, _base() * 0.8, Color(1.0, 0.45, 0.12))
	if ult_set == "metal" and _ext < (SetMechanicsData.ULTS.metal.extend_max as float):
		var add: float = minf(SetMechanicsData.ULTS.metal.extend as float, (SetMechanicsData.ULTS.metal.extend_max as float) - _ext)
		_ext += add
		ult_left += add
	if storm_left > 0.0 and tier("tempest") >= 3:   # kills during the storm burst into arrows
		_area(t.global_position, 70.0, _base() * 0.6, Color(0.5, 0.6, 1.0))

## An ally killed a foe (Ally._landed).
func on_minion_kill(a: Ally, _t2: Node2D) -> void:
	gain(a.owner_set, "minion_kill")
	if a.owner_set == "demon" and tier("demon") >= 2:
		meter["demon"] = minf((meter.get("demon", 0.0) as float) + (SetMechanicsData.SUMMONER.demon.kill_refund4 as float), SetMechanicsData.METER_CAP)
	if ult_set == "demon":
		_heal(SetMechanicsData.SUMMONER.demon.kill_heal6 as float)

func _on_hurt(amount: float) -> void:
	_combat_t = 0.0
	_chain = 0   # Metalhead: a hit on you breaks the combo chain (Riff Energy stays)
	if tier("berserker") >= 1 and _hurt_cd <= 0.0:   # the health actually lost (after armour), so armour can't be farmed
		_hurt_cd = SetMechanicsData.METERS.berserker.hurt_cd as float
		gain("berserker", "hurt", amount / player.health.max_health * 100.0)

func _on_parry(from: Vector2) -> void:
	if tier("cyber") < 1:
		return
	gain("cyber", "parry")
	Fx.ring(player.get_parent(), player.global_position, 46.0, Color(0.3, 0.75, 1.0), 0.25)
	Fx.popup(player.get_parent(), player.global_position + Vector2(0, -60), "PARRY", Color(0.5, 0.85, 1.0))
	if tier("cyber") >= 2:
		var n := 3 if ult_set == "cyber" else 1
		for i in n:
			player.weapons._later(0.08 * i, func() -> void:
				_area(from, 80.0, _base() * (SetMechanicsData.CYBER.counter as float) * (1.0 + _m("shock_dmg")), Color(0.4, 0.85, 1.0)))

# --- the sets ---------------------------------------------------------------------
func _holy(t: Node2D, heavy: bool) -> void:
	var tr := tier("holy")
	if tr < 1:
		return
	var h: Dictionary = SetMechanicsData.HOLY
	if t == _impale_t:
		impale = mini(impale + 1, h.stacks as int)
	else:
		_impale_t = t
		impale = 1
	var gold := Color(1.0, 0.82, 0.35)
	if ult_set == "holy":
		if _hits % 3 == 0:   # every third attack: a spectral spear
			_pierce_heal(_line(player.facing, 260.0, 26.0, _base() * 0.6, gold))
		if heavy:            # heavy attacks: a giant golden spear
			_pierce_heal(_line(player.facing, 420.0, 70.0, _base() * 2.0, gold))
	if heavy and impale >= (h.stacks as int):   # Holy Execution
		impale = 0
		var mult: float = h.mult4 if tr >= 2 else h.mult
		var hit := _line(player.facing, h.range as float, h.width as float, _base() * mult, gold, 0 if tr >= 2 else 3)
		Fx.shake(player, 6.0, 0.2)
		for f in hit:
			if f is Enemy:
				(f as Enemy).add_status("wound", h.wound4 if tr >= 2 else h.wound, h.wound_s4 if tr >= 2 else h.wound_s)
		if tr >= 2:
			_heal(h.heal4 as float)
		if tr >= 3:
			offerings = mini(offerings + 1, SetMechanicsData.ULTS.holy.offerings as int)
		if ult_set == "holy":
			_pierce_heal(hit)

func _pierce_heal(hit: Array[Node2D]) -> void:
	if ult_set != "holy" or hit.size() < 2:
		return
	var h: Dictionary = SetMechanicsData.HOLY
	_heal(minf(hit.size() * (h.pierce_heal as float), h.pierce_heal_cap as float))

func _status_dps() -> float:
	return (player.weapons.def.get("damage", 10.0) as float) * (1.0 + _m("status_dmg"))

func _dragon(t: Node2D, heavy: bool) -> void:
	var tr := tier("dragon")
	var e := t as Enemy
	if tr < 1 or e == null:
		return
	var dur := SetMechanicsData.STATUS_S * (1.0 + _m("status_dur"))
	if rng.randf() < 0.15 or ult_set == "dragon":
		e.ignite(_status_dps() * SetMechanicsData.BURN_FRAC, dur)
	if rng.randf() < 0.15 and (tr >= 2 or not e.is_burning()):   # before (4), a foe holds only one of burn and poison
		e.add_status("poison", _status_dps() * SetMechanicsData.POISON_FRAC, dur)
		gain("dragon", "poison")
	if tr >= 2 and e.is_burning():   # burning spreads
		for f in _foes():
			if f != t and f.global_position.distance_to(t.global_position) < 120.0 and not (f as Enemy).is_burning():
				(f as Enemy).ignite(_status_dps() * SetMechanicsData.BURN_FRAC, dur)
				break
	if ult_set == "dragon":
		var fire := Color(1.0, 0.45, 0.12)
		_line(player.facing, 220.0, 40.0, _base() * 0.5, Color(0.4, 1.0, 0.5))   # a wave of dragon energy
		if heavy:
			_area(t.global_position, 110.0, _base() * 1.2, fire, 200.0)            # claws from the ground
		if _hits % 5 == 0:
			_breath(0.6)                                                          # the spectral dragon strikes

func _breath(scale: float) -> void:
	var b: Dictionary = SetMechanicsData.BREATH
	var mult: float = (b.mult4 if tier("dragon") >= 2 else b.mult) as float
	var d := player.facing
	var o := player.global_position
	Fx.slash(player.get_parent(), o, d, b.range as float, b.arc as float, Color(1.0, 0.4, 0.1))
	for f in _foes():
		var to := WeaponController.center_of(f) - o
		if to.length() <= (b.range as float) + 20.0 and absf(d.angle_to(to)) <= deg_to_rad(b.arc as float) * 0.5:
			if _deal(f, _base() * mult * scale, o, Color(1.0, 0.5, 0.15)) and f is Enemy:
				(f as Enemy).ignite(_status_dps() * SetMechanicsData.BURN_FRAC, (b.burn_s as float) * (1.0 + _m("status_dur")))
	Fx.shake(player, 7.0, 0.25)

func _cyber(t: Node2D, heavy: bool) -> void:
	var tr := tier("cyber")
	if tr < 1 and _m("katana_slash") <= 0.0:
		return
	var c: Dictionary = SetMechanicsData.CYBER
	var blue := Color(0.35, 0.8, 1.0)
	if _hits % (c.every as int) == 0:   # every fifth hit: an electric slash
		_line(player.facing, 180.0, 30.0, _base() * (c.slash as float) * (1.0 + _m("shock_dmg")), blue)
	if tr >= 2 and (meter.get("cyber", 0.0) as float) >= SetMechanicsData.METER_CAP:   # overcharged attacks pierce
		_line(player.facing, 240.0, 20.0, _base() * 0.4 * (1.0 + _m("shock_dmg")), blue)
	if ult_set == "cyber" and heavy and _heavies % (c.storm_every as int) == 0:
		_line(player.facing, 520.0, 90.0, _base() * (c.storm_mult as float) * (1.0 + _m("shock_dmg")), Color(0.6, 0.9, 1.0))
		Fx.shake(player, 8.0, 0.25)

func _wave(dmg_k: float, r: float) -> void:
	var col := Color(0.85, 0.3, 0.9)
	_area(player.global_position, r, _base() * dmg_k * (1.0 + _m("wave_dmg")) * (1.0 + _m("area_dmg")), col, 160.0)
	Fx.ring(player.get_parent(), player.global_position, r * 0.6, Color(1.0, 0.3, 0.3), 0.25)

func _metal(t: Node2D, heavy: bool) -> void:
	var tr := tier("metal")
	if tr < 1:
		return
	var r: Dictionary = SetMechanicsData.RIFF
	if ult_set == "metal" or _hits % (r.every as int) == 0:
		_wave(r.wave as float, r.wave_r as float)
	if heavy and tr >= 2:
		player.weapons._later(0.15, func() -> void: _wave(r.wave as float, (r.wave_r as float) * 1.3))
	if ult_set == "metal":
		if heavy:
			_wave(1.5, 260.0)
			Fx.shake(player, 9.0, 0.3)
		if _hits % (r.bolt_every as int) == 0:
			Fx.beam(player.get_parent(), t.global_position + Vector2(0, -400), Vector2.DOWN, 400.0, 6.0, Color(0.8, 0.6, 1.0), 0.2)
			_area(t.global_position, 60.0, _base() * (r.bolt as float), Color(0.8, 0.6, 1.0))

func _summoners(t: Node2D, heavy: bool) -> void:
	if ult_set == "demon" and player.weapons.weapon_id == "spear":   # spear attacks loose void bolts
		var d := (t.global_position - player.global_position).normalized()
		Projectile.spawn(player.get_parent(), player.global_position, d * 600.0, _base() * 0.5, Color(0.6, 0.25, 1.0), false, 1,
			func(f: Node2D, amount: float) -> void: _deal(f, amount, player.global_position, Color(0.6, 0.25, 1.0)))
	if ult_set == "revenant":
		var green := Color(0.45, 1.0, 0.6)
		var n := 0
		for f in _foes():   # spectral chains pull the two nearest foes in
			if n < 2 and f != t and f.global_position.distance_to(player.global_position) < 300.0:
				n += 1
				Fx.beam(player.get_parent(), player.global_position, (f.global_position - player.global_position).normalized(), f.global_position.distance_to(player.global_position), 3.0, green, 0.2)
				if _deal(f, _base() * 0.4, player.global_position, green) and f.has_method("knockback") and not f is Boss:
					f.knockback((player.global_position - f.global_position).normalized() * 200.0)
		if heavy:   # giant spectral hands from the ground
			_area(t.global_position, 120.0, _base() * 1.5, green)

# --- ultimates (F) and summons (C) -----------------------------------------------
func press_ultimate() -> bool:
	for sid in active():
		if ult_ready(sid):
			if tier(sid) < 3:   # Dragon's Fury with 2-5 pieces: Dragon Breath
				meter[sid] = 0.0
				_breath(1.0)
				return true
			_start_ult(sid)
			return true
	return false

func _start_ult(sid: String) -> void:
	var u: Dictionary = SetMechanicsData.ULTS[sid]
	ult_set = sid
	ult_left = u.dur as float
	_ext = 0.0
	_set_temp("ult", u.mods as Dictionary)
	if u.has("offerings"):
		offerings = 0
	var col := RelicsData.SETS[sid].color as Color
	Fx.ring(player.get_parent(), player.global_position, 160.0, col, 0.5)
	Fx.burst(player.get_parent(), player.global_position, col, 24, 90.0)
	Fx.shake(player, 8.0, 0.3)
	Fx.popup(player.get_parent(), player.global_position + Vector2(0, -90), (u.name as String).to_upper(), col)
	Sfx.play("boss_phase")
	match sid:
		"dragon":
			_breath(1.0)
		"demon", "revenant":
			for k in SetMechanicsData.SUMMONER[sid].army:
				_summon(sid, k as String, u.dur as float, true)
		"wildhunt":
			for i in 2:   # the fox's spectral copies
				_summon(sid, "fox", u.dur as float, true)

func _end_ult() -> void:
	var sid := ult_set
	ult_set = ""
	ult_left = 0.0
	_set_temp("ult", {})
	ult_cd[sid] = SetMechanicsData.ULTS[sid].cd as float
	if SetMechanicsData.ULTS[sid].has("meter"):
		meter[sid] = 0.0   # the meter resets when the transformation ends

func press_summon() -> bool:
	for sid in SetMechanicsData.SUMMONER:
		var tr := tier(sid)
		if tr < 1 or _summon_cd > 0.0:
			continue
		var s: Dictionary = SetMechanicsData.SUMMONER[sid]
		var cap: int = (s.cap as Array)[tr] as int
		var have := allies.filter(func(a) -> bool: return is_instance_valid(a) and a.owner_set == sid and not a.army).size()
		if have >= cap:
			Fx.popup(player.get_parent(), player.global_position + Vector2(0, -70), "TOO MANY", Color(0.8, 0.7, 0.9))
			return false
		for k in s.order:
			var need: int = (s.unlock as Dictionary).get(k, 9) as int
			var cost: float = SetMechanicsData.ALLIES[k].cost as float
			if tr >= need and (meter.get(sid, 0.0) as float) >= cost:
				meter[sid] = (meter[sid] as float) - cost
				_summon(sid, k as String, (SetMechanicsData.ALLIES[k].dur as float) * (1.0 + _m("summon_dur")), false)
				_summon_cd = 1.0 * (1.0 - _m("summon_cdr"))
				return true
	return false

func _summon(sid: String, kind: String, dur: float, army: bool) -> Ally:
	if allies.size() >= (SetMechanicsData.MAX_ALL if army else SetMechanicsData.MAX_ALLIES):
		return null
	var at := player.global_position + Vector2(rng.randf_range(-60, 60), rng.randf_range(-40, 40))
	var a := Ally.spawn(player.get_parent(), at, kind, player, sid, dur)
	a.army = army
	if sid == "demon" and tier("demon") >= 2:
		a.boss_bonus = SetMechanicsData.SUMMONER.demon.boss_bonus4 as float
	a.tree_exiting.connect(func() -> void: allies.erase(a))   # every way out (death, timeout, the room freed) leaves the list
	allies.append(a)
	return a

## Tempest: the bow's great ability is the barrage. False when the set is not worn.
func tempest_storm(_dir: Vector2) -> bool:
	if tier("tempest") < 1 or player.weapons.weapon_id != "bow":
		return false
	var tp: Dictionary = SetMechanicsData.TEMPEST
	var now := player.skills.def(3)   # Arrow Storm as gems and items have made it: what betters that betters this
	var plain: Dictionary = SkillsData.of("bow")[3]
	_storm_k = (now.mult as float) * (now.n as float) / ((plain.mult as float) * (plain.n as float)) * (now.r as float) / (plain.r as float)
	_storm_sway = now.get("sway", "")
	storm_left = (tp.dur as float) * (1.8 if tier("tempest") >= 3 else 1.0)
	_storm_n = 0
	_storm_foes.clear()
	_storm_called = false
	if tier("tempest") >= 3:
		_set_temp("storm", {"attack_speed": 0.30, "move_speed": 0.20})
	Fx.ring(player.get_parent(), player.global_position, 90.0, Color(0.5, 0.6, 1.0), 0.3)
	return true

func _storm_arrow() -> void:
	var tp: Dictionary = SetMechanicsData.TEMPEST
	_storm_n += 1
	_storm_spin += 0.9
	var d := Vector2.RIGHT.rotated(_storm_spin)
	var aim := _nearest(player.global_position, 420.0)
	if aim != null and _storm_n % 2 == 0:   # every other arrow seeks a nearby foe
		d = (WeaponController.center_of(aim) - player.global_position).normalized()
	var six := tier("tempest") >= 3
	var bolt := six and _storm_n % 10 == 0
	var boom := six and _storm_n % 5 == 0
	var pierce := 3 if bolt else (1 if rng.randf() < (tp.pierce_chance as float) else 0)
	var col := Color(0.7, 0.85, 1.0) if bolt else Color(0.55, 0.6, 1.0)
	var dmg := _base() * (tp.mult as float) * (1.0 + _m("special_dmg") + _m("skill_dmg")) * _storm_k * (2.0 if bolt else 1.0)
	Projectile.spawn(player.get_parent(), player.global_position + d * 16.0, d * 820.0 * (1.0 + _m("proj_speed")), dmg, col, false, pierce,
		func(f: Node2D, amount: float) -> void:
			var n: int = (_storm_foes.get(f, 0) as int) + 1
			_storm_foes[f] = n
			if f is Boss and n > (tp.boss_hit_cap as int):   # bosses: past the cap each arrow does a fifth
				amount *= 0.2
			player.weapons.hit_with(f, amount, player.global_position, "arrow_storm", 0.2, false, "storm")
			if _storm_sway != "":
				player.skills.sway(f, {"sway": _storm_sway})
			if boom:
				_area(f.global_position, 60.0, _base() * 0.5, Color(0.6, 0.6, 1.0))
			if not _storm_called and _storm_foes.size() >= (tp.storm_hits as int) and tier("tempest") >= 3:
				_storm_called = true   # Thousandfold Execution, once per barrage
				for g in _foes():
					if g.global_position.distance_to(player.global_position) < 380.0:
						Fx.beam(player.get_parent(), g.global_position + Vector2(0, -300), Vector2.DOWN, 300.0, 4.0, col, 0.25)
						_deal(g, _base() * 1.0, g.global_position, col))

const GRENADE_COL := {"fire": Color(1.0, 0.5, 0.15), "lightning": Color(0.6, 0.85, 1.0), "void": Color(0.6, 0.25, 1.0)}
func _grenade() -> void:
	var kinds := ["fire", "lightning", "void"]
	var at := player.global_position + Vector2(rng.randf_range(-200, 200), rng.randf_range(-140, 140))
	_grenades.append([at, 0.8, kinds[rng.randi() % 3]])
	var sp := Fx.solid(player.get_parent())
	if sp != null:
		Auras.grenade(sp, at, SetMechanicsData.TEMPEST.grenade_r as float, GRENADE_COL[_grenades[-1][2]], 0.8)

func _blow(g: Array) -> void:
	var tp: Dictionary = SetMechanicsData.TEMPEST
	var at: Vector2 = g[0]
	var col: Color = GRENADE_COL[g[2]]
	for f in _foes():
		if WeaponController.gap(f, at) <= (tp.grenade_r as float):
			if _deal(f, _base() * (tp.grenade as float) * (1.0 + _m("area_dmg")), at, col):
				if g[2] == "fire" and f is Enemy:
					(f as Enemy).ignite(_status_dps() * SetMechanicsData.BURN_FRAC, 3.0)
				if f.has_method("knockback") and not f is Boss:
					var v := (f.global_position - at).normalized() * 240.0
					f.knockback(-v if g[2] == "void" else v)
	Fx.ring(player.get_parent(), at, tp.grenade_r as float, col, 0.3)
	Fx.burst(player.get_parent(), at, col, 12, 50.0)
	Sfx.play("aoe_blast")

# --- temporary stats ----------------------------------------------------------------
## Puts this key's stats on the player, taking back what it added before (never stacks on itself).
func _set_temp(key: String, mods: Dictionary) -> void:
	var old: Dictionary = _temp.get(key, {})
	_temp[key] = mods.duplicate()
	player.mods.set_layer("set_" + key, mods)
	if old.has("max_health") or mods.has("max_health"):
		player.apply_mods()

## A new run: no meters, ultimates, summons or temporary stats carry over.
func clear_all() -> void:
	for k in _temp.keys():
		_set_temp(k, {})
	ult_set = ""
	ult_left = 0.0
	storm_left = 0.0
	meter.clear()
	ult_cd.clear()
	offerings = 0
	impale = 0
	_pet_wait.clear()
	for a in allies:
		if is_instance_valid(a):
			a.queue_free()
	allies.clear()

## A helper called by an ability or an item ("skill"): it lives its time whatever sets are worn.
func call_ally(from: String, kind: String, dur: float) -> Ally:
	return _summon(from, kind, dur, true)

## Wild Hunt pets: the ones this tier brings, back after their respawn time if killed; Pack Bond counts the living.
func _pets(delta: float) -> void:
	var tr := tier("wildhunt")
	var want: Array = (SetMechanicsData.PACK.pets as Array)[tr]
	for a in allies.duplicate():
		if not is_instance_valid(a):
			allies.erase(a)
		elif a.owner_set == "wildhunt" and not a.army and not want.has(a.kind):
			a.queue_free()
			allies.erase(a)
	var alive: Array[String] = []
	for a in allies:
		if a.owner_set == "wildhunt" and not a.army:
			alive.append(a.kind)
	for k in want:
		var wait: float = (_pet_wait.get(k, 0.0) as float) - delta
		_pet_wait[k] = wait
		if not alive.has(k) and wait <= 0.0 and player.get_parent() != null:
			var a := _summon("wildhunt", k as String, -1.0, false)
			if a != null:
				var kk: String = k
				a.gone.connect(func(_x: Ally) -> void: _pet_wait[kk] = SetMechanicsData.ALLIES[kk].respawn as float)
				alive.append(k)
	var level := 0   # Pack Bond: the highest tier whose pets are all alive
	for i in range(1, tr + 1):
		if ((SetMechanicsData.PACK.pets as Array)[i] as Array).all(func(k: String) -> bool: return alive.has(k)):
			level = i
	var bond: Dictionary = (SetMechanicsData.PACK.bond as Array)[level]
	var stats := bond.duplicate()
	stats.erase("pet_dmg")
	if (_temp.get("bond", {}) as Dictionary) != stats:
		_set_temp("bond", stats)
	for a in allies:
		if a.owner_set == "wildhunt":
			a.dmg_bonus = bond.get("pet_dmg", 0.0) as float   # Call of the Wild's +30% comes from its ULTS mods (minion_dmg), once
			a.rate_bonus = 1.0 if ult_set == "wildhunt" else 0.0   # Call of the Wild: barrages, charges, feather storms

func _physics_process(delta: float) -> void:
	_t += delta
	_combat_t += delta
	_hurt_cd = maxf(_hurt_cd - delta, 0.0)
	_summon_cd = maxf(_summon_cd - delta, 0.0)
	_heal_t += delta
	if _heal_t >= 1.0:
		_heal_t = 0.0
		_heal_used = 0.0
	for k in ult_cd.keys():
		ult_cd[k] = maxf((ult_cd[k] as float) - delta, 0.0)
	for sid in meter.keys():   # meters fade out of combat; sets taken off lose theirs
		if tier(sid) < 1:
			meter.erase(sid)
			continue
		var md: Dictionary = SetMechanicsData.METERS[sid]
		if _combat_t > (md.idle as float) and (md.decay as float) > 0.0 and ult_set != sid:
			meter[sid] = maxf((meter[sid] as float) - (md.decay as float) * delta, 0.0)
	if ult_set != "":
		ult_left -= delta
		if ult_set == "berserker":
			_heal((SetMechanicsData.RAGE.ult_heal as float) * delta)
		if ult_left <= 0.0 or tier(ult_set) < 3:
			_end_ult()
	# Berserker (4): regeneration at 50 Rage, damage reduction at 75
	var rage: float = meter.get("berserker", 0.0) as float
	var b4 := tier("berserker") >= 2
	var want_dr := {"armor": SetMechanicsData.RAGE.dr} if b4 and rage >= (SetMechanicsData.RAGE.dr_at as float) else {}
	if (_temp.get("rage", {}) as Dictionary) != want_dr:
		_set_temp("rage", want_dr)
	if b4 and rage >= (SetMechanicsData.RAGE.regen_at as float) and fmod(_t, SetMechanicsData.RAGE.regen_every as float) < delta:
		_heal(SetMechanicsData.RAGE.regen as float)
	# Overcharge: dashing through foes
	if player.is_dashing():
		if player.dash_since < delta * 1.5:
			_dashed.clear()
		for f in _foes():
			if not _dashed.has(f) and f.global_position.distance_to(player.global_position) < 40.0:
				_dashed[f] = true
				gain("cyber", "dash_through")
		if ult_set == "cyber":
			_trail.append(player.global_position)
			if _trail.size() % 2 == 0 and Fx.solid(player.get_parent()) != null: Auras.echo(Spells.now, player.global_position)
	if not _trail.is_empty() and (not player.is_dashing() or _trail.size() > 12):
		_trail.pop_front()
	# Tempest
	if storm_left > 0.0:
		storm_left -= delta
		player.slow = minf(player.slow, SetMechanicsData.TEMPEST.slow as float)
		_storm_shot -= delta
		while _storm_shot <= 0.0:
			_storm_shot += (SetMechanicsData.TEMPEST.rate as float) / (1.0 + _m("attack_speed"))
			_storm_arrow()
		if storm_left <= 0.0:
			_set_temp("storm", {})
			if tier("tempest") >= 3:
				player.skills.cool(3, 12.0)   # (6): much sooner again
	if tier("tempest") >= 2 and not _foes().is_empty():
		_grenade_t -= delta
		if _grenade_t <= 0.0:
			_grenade_t = SetMechanicsData.TEMPEST.grenade_every as float
			_grenade()
	for g in _grenades.duplicate():
		g[1] = (g[1] as float) - delta
		if (g[1] as float) <= 0.0:
			_grenades.erase(g)
			_blow(g)
	_pets(delta)
	for a in allies.duplicate():   # summons of a set taken off go too
		if is_instance_valid(a) and a.owner_set != "skill" and tier(a.owner_set) < 1:
			a.queue_free()
			allies.erase(a)
	if Fx.solid(player.get_parent()) != null: Auras.hero(self, Spells.now)
	queue_redraw()

# --- looks: each set's 6-piece aura, stronger while its ultimate runs ------------------
func _draw() -> void:
	if Fx.solid(player.get_parent()) != null: return   # Auras has it
	for g in _grenades:
		var at := to_local(g[0] as Vector2)
		var k := 1.0 - (g[1] as float) / 0.8
		var col: Color = GRENADE_COL[g[2]]
		draw_circle(at, 7.0, col)
		draw_arc(at, SetMechanicsData.TEMPEST.grenade_r as float, 0.0, TAU * k, 32, Color(col.r, col.g, col.b, 0.6), 2.0)
	for p in _trail:   # electric afterimages
		draw_circle(to_local(p) + Vector2(0, -40), 16.0, Color(0.3, 0.75, 1.0, 0.25))
	for sid in active():
		if tier(sid) < 3 and storm_left <= 0.0:
			continue
		var on := ult_set == sid or (sid == "tempest" and storm_left > 0.0)
		var col: Color = RelicsData.SETS[sid].color as Color
		var a := 0.9 if on else 0.35
		var pulse := 0.5 + 0.5 * sin(_t * 5.0)
		match sid:
			"holy":   # the broken halo, brighter while the saint walks
				draw_arc(Vector2(0, -98), 16.0, 0.4, TAU - 0.6, 24, Color(1.0, 0.85, 0.4, a), 3.0 if on else 2.0)
				if on:
					draw_circle(Vector2(0, -40), 46.0, Color(1.0, 0.85, 0.4, 0.12 + 0.06 * pulse))
			"dragon":   # embers at the shoulders, a spectral tail
				for i in 5:
					var e := Vector2(-18 + 9 * i, -66 - fmod(_t * 60.0 + i * 13.0, 40.0))
					draw_circle(e, 2.5, Color(1.0, 0.5 + 0.1 * i, 0.1, a))
				if on:
					draw_arc(Vector2(-30, -20), 40.0, 0.2, 2.2, 16, Color(0.3, 1.0, 0.45, 0.5), 5.0)
			"demon":
				draw_arc(Vector2(0, 6), 30.0 + 4.0 * pulse, 0.0, TAU, 32, Color(0.6, 0.2, 1.0, a * 0.7), 2.0)
			"berserker":   # crimson rage around the living armour
				draw_circle(Vector2(0, -40), 40.0 + 6.0 * pulse, Color(1.0, 0.1, 0.05, (0.18 if on else 0.06) + 0.06 * pulse))
				draw_circle(Vector2(6, -84), 2.5, Color(1.0, 0.2, 0.1, a))
			"cyber":
				for i in 3:
					var y := -20.0 - 22.0 * i
					draw_line(Vector2(-14, y), Vector2(14, y + 6.0 * sin(_t * 20.0 + i)), Color(0.4, 0.85, 1.0, a * (0.4 + 0.6 * pulse)), 1.5)
			"metal":   # floating chains
				for i in 6:
					var ang := _t * 2.0 + TAU * i / 6.0
					draw_circle(Vector2(cos(ang) * 38.0, -45.0 + sin(ang) * 14.0), 3.5, Color(0.8, 0.8, 0.85, a))
				if on:
					draw_arc(Vector2(0, -40), 50.0 + 10.0 * pulse, 0.0, TAU, 32, Color(0.85, 0.3, 0.9, 0.5), 2.0)
			"revenant":
				for i in 4:
					draw_circle(Vector2(-20 + 13 * i, -10 - fmod(_t * 40.0 + i * 17.0, 60.0)), 3.0, Color(0.45, 1.0, 0.6, a * 0.8))
			"wildhunt":
				draw_arc(Vector2(0, 6), 26.0, 0.0, TAU, 24, Color(0.35, 0.9, 0.45, a * 0.6), 1.5)
			"tempest":
				if on:
					for i in 8:
						var ang2 := _storm_spin + TAU * i / 8.0
						draw_line(Vector2(cos(ang2), sin(ang2)) * 30.0 + Vector2(0, -40), Vector2(cos(ang2), sin(ang2)) * 60.0 + Vector2(0, -40), Color(0.6, 0.7, 1.0, 0.7), 2.0)
