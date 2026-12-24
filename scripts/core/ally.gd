class_name Ally
extends CharacterBody2D
## A summon or pet fighting for the hero: one class, driven by a SetMechanicsData.ALLIES row.
## It has health (foes attack it, shots and blasts hit it), picks the nearest foe, moves, attacks, and dies or
## times out. ai: melee (walk up and strike), ranged (keep distance, shoot), charger (dash in, heavy hit), support (curse and drain).

signal gone(a: Ally)

var kind: String = ""
var def: Dictionary = {}
var owner_set: String = ""
var player: Player
var health: Health
var life: float = -1.0          ## seconds left; -1 = a pet, lives until killed
var dmg_bonus: float = 0.0      ## the set's own extra (ultimate, Pack Bond), on top of the hero's minion_dmg
var rate_bonus: float = 0.0
var army: bool = false          ## called by an ultimate: does not count against the summon cap
var boss_bonus: float = 0.0     ## extra damage against bosses (Demon Sovereign 4)
var _cd: float = 0.5
var was: Vector2 = Vector2.ZERO
var _stride: float = 0.0
var _t: float = 0.0
var _target: Node2D = null
var _dash_t: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _hurt_flash: float = 0.0

static func spawn(parent: Node, at: Vector2, kind_id: String, hero: Player, set_id: String, dur: float) -> Ally:
	var a := Ally.new()
	a.kind = kind_id
	a.def = SetMechanicsData.ALLIES[kind_id]
	a.player = hero
	a.owner_set = set_id
	a.life = dur
	a.position = at
	parent.add_child(a)
	return a

func _ready() -> void:
	add_to_group("ally")
	Stage.actor(self)
	z_index = 3
	collision_layer = 0
	collision_mask = 0
	health = Health.new()
	health.max_health = (def.hp as float) * (1.0 + _m("minion_hp")) * (player.health.max_health / 100.0 if player != null else 1.0)   # as his own life grows
	health.hit_invuln_time = 0.25
	add_child(health)
	health.died.connect(_die)
	Fx.ring(get_parent(), global_position, (def.size as float) * 2.5, def.color as Color, 0.35)
	Sfx.play("special_" + (player.weapons.weapon_id if player != null and player.weapons != null else "sword"))

func _m(stat: String) -> float:
	return player.mods.total(stat) if player != null else 0.0

func hurt(amount: float, _from: Vector2) -> bool:
	var rm := get_parent() as Room
	if not health.take_damage(amount * (rm.threat if rm != null else 1.0)):
		return false
	_hurt_flash = 0.15
	return true

## ALLIES gives its damage for a hero whose plain blows deal 14 a second; it grows with his.
func power(t: Node2D = null) -> float:
	var his := player.weapons.second() / 14.0 * player.legend.swell("shadow") if player != null and player.legend != null else 1.0
	return (def.dmg as float) * his * (1.0 + _m("minion_dmg") + dmg_bonus) * (1.0 + boss_bonus if t is Boss else 1.0)

func _die() -> void:
	remove_from_group("ally")
	Fx.burst(get_parent(), global_position, def.color as Color, 8, 30.0)
	gone.emit(self)
	queue_free()

func _nearest_foe() -> Node2D:
	var best: Node2D = null
	var bd := 900.0
	for e in get_tree().get_nodes_in_group("enemy"):
		var n := e as Node2D
		var d := n.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = n
	return best

func _process(delta: float) -> void:
	_stride += delta * velocity.length() / 150.0
	if Stage.smooth: queue_redraw()

func _physics_process(delta: float) -> void:
	was = global_position
	_t += delta
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	if life > 0.0:
		life -= delta
		if life <= 0.0:
			_die()
			return
	_cd -= delta
	if _target == null or not is_instance_valid(_target) or not _target.is_in_group("enemy"):
		_target = _nearest_foe()
	var spd := (def.speed as float) * (1.0 + _m("minion_ms"))
	if _target == null:   # no foe: follow the hero
		var home := player.global_position + Vector2(cos(_t + get_instance_id()) * 60.0, -30.0 + sin(_t * 1.3) * 20.0)
		velocity = (home - global_position).limit_length(spd) if home.distance_to(global_position) > 40.0 else Vector2.ZERO
	else:
		_fight(delta, spd)
	if _dash_t > 0.0:
		_dash_t -= delta
		velocity = _dash_dir * spd * 3.0
	move_and_slide()
	var rm := get_parent() as Room
	if rm != null:
		position = position.clamp(rm.bounds.position + Vector2(20, 60), rm.bounds.end - Vector2(20, 20))
	if not Stage.smooth: queue_redraw()

func _fight(_delta: float, spd: float) -> void:
	var to := _target.global_position - global_position
	var d := to.length()
	var rate := (def.rate as float) / (1.0 + _m("minion_as") + rate_bonus)
	match def.ai as String:
		"melee", "charger":
			if WeaponController.gap(_target, global_position) > (def.range as float):
				velocity = to.normalized() * spd
				if def.ai == "charger" and _cd <= 0.0 and d < 220.0 and _dash_t <= 0.0:
					_dash_t = 0.22   # the charge: a short burst at the foe
					_dash_dir = to.normalized()
			else:
				velocity = Vector2.ZERO
				if _cd <= 0.0:
					_cd = rate
					_strike(_target)
		"ranged", "support":
			var pref := (def.range as float) * 0.7
			velocity = to.normalized() * spd if d > pref + 30.0 else (-to.normalized() * spd * 0.6 if d < pref - 80.0 else Vector2.ZERO)
			if _cd <= 0.0 and d < (def.range as float):
				_cd = rate
				_shoot(to.normalized())

func _strike(t: Node2D) -> void:
	if not t.has_method("take_hit") or not t.take_hit(power(t), global_position):
		return
	Fx.burst(get_parent(), t.global_position, def.color as Color, 4, 16.0)
	if def.has("knock") and t.has_method("knockback"):
		t.knockback((t.global_position - global_position).normalized() * (def.knock as float))
		if t is Enemy and not t is Boss and (t as Enemy).state == "tele":   # the hound's bite breaks a wind-up
			(t as Enemy).state = "move"
			(t as Enemy).cd = maxf((t as Enemy).cd, 0.6)
	if def.get("curse", false) and t is Enemy:
		(t as Enemy).add_status("curse", 0.10, 4.0)
	_landed(t)

func _shoot(dir: Vector2) -> void:
	var pierce: int = def.get("pierce", 0) as int
	if def.ai == "support":   # Succubus: curses the foe (it takes more damage) and drains it, healing the summons around
		if _target is Enemy:
			(_target as Enemy).add_status("curse", 0.15, 4.0)
		if _target.take_hit(power(_target), global_position):
			Fx.beam(get_parent(), global_position, dir, global_position.distance_to(_target.global_position), 3.0, def.color as Color, 0.18)
			for a in get_tree().get_nodes_in_group("ally"):
				var al := a as Ally
				if al != null and al.global_position.distance_to(global_position) < 200.0:
					al.health.heal(power() * 0.5)
			_landed(_target)
		return
	Projectile.spawn(get_parent(), global_position + dir * 10.0, dir * 520.0, power(), def.color as Color, false, pierce,
		func(t: Node2D, amount: float) -> void:
			if t.take_hit(amount, global_position):
				if def.get("mark", false) and t is Enemy:
					(t as Enemy).add_status("mark", 0.10, 3.0)
				_landed(t))
	if def.get("hole", false) and _target != null and randf() < 0.35:   # Void Lord: a small black hole pulls foes and hurts them
		_black_hole(_target.global_position)

func _black_hole(at: Vector2) -> void:
	Fx.ring(get_parent(), at, 70.0, def.color as Color, 0.5)
	for e in get_tree().get_nodes_in_group("enemy"):
		var n := e as Node2D
		if n.global_position.distance_to(at) < 90.0:
			n.take_hit(power() * 0.6, at)
			if n.has_method("knockback") and not n is Boss:
				n.knockback((at - n.global_position).normalized() * 220.0)

## Lets the set count kills (Soul Energy refunds, Demon heals).
func _landed(t: Node2D) -> void:
	if t.get("health") != null and (t.get("health") as Health).is_dead() and player != null and player.set_fx != null:
		player.set_fx.on_minion_kill(self, t)

func _draw() -> void:
	var c: Color = def.color as Color
	if _hurt_flash > 0.0:
		c = Color.WHITE
	var r: float = def.size as float
	var bob := sin(_t * 6.0) * (4.0 if def.get("fly", false) else 1.5)
	var lift := -r * (2.2 if def.get("fly", false) else 1.0)
	draw_circle(Vector2(0, 2), r * 0.9, Color(0, 0, 0, 0.3))   # shadow
	var body := Vector2(0, lift + bob)
	var fly: bool = def.get("fly", false)
	var model := "hero" if kind == "double" else ("spider" if kind == "loom_mother" else kind)   # a second him: his body, his arms, whatever he wears now
	if Puppets.has(model):
		var it := Puppets.one(self).body(self, model)
		var own: bool = it.get("own", false)
		var twin := kind == "double" and player != null and not it.is_empty()
		var close: bool = def.ai in ["melee", "charger"]
		var blow: Array = (["Blow", 0.0, 0.55, 0.9] if close else ["Call", 0.0, 0.66, 1.1]) if own else (CreatureArt.SWORD if close else CreatureArt.BOLT)
		var clip := "Idle"
		var at := _t
		if twin:
			var moves: Dictionary = Player.MOVES3[player.weapons.weapon_id]
			player.dress_body(Puppets.one(self), it)
			it["wind"] = clampf(velocity.length() / 385.0, 0.0, 1.0)
			clip = moves.idle
			blow = moves.combo[int(_t / (def.rate as float)) % (moves.combo as Array).size()]
		var to := velocity
		var since := (def.rate as float) - _cd
		if _target != null and is_instance_valid(_target) and since < 0.3:   # the blow has just landed: he follows it through
			clip = blow[0]
			at = lerpf(blow[2], blow[3], since / 0.3)
			to = _target.global_position - global_position
		elif velocity.length() > 10.0:
			clip = "Walk" if own or velocity.length() < 90.0 else "Jog_Fwd"
			at = _stride
		var tall := Player.HERO3_H * 0.96 if twin else (r * 2.7 if model == "spider" else r * 3.9)
		if not Puppets.show_on(self, self, model, clip, at, to, tall, Vector2(0, bob + (lift + r if fly else 4.0)), _t, Color(3, 3, 3) if _hurt_flash > 0.0 else (Color(1.4, 1.2, 0.85, 0.8) if twin else Color(1, 1, 1, 0.82 if army else 1.0))).is_empty():
			_draw_bars(Vector2(0, (lift + r if fly else 4.0) - tall * 0.5), tall * 0.5, c)
			return
	var tex := WeaponArt._load("res://art/allies/real/%s.png" % model)   # tools/comfy/gen_foes.py, facing right
	if tex == null:
		tex = WeaponArt._load("res://art/allies/%s.png" % kind)
	if tex != null:
		var hgt := r * 3.6
		var wid := hgt * tex.get_width() / float(tex.get_height())
		var face := -1.0 if (velocity.x < -5.0 or (velocity.x <= 5.0 and _target != null and is_instance_valid(_target) and _target.global_position.x < global_position.x)) else 1.0
		var tint := Color(1, 1, 1) if _hurt_flash <= 0.0 else Color(3, 3, 3)
		if army:
			tint.a = 0.82   # an ultimate's army is spectral
		draw_set_transform(Vector2(0, bob + (lift + r if def.get("fly", false) else 4.0)), 0.0, Vector2(face, 1.0))
		draw_texture_rect(tex, Rect2(-wid * 0.5, -hgt, wid, hgt), false, tint)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		body = Vector2(0, (lift + r if def.get("fly", false) else 4.0) - hgt * 0.5)
		_draw_bars(body, hgt * 0.5, c)
		return
	draw_circle(body, r, Color(c.r * 0.35, c.g * 0.35, c.b * 0.35, 0.95))
	draw_circle(body, r * 0.78, Color(c.r, c.g, c.b, 0.85))
	draw_arc(body, r + 3.0, 0.0, TAU, 24, Color(c.r, c.g, c.b, 0.45), 2.0)   # spectral rim
	var look := signf(velocity.x) if absf(velocity.x) > 5.0 else 1.0
	draw_circle(body + Vector2(r * 0.35 * look, -r * 0.2), r * 0.16, Color(1, 0.95, 0.7))   # eye
	_draw_bars(body, r, c)

## The time left (a summon's ring) and health above it once hurt.
var _barred: bool = false   ## Auras shows both
func _draw_bars(body: Vector2, r: float, c: Color) -> void:
	if Fx.solid(get_parent()) != null:
		if not _barred:
			_barred = true
			Auras.helper(self, Spells.now)
		return
	if life > 0.0:
		var k := clampf(life / maxf(def.get("dur", 15.0) as float, 0.1), 0.0, 1.0)
		draw_arc(body, r + 6.0, -PI / 2, -PI / 2 + TAU * k, 24, Color(1, 1, 1, 0.35), 1.5)
	var fr := health.current / health.max_health
	if fr < 1.0:
		draw_rect(Rect2(-r, body.y - r - 10, r * 2.0, 3), Color(0.1, 0.05, 0.05))
		draw_rect(Rect2(-r, body.y - r - 10, r * 2.0 * fr, 3), c)
