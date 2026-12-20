class_name RelicEffects
extends Node2D
## What relics do beyond plain stats, read from the player's mods every hit:
##   thunder  chance a landed hit leaps as lightning to the nearest other foe (60% damage)
##   echo     chance a landed hit strikes again a moment later (50% damage)
##   nova     a foe killed by your hit bursts, hurting foes around it for this much
##   ghost    spirits (a full set's bonus) that float beside you and shoot the nearest foe
##   sp_*     each weapon's own three powers (RelicsData.SPECIAL_TEXT says what each does)
## Child of the Player, so the spirits follow him. Uses take_hit directly so effects never chain into each other.

const GHOST_DMG := 9.0
const GHOST_RATE := 1.1
const GHOST_RANGE := 430.0

var player: Player
var rng := RandomNumberGenerator.new()
var ghost_color := Color(0.6, 0.85, 1.0)
var _ghost_cd: Array[float] = []
var _t: float = 0.0
var _hits: int = 0                 # landed hits, for the every-Nth powers
var _cool: Dictionary = {}         # key -> time it may fire again
var _foe: Dictionary = {}          # target -> {sunder, sunder_t, mark_t, static, barbs, barbs_t, plague_t}
var _chain_t: Node2D = null        # Nemean maul: the foe hit in a row, and how many times
var _chain: int = 0
var _riposte_t: float = -1.0       # Durendal: time a hit on you was taken
var _frenzy: int = 0
var _frenzy_t: float = 0.0
var _dot_tick: float = 0.0
var _special_t: float = -99.0      # when the special was last used (Thunderer, Thought and Memory)
var _fury: int = 0                 # Ulfhednar (6)
var _fury_t: float = 0.0

func _ready() -> void:
	rng.randomize()
	z_index = 2
	player.weapons.hit_landed.connect(_on_hit)
	player.weapons.special_used.connect(_on_special)
	player.health.damaged.connect(func(_a: float) -> void: _riposte_t = _t)

func _m(stat: String) -> float:
	return player.mods.total(stat)

func ghosts() -> int:
	return int(_m("ghost"))

func ghost_pos(i: int) -> Vector2:
	var a := _t * 1.3 + TAU * i / maxf(ghosts(), 1)
	return Vector2(cos(a) * 46.0, -70.0 + sin(a * 2.0) * 8.0)

func haste() -> float:   # Garuda's frenzy, read by the weapon's attack cooldown
	return _frenzy * _m("sp_frenzy")

func _ready_once(key: String, cd: float) -> bool:
	if _t < (_cool.get(key, -1.0) as float):
		return false
	_cool[key] = _t + cd
	return true

func _st(t: Node2D) -> Dictionary:
	if not _foe.has(t):
		_foe[t] = {"sunder": 0, "sunder_t": -9.0, "mark_t": -9.0, "static": 0, "barbs": 0, "barbs_t": -9.0, "plague_t": -9.0, "raven_t": -9.0}
	return _foe[t]

func _scale() -> float:
	return 1.0 + _m("damage")

## Damage straight to every foe within r of at (not `skip`); returns how many were hit.
func _area(at: Vector2, r: float, dmg: float, skip: Node2D = null, kb: float = 0.0) -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("damageable"):
		var f := e as Node2D
		if f != skip and f.has_method("take_hit") and f.global_position.distance_to(at) <= r and f.take_hit(dmg, at):
			n += 1
			if kb > 0.0 and f.has_method("knockback"):
				f.knockback((f.global_position - at).normalized() * kb)
	return n

## Damage to every foe within `w` of the segment from `a` along `d` for `l`.
func _ray(a: Vector2, d: Vector2, l: float, w: float, dmg: float, col: Color) -> void:
	Fx.beam(player.get_parent(), a, d, l, w * 0.5, col, 0.22)
	for e in get_tree().get_nodes_in_group("damageable"):
		var f := e as Node2D
		var rel := f.global_position - a
		var along := rel.dot(d)
		if along >= 0.0 and along <= l and absf(rel.cross(d)) <= w and f.has_method("take_hit"):
			f.take_hit(dmg, a)

func _shot(from: Vector2, d: Vector2, dmg: float, col: Color, pierce: int) -> void:
	Projectile.spawn(player.get_parent(), from, d * 620.0, dmg, col, false, pierce,
		func(h: Node2D, a: float) -> void: h.take_hit(a, from))

func _health_frac(t: Node2D) -> float:
	var h = t.get("health")
	return (h.current / h.max_health) if h is Health and h.max_health > 0.0 else 1.0

## Each weapon's own powers. Bonus damage from several powers lands as one extra hit.
func _specials(t: Node2D, amount: float, crit: bool, at: Vector2) -> void:
	var par := player.get_parent()
	var w := player.weapons
	var combo: Array = w.def.get("combo", [1.0]) as Array
	var finisher: bool = combo.size() > 1 and w.anim_step == combo.size() - 1
	var face := player.facing if player.facing != Vector2.ZERO else Vector2.RIGHT
	var st := _st(t)
	var bonus := 0.0
	var tags: Array[String] = []
	# sword
	if _m("sp_windcut") > 0.0 and finisher and _ready_once("windcut", 0.2):
		_shot(player.global_position + face * 30.0, face, amount * _m("sp_windcut"), Color(0.7, 1.0, 0.85), 99)
	if _m("sp_riposte") > 0.0 and _riposte_t >= 0.0 and _t - _riposte_t <= 3.0:
		bonus += _m("sp_riposte"); tags.append("RIPOSTE"); _riposte_t = -1.0
	if _m("sp_radiance") > 0.0 and crit and _ready_once("radiance", 0.25):
		_ray(player.global_position, face, 420.0, 26.0, amount * _m("sp_radiance"), Color(1.0, 0.95, 0.6))
	# spear
	if _m("sp_barbs") > 0.0:
		st.barbs = mini(st.barbs + 1, 3); st.barbs_t = _t + 3.0
	if _m("sp_reach") > 0.0 and player.global_position.distance_to(at) >= w._reach(w.def.range) * 0.65:
		bonus += _m("sp_reach"); tags.append("TIP")
	if _m("sp_gungnir") > 0.0 and _hits % 4 == 0:
		var o := _nearest(player.global_position, 600.0)
		var gd := (o.global_position - player.global_position).normalized() if o != null else face
		_ray(player.global_position, gd, 520.0, 24.0, amount * _m("sp_gungnir"), Color(0.75, 0.9, 1.0))
	# hammer
	if _m("sp_quake") > 0.0 and finisher and _ready_once("quake", 0.3):
		Fx.ring(par, at, 150.0, Color(0.9, 0.65, 0.35), 0.35)
		Fx.shake(player, 5.0, 0.15)
		_area(at, 150.0, amount * _m("sp_quake"), null, 260.0)
	if _m("sp_sunder") > 0.0:
		if _t <= st.sunder_t:
			bonus += st.sunder * _m("sp_sunder")
		else:
			st.sunder = 0
		st.sunder = mini(st.sunder + 1, 5); st.sunder_t = _t + 4.0
	# bow
	if _m("sp_split") > 0.0 and w.def.kind == "projectile":
		var sd := (at - player.global_position).normalized()
		for k in [-1, 1]:
			var dd := sd.rotated(deg_to_rad(32.0 * k))
			_shot(at + dd * 34.0, dd, amount * _m("sp_split"), Color(0.8, 1.0, 0.7), 0)
	if _m("sp_mark") > 0.0:
		if _t <= st.mark_t:
			bonus += _m("sp_mark"); tags.append("MARKED")
		if crit:
			st.mark_t = _t + 4.0
	if _m("sp_plague") > 0.0:
		st.plague_t = _t + 4.0
	# gun
	if _m("sp_bolt") > 0.0 and _hits % 6 == 0:
		Fx.beam(par, at + Vector2(0, -260), Vector2.DOWN, 260.0, 7.0, Color(0.7, 0.85, 1.0), 0.2)
		Fx.ring(par, at, 90.0, Color(0.7, 0.85, 1.0), 0.3)
		_area(at, 90.0, amount * _m("sp_bolt"))
	if _m("sp_static") > 0.0:
		st.static += 1
		if st.static >= 5:
			st.static = 0
			bonus += _m("sp_static"); tags.append("DISCHARGE")
			Fx.ring(par, at, 40.0, Color(0.6, 0.8, 1.0), 0.25)
	# daggers
	if _m("sp_execute") > 0.0 and _health_frac(t) < 0.25:
		bonus += _m("sp_execute"); tags.append("EXECUTE")
	if _m("sp_mistletoe") > 0.0:
		var h = t.get("health")
		if h is Health and h.current + amount >= h.max_health - 0.5:
			bonus += _m("sp_mistletoe"); tags.append("MISTLETOE")
	if _m("sp_answer") > 0.0 and player.dash_since < 0.6 and _ready_once("answer", 0.7):
		bonus += _m("sp_answer"); tags.append("ANSWER")
		Fx.ring(par, at, 90.0, Color(0.95, 0.75, 1.0), 0.25)
		_area(at, 90.0, amount * _m("sp_answer"), t)
	# claws
	if _m("sp_frenzy") > 0.0:
		_frenzy = mini(_frenzy + 1, 5); _frenzy_t = 2.0
	if _m("sp_maul") > 0.0:
		_chain = _chain + 1 if t == _chain_t else 1
		_chain_t = t
		if _chain % 3 == 0:
			bonus += _m("sp_maul"); tags.append("REND")
	# sets and pairs
	var tip: bool = w.def.has("range") and player.global_position.distance_to(at) >= w._reach(w.def.range) * 0.65   # bows and guns have no reach
	var behind: bool = t is Enemy and (t as Enemy).is_behind(player.global_position)
	if _m("set_pendragon") > 0.0 and finisher:
		bonus += _m("set_pendragon"); tags.append("PENDRAGON")
	if _m("set_ravens") > 0.0:
		if _t <= (st.raven_t as float):
			bonus += _m("set_ravens")
		st.raven_t = _t + 3.0
	if _m("set_allfather") > 0.0 and tip:
		bonus += _m("set_allfather"); tags.append("ALLFATHER")
	if _m("set_thunderer") > 0.0 and _t - _special_t <= 5.0:
		bonus += _m("set_thunderer"); tags.append("THUNDER")
		Fx.beam(par, at + Vector2(0, -240), Vector2.DOWN, 240.0, 5.0, Color(0.65, 0.85, 1.0), 0.15)
	if _m("set_volley") > 0.0 and _hits % 3 == 0:
		var near: Array = get_tree().get_nodes_in_group("damageable").filter(func(e: Node) -> bool:
			return e.has_method("take_hit") and (e as Node2D).global_position.distance_to(player.global_position) <= 500.0)
		var from := player.global_position + Vector2(0, -20)
		for i in mini(int(_m("set_volley")), near.size()):
			var f := near[i] as Node2D
			_shot(from, (f.global_position + Vector2(0, -14) - from).normalized(), amount * 0.5, Color(0.85, 0.95, 1.0), 0)
	if _m("set_huntress") > 0.0 and player.global_position.distance_to(at) > 300.0:
		bonus += _m("set_huntress"); tags.append("HUNTRESS")
	if _m("set_firethief") > 0.0 and t is Enemy and (t as Enemy)._burn_t > 0.0:
		bonus += _m("set_firethief"); tags.append("FIRE-THIEF")
	if behind and _m("set_veil") > 0.0:
		player.health.heal(player.health.max_health * _m("set_veil"))
	if behind and _m("set_nyx") > 0.0:
		bonus += _m("set_nyx"); tags.append("NYX")
	if _m("set_berserk") > 0.0 and player.health.current < player.health.max_health * 0.5:
		bonus += _m("set_berserk"); tags.append("BERSERK")
	if _m("set_ulfhednar") > 0.0:
		bonus += _fury * _m("set_ulfhednar")
		if _fury >= 3: tags.append("FURY x%d" % _fury)
		_fury = mini(_fury + 1, 10); _fury_t = 3.0
	if _m("pair_thought") > 0.0:
		if _t - _special_t <= 3.0:
			bonus += _m("pair_thought"); tags.append("THOUGHT")
		w._special_cd = maxf(w._special_cd - 0.2, 0.0)
	if _m("pair_sunmoon") > 0.0 and player.velocity.length() < 10.0:
		bonus += _m("pair_sunmoon"); tags.append("SOL")
	if _m("pair_twins") > 0.0 and rng.randf() < _m("pair_twins"):
		bonus += 1.0; tags.append("TWIN")
	if bonus > 0.0 and is_instance_valid(t) and t.take_hit(amount * bonus, at):
		Fx.popup(par, at + Vector2(14, -40), "%s %d" % [" ".join(tags), int(round(amount * bonus))], Color(1.0, 0.7, 0.3))

## A foe died: Brahmastra-style bursts, the Chimera's fire, the plague passing on.
func _on_kill(t: Node2D, at: Vector2) -> void:
	var par := player.get_parent()
	if _m("sp_chimera") > 0.0:
		Fx.ring(par, at, 110.0, Color(1.0, 0.45, 0.15), 0.3)
		Fx.burst(par, at, Color(1.0, 0.5, 0.2), 10, 60.0)
		for e in get_tree().get_nodes_in_group("damageable"):
			var f := e as Node2D
			if f != t and f.global_position.distance_to(at) <= 110.0 and f.has_method("ignite"):
				f.ignite(_m("sp_chimera") * _scale(), 3.0)
	var st: Dictionary = _foe.get(t, {})
	if _m("sp_plague") > 0.0 and _t <= (st.get("plague_t", -9.0) as float):
		Fx.ring(par, at, 140.0, Color(0.6, 0.9, 0.3), 0.3)
		for e in get_tree().get_nodes_in_group("damageable"):
			var f := e as Node2D
			if f != t and f.global_position.distance_to(at) <= 140.0:
				_st(f).plague_t = _t + 4.0
	_foe.erase(t)

## Mjolnir: the special calls lightning down on the nearest foes.
func _on_special() -> void:
	_special_t = _t
	var n := int(_m("sp_storm"))
	if n <= 0:
		return
	var foes: Array = get_tree().get_nodes_in_group("damageable").filter(func(e: Node) -> bool:
		return e.has_method("take_hit") and (e as Node2D).global_position.distance_to(player.global_position) <= 420.0)
	foes.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
	var dmg: float = player.weapons._dmg()
	for i in mini(n, foes.size()):
		var f := foes[i] as Node2D
		Fx.beam(player.get_parent(), f.global_position + Vector2(0, -300), Vector2.DOWN, 300.0, 6.0, Color(0.65, 0.85, 1.0), 0.22)
		if f.take_hit(dmg, f.global_position) and f is Enemy and (f as Enemy).health.is_dead():
			_on_kill(f, f.global_position)

func _on_hit(t: Node2D, amount: float, crit: bool) -> void:
	var par := player.get_parent()
	if not is_instance_valid(t):
		return
	var at := t.global_position
	_hits += 1
	_specials(t, amount, crit, at)
	if _m("thunder") > 0.0 and rng.randf() < _m("thunder"):
		var o := _nearest(at, 280.0, t)
		if o != null and o.take_hit(amount * 0.6, at):
			Fx.beam(par, at + Vector2(0, -20), (o.global_position - at).normalized(), at.distance_to(o.global_position), 4.0, Color(0.6, 0.85, 1.0), 0.18)
			Fx.popup(par, o.global_position + Vector2(0, -30), str(int(round(amount * 0.6))), Color(0.6, 0.85, 1.0))
	if _m("echo") > 0.0 and rng.randf() < _m("echo"):
		get_tree().create_timer(0.12, false).timeout.connect(func() -> void:
			if is_instance_valid(t) and t.has_method("take_hit") and t.take_hit(amount * 0.5, at):
				Fx.slash(par, t.global_position, Vector2.RIGHT.rotated(rng.randf() * TAU), 30.0, 90.0, Color(0.9, 0.8, 1.0), 0.15)
				Fx.popup(par, t.global_position + Vector2(10, -24), "ECHO %d" % int(round(amount * 0.5)), Color(0.85, 0.75, 1.0)))
	var died: bool = t is Enemy and (t as Enemy).health.is_dead()
	if died:
		_on_kill(t, at)
	if died and _m("nova") > 0.0:
		var dmg := _m("nova") * (1.0 + _m("damage"))
		Fx.ring(par, at, 95.0, Color(1.0, 0.6, 0.25), 0.3)
		for n in get_tree().get_nodes_in_group("damageable"):
			var e := n as Node2D
			if e != t and e.global_position.distance_to(at) <= 95.0 and e.has_method("take_hit"):
				e.take_hit(dmg, at)

func _nearest(from: Vector2, within: float, skip: Node2D = null) -> Node2D:
	var best: Node2D = null
	var bd := within
	for n in get_tree().get_nodes_in_group("damageable"):
		var e := n as Node2D
		if e == skip or not e.has_method("take_hit") or (e is Enemy and (e as Enemy).health.is_dead()):
			continue
		var d := e.global_position.distance_to(from)
		if d < bd:
			bd = d
			best = e
	return best

## Bleeds and plague tick twice a second; the Sudarshana disc cuts what it passes.
func _tick_specials(delta: float) -> void:
	_frenzy_t -= delta
	_fury_t -= delta
	if _fury_t <= 0.0:
		_fury = 0
	if _m("pair_sunmoon") > 0.0 and player.velocity.length() >= 10.0:   # Mani: moving heals
		player.health.heal(player.health.max_health * 0.01 * delta)
	if _frenzy_t <= 0.0:
		_frenzy = 0
	_dot_tick -= delta
	if _dot_tick <= 0.0:
		_dot_tick = 0.5
		for t in _foe.keys():
			if not is_instance_valid(t):
				_foe.erase(t)
				continue
			var st: Dictionary = _foe[t]
			var dps := 0.0
			if _t <= (st.barbs_t as float):
				dps += st.barbs * _m("sp_barbs")
			if _t <= (st.plague_t as float):
				dps += _m("sp_plague")
			if dps > 0.0 and (t as Node2D).take_hit(dps * 0.5 * _scale(), (t as Node2D).global_position):
				Fx.popup(player.get_parent(), (t as Node2D).global_position + Vector2(-12, -34), str(int(round(dps * 0.5 * _scale()))), Color(0.8, 0.4, 0.4) if st.barbs > 0 else Color(0.6, 0.9, 0.3))
				if t is Enemy and (t as Enemy).health.is_dead():
					_on_kill(t, (t as Node2D).global_position)
	if _m("sp_chakra") > 0.0:
		var cp := global_position + chakra_pos()
		for e in get_tree().get_nodes_in_group("damageable"):
			var f := e as Node2D
			if f.global_position.distance_to(cp) <= 30.0 and f.has_method("take_hit") and _ready_once("chakra%d" % f.get_instance_id(), 0.4):
				if f.take_hit(_m("sp_chakra") * _scale(), cp):
					Fx.slash(player.get_parent(), f.global_position, Vector2.RIGHT.rotated(_t * 4.0), 24.0, 80.0, Color(1.0, 0.85, 0.4), 0.12)

func chakra_pos() -> Vector2:
	return Vector2(cos(_t * 4.0) * 72.0, -20.0 + sin(_t * 4.0) * 40.0)

func _process(delta: float) -> void:
	_t += delta
	_tick_specials(delta)
	var n := ghosts()
	_ghost_cd.resize(n)
	for i in n:
		_ghost_cd[i] -= delta
		if _ghost_cd[i] > 0.0:
			continue
		var gp := global_position + ghost_pos(i)
		var tgt := _nearest(gp, GHOST_RANGE)
		if tgt == null:
			continue
		_ghost_cd[i] = GHOST_RATE
		var d := (tgt.global_position + Vector2(0, -16) - gp).normalized()
		var dmg := GHOST_DMG * (1.0 + _m("damage"))
		Projectile.spawn(player.get_parent(), gp, d * 460.0, dmg, ghost_color, false, 0,
			func(h: Node2D, a: float) -> void: h.take_hit(a, gp))
	queue_redraw()

func _draw() -> void:
	if _m("sp_chakra") > 0.0:   # Sudarshana: a spinning toothed disc
		var cp := chakra_pos()
		draw_circle(cp, 15.0, Color(1.0, 0.8, 0.3, 0.25))
		var pts := PackedVector2Array()
		for k in 16:
			pts.append(cp + Vector2.RIGHT.rotated(_t * 14.0 + k * TAU / 16.0) * (11.0 if k % 2 == 0 else 7.0))
		draw_colored_polygon(pts, Color(1.0, 0.85, 0.4))
		draw_circle(cp, 3.0, Color(1, 1, 1))
	for i in ghosts():   # a hooded spirit: soft glow, head, a tail that wisps away
		var p := ghost_pos(i)
		var c := ghost_color
		for k in 4:
			draw_circle(p, 26.0 - k * 5.0, Color(c.r, c.g, c.b, 0.05 + k * 0.03))
		var sway := sin(_t * 3.0 + i) * 4.0
		draw_colored_polygon(PackedVector2Array([p + Vector2(-11, -4), p + Vector2(11, -4), p + Vector2(7 + sway, 18), p + Vector2(sway * 1.6, 30), p + Vector2(-7 + sway, 18)]), Color(c.r, c.g, c.b, 0.45))
		draw_circle(p + Vector2(0, -9), 9.0, Color(c.r, c.g, c.b, 0.7))
		draw_circle(p + Vector2(-3, -10), 1.8, Color(1, 1, 1, 0.95))
		draw_circle(p + Vector2(3, -10), 1.8, Color(1, 1, 1, 0.95))
