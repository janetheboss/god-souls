class_name RelicEffects
extends Node2D
## What relics do beyond plain stats, read from the player's mods every hit:
##   thunder  chance a landed hit leaps as lightning to the nearest other foe (60% damage)
##   echo     chance a landed hit strikes again a moment later (50% damage)
##   nova     a foe killed by your hit bursts, hurting foes around it for this much
##   ghost    spirits (a full set's bonus) that float beside you and shoot the nearest foe
## Child of the Player, so the spirits follow him. Uses take_hit directly so effects never chain into each other.

const GHOST_DMG := 9.0
const GHOST_RATE := 1.1
const GHOST_RANGE := 430.0

var player: Player
var rng := RandomNumberGenerator.new()
var ghost_color := Color(0.6, 0.85, 1.0)
var _ghost_cd: Array[float] = []
var _t: float = 0.0

func _ready() -> void:
	rng.randomize()
	z_index = 2
	player.weapons.hit_landed.connect(_on_hit)

func _m(stat: String) -> float:
	return player.mods.total(stat)

func ghosts() -> int:
	return int(_m("ghost"))

func ghost_pos(i: int) -> Vector2:
	var a := _t * 1.3 + TAU * i / maxf(ghosts(), 1)
	return Vector2(cos(a) * 46.0, -70.0 + sin(a * 2.0) * 8.0)

func _on_hit(t: Node2D, amount: float, _crit: bool) -> void:
	var par := player.get_parent()
	if not is_instance_valid(t):
		return
	var at := t.global_position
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

func _process(delta: float) -> void:
	_t += delta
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
