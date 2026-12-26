class_name Ally
extends CharacterBody2D
## A summon or pet fighting for the hero: one class, driven by a HelpersData.ALLIES row.
## It has health (foes attack it, shots and blasts hit it), picks the nearest foe, moves, attacks, and dies or
## times out. ai: melee (walk up and strike), ranged (keep distance, shoot), charger (dash in, heavy hit), support (curse and drain).

signal gone(a: Ally)

var kind: String = ""
var def: Dictionary = {}
var player: Player
var health: Health
var life: float = -1.0          ## seconds left; -1 = until killed
var _cd: float = 0.5
var was: Vector2 = Vector2.ZERO
var _stride: float = 0.0
var _t: float = 0.0
var _target: Node2D = null
var _dash_t: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _hurt_flash: float = 0.0

static func spawn(parent: Node, at: Vector2, kind_id: String, hero: Player, dur: float) -> Ally:
	var a := Ally.new()
	a.kind = kind_id
	a.def = HelpersData.ALLIES[kind_id]
	a.player = hero
	a.life = dur
	a.position = at
	parent.add_child(a)
	return a

func _ready() -> void:
	if def.ai != "stand": add_to_group("ally")      # that one is a part of him: nobody goes for it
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
func power(_at: Node2D = null) -> float:
	var his := player.weapons.second() / 14.0 * player.legend.swell("shadow") if player != null and player.legend != null else 1.0
	return (def.dmg as float) * his * (1.0 + _m("minion_dmg"))

func _die() -> void:
	remove_from_group("ally")
	Fx.burst(get_parent(), global_position, def.color as Color, 8, 30.0)
	gone.emit(self)
	queue_free()

## The nearest foe; one that others of them already fight counts as farther away, so that ten do not fall on one.
func _nearest_foe() -> Node2D:
	var best: Node2D = null
	var bd := 900.0
	for e in get_tree().get_nodes_in_group("enemy"):
		var n := e as Node2D
		var d := n.global_position.distance_to(global_position)
		if d >= 900.0: continue
		for a in player.helpers.allies: if a != self and is_instance_valid(a) and is_instance_valid(a._target) and a._target == n: d = minf(d + 130.0, 890.0)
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
	if def.ai == "stand": return _stand(delta)
	if _target == null or not is_instance_valid(_target) or not _target.is_in_group("enemy"):
		_target = _nearest_foe()
	var spd := (def.speed as float) * (1.0 + _m("minion_ms"))
	if _target == null:   # no foe: follow the hero
		var home := player.global_position + Vector2(cos(_t + get_instance_id()) * 60.0, -30.0 + sin(_t * 1.3) * 20.0)
		velocity = (home - global_position).limit_length(spd) if home.distance_to(global_position) > 40.0 else Vector2.ZERO
	else:
		_fight(delta, spd)
	for a in player.helpers.allies:      # they keep off each other's toes
		if a == self or not is_instance_valid(a) or a.def.ai == "stand": continue
		var off: Vector2 = global_position - (a as Ally).global_position
		if off.length() < 64.0: velocity += (off.normalized() if off.length() > 1.0 else Vector2.from_angle(get_instance_id())) * (64.0 - off.length()) * 7.0
	if _dash_t > 0.0:
		_dash_t -= delta
		velocity = _dash_dir * spd * 3.0
	move_and_slide()
	var rm := get_parent() as Room
	if rm != null:
		position = position.clamp(rm.bounds.position + Vector2(20, 60), rm.bounds.end - Vector2(20, 20))
	if not Stage.smooth: queue_redraw()

var _blows: int = 0      ## stand: how many it has still to strike
var _puff: float = 0.0

func _stand(delta: float) -> void:
	var side := Vector2(-1.0 if player.facing.x >= 0.0 else 1.0, 0.0)
	var home := player.global_position + side * 40.0 + Vector2(0, -12.0)
	var near := func(t: Node2D) -> bool: return is_instance_valid(t) and t.is_in_group("enemy") and not (t as Enemy).asleep and t.global_position.distance_to(player.global_position) < (def.range as float)
	if _target == null or not near.call(_target):
		_target = null
		_blows = 0
		var bd := def.range as float
		for t in player.weapons._targets():
			if near.call(t) and t.global_position.distance_to(global_position) < bd:
				bd = t.global_position.distance_to(global_position)
				_target = t
	if def.has("gift"): _give(delta)
	var to := home
	if def.get("throws", false):
		if _target != null and _cd <= 0.0:
			_cd = (def.rate as float) / (1.0 + _m("minion_as"))
			_throw()
	elif _target != null and (_cd <= 0.0 or _blows > 0):
		var way := (_target.global_position - player.global_position).normalized()
		to = _target.global_position - way * ((_target as Enemy).hit_radius + 34.0)
		if _blows == 0 and global_position.distance_to(to) < 26.0: _blows = def.blows as int
		if _blows > 0:
			_beat -= delta
			if _beat <= 0.0:
				_beat = def.beat as float
				_blows -= 1
				_strike(_target)
				if _blows == 0: _cd = (def.rate as float) / (1.0 + _m("minion_as"))
	var go := (to - global_position)
	velocity = go.limit_length((def.speed as float) * delta) / maxf(delta, 0.001) if go.length() > 2.0 else Vector2.ZERO
	global_position += velocity * delta
	_puff -= delta
	if _puff <= 0.0 and Fx.solid(get_parent()) != null:
		_puff = 0.05
		Spells.now.puff(def.el as String, global_position + Vector2(randf_range(-18, 18), 2), randf_range(14.0, 80.0), 24.0, def.color as Color)
	if not Stage.smooth: queue_redraw()

## Its great power. "undo" waits for a blow (undo), the others go off by themselves once foes are near.
var _gift_t: float = 1.5
func gift_every() -> float: return (def.gift_s as float) / (1.0 + _m("stand"))

func _give(delta: float) -> void:
	_gift_t = maxf(_gift_t - delta, 0.0)
	if _gift_t > 0.0 or def.gift == "undo" or _target == null: return
	if def.gift == "click" and not player.weapons._targets().any(func(t: Node2D) -> bool: return t is Enemy and (t as Enemy).status.has("brand_burst")): return
	_gift_t = gift_every()
	var c: Color = def.color
	var at := player.global_position
	var sp := Fx.solid(get_parent())
	match def.gift as String:
		"stop":
			TimeStop.begin(get_parent(), 3.0)
			_gift_t += 3.0
		"click": player.skills.pop()
		"skip":      # the page is turned: what they would have done to him did not happen, what he did to them did
			player.health.grace(2.5)
			player.skills.cool("*", 3.0)
			player.skills.area(at, 440.0, {"mult": 12.0, "sway": "stun chill", "el": "frost", "proc": true, "coef": 0.0, "id": "stand"})
			if sp != null: for t in player.weapons._targets(): if t.global_position.distance_to(at) < 440.0: sp.gate(t.global_position, 60.0, c)
	Fx.ring(get_parent(), at, 460.0, c, 0.6)
	Fx.popup(get_parent(), at + Vector2(0, -120), {"stop": "TIME STANDS STILL", "click": "CLICK", "skip": "THE PAGE IS TURNED"}[def.gift], c.lightened(0.3), true)
	Fx.shake(player, 6.0, 0.25)

## A blow is about to hurt him: it never did, and whoever struck it is struck. True: so it was.
func undo(from: Vector2) -> bool:
	if def.get("gift", "") != "undo" or _gift_t > 0.0: return false
	_gift_t = gift_every()
	var c: Color = def.color
	player.health.grace(0.35)
	player.health.heal(player.health.max_health * 0.03)
	Fx.popup(get_parent(), player.global_position + Vector2(0, -110), "IT NEVER HAPPENED", c, true)
	Fx.ring(get_parent(), player.global_position, 90.0, c, 0.4)
	var best: Node2D = null
	for t in player.weapons._targets(): if t.global_position.distance_to(from) < 260.0 and (best == null or t.global_position.distance_to(from) < best.global_position.distance_to(from)): best = t
	if best != null:
		if Fx.solid(get_parent()) != null: Spells.now.beam(player.global_position, 60.0, best.global_position, 40.0, 9.0, c, 0.3)
		player.skills.hit(best, {"mult": 14.0, "sway": "stun weak", "el": "arcane", "proc": true, "coef": 0.0, "id": "stand"}, player.global_position)
	return true

var _beat: float = 0.0
## A bolt that finds its way.
func _throw() -> void:
	var d := (_target.global_position - global_position).normalized()
	var p := Projectile.spawn(get_parent(), global_position + d * 16.0, d.rotated(randf_range(-0.7, 0.7)) * 640.0, power(), def.color as Color, false, 0, func(t: Node2D, amount: float) -> void: t.take_hit(amount, global_position))
	p.lift = 60.0
	p.seek = 8.0
	p.life = 1.3
	p.look = "letter"

func _fight(_delta: float, spd: float) -> void:
	var to := _target.global_position - global_position
	var d := to.length()
	var rate := (def.rate as float) / (1.0 + _m("minion_as"))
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
	if def.has("sway"): player.skills.sway(t, {"sway": def.sway, "col": def.color})
	if def.has("bombs"): player.skills.sway(t, {"sway": "brand", "brand": "burst", "id": "stand", "worth": 2.0, "col": def.color})      # whoever it touches is one
	if def.has("mend"): player.health.heal(player.health.max_health * (def.mend as float))
	var solid := Fx.solid(get_parent()) != null
	if def.ai == "stand" and solid:
		var d := (t.global_position - global_position).normalized()
		Spells.now.fist(global_position + d * 6.0 + d.orthogonal() * randf_range(-22, 22), d, 62.0 if not def.has("wide") else 90.0, def.color as Color, 0.55)
	if def.has("wide"):
		if solid: Spells.now.impact(t.global_position, def.wide as float, def.color as Color, def.ai != "stand", "frost" if def.ai == "stand" else "")
		for o in player.weapons._targets():
			if o != t and WeaponController.gap(o, t.global_position) < (def.wide as float) and o.take_hit(power(o) * 0.7, global_position): player.skills.sway(o, {"sway": def.sway})
	if def.has("leaps"):
		var near := player.weapons._targets().filter(func(o: Node2D) -> bool: return o != t and o.global_position.distance_to(t.global_position) < 200.0)
		for o in near.slice(0, def.leaps as int):
			if solid: Spells.now.beam(t.global_position, 40.0, (o as Node2D).global_position, 40.0, 5.0, def.color as Color, 0.12, 24.0)
			o.take_hit(power(o) * 0.6, global_position)
	if def.has("knock") and t.has_method("knockback"):
		t.knockback((t.global_position - global_position).normalized() * (def.knock as float))
		if t is Enemy and not t is Boss and (t as Enemy).state == "tele":   # the hound's bite breaks a wind-up
			(t as Enemy).state = "move"
			(t as Enemy).cd = maxf((t as Enemy).cd, 0.6)
	if def.get("curse", false) and t is Enemy:
		(t as Enemy).add_status("curse", 0.10, 4.0)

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
		return
	Projectile.spawn(get_parent(), global_position + dir * 10.0, dir * 520.0, power(), def.color as Color, false, pierce,
		func(t: Node2D, amount: float) -> void:
			if t.take_hit(amount, global_position):
				if def.get("mark", false) and t is Enemy:
					(t as Enemy).add_status("mark", 0.10, 3.0))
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
	var model: String = player.look_body() if kind in ["double", "spirit", "abbot"] and player != null else ("spider" if kind == "loom_mother" else (kind if Puppets.has(kind) else "elemental") if def.ai == "stand" else def.get("model", kind) as String)   # a second him, or a master who looked like him: his body, his arms, whatever he wears now
	var crowd := player.helpers.allies.size() if player != null else 1      # ten masters: each is posed every third frame, and glides on every one
	var holds := crowd > 4 and (Engine.get_process_frames() + get_index()) % (3 if crowd > 7 else 2) != 0
	if Puppets.has(model):
		var it := Puppets.one(self).body(self, model)
		var own: bool = it.get("own", false)
		var twin := kind in ["double", "spirit", "abbot"] and player != null and not it.is_empty()
		var close: bool = def.ai in ["melee", "charger"]
		var blow: Array = (["Blow", 0.0, 0.55, 0.9] if close else ["Call", 0.0, 0.66, 1.1]) if own else (CreatureArt.SWORD if close else CreatureArt.BOLT)
		var clip := "Idle"
		var at := _t
		if twin:
			var moves: Dictionary = player.moves()
			if not holds: player.dress_body(Puppets.one(self), it)
			it["wind"] = clampf(velocity.length() / 385.0, 0.0, 1.0)
			clip = moves.idle
			blow = moves.combo[int(_t / (def.rate as float)) % (moves.combo as Array).size()]
		var to := velocity
		if def.ai == "stand": return _draw_stand(it, bob)
		var since := (def.rate as float) - _cd
		if _target != null and is_instance_valid(_target) and since < 0.3:   # the blow has just landed: he follows it through
			clip = blow[0]
			at = lerpf(blow[2], blow[3], since / 0.3)
			to = _target.global_position - global_position
		elif velocity.length() > 10.0:
			clip = "Walk" if own or velocity.length() < 90.0 else "Jog_Fwd"
			at = _stride
		var tall := Player.HERO3_H * 0.96 * (def.get("tall", 1.0) as float) if twin else (r * 2.7 if model == "spider" else r * 3.9)
		if not Puppets.show_on(self, self, model, clip, at, to, tall, Vector2(0, bob + (lift + r if fly else 4.0)), _t, Color(3, 3, 3) if _hurt_flash > 0.0 else (Color(2.0, 1.6, 0.85, 0.44) if kind in ["spirit", "abbot"] else Color(1.4, 1.2, 0.85, 0.8) if twin else Color(0.75, 1.25, 1.9, 0.82) if kind == "hound" else def.get("tint", Color.WHITE) as Color), 1, holds).is_empty():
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

## Tall as a man and a half, half seen, its feet off the floor: fists too fast to follow, or arms open while it waits.
func _draw_stand(it: Dictionary, bob: float) -> void:
	var fights: bool = _blows > 0 or (def.get("throws", false) and _cd > (def.rate as float) * 0.4)
	var to := _target.global_position - global_position if _target != null and is_instance_valid(_target) and velocity.length() < 900.0 else (velocity if velocity.length() > 60.0 and _target != null else player.facing)
	var c := def.color as Color
	var tint := Color(0.2 + c.r * 0.95, 0.2 + c.g * 0.95, 0.2 + c.b * 0.95, 0.84)
	it["wind"] = 0.5
	var clip := "Breath" if def.has("wide") else "Flurry"
	var at := fposmod(_t * 1.9, 0.25) if clip == "Flurry" else 0.42
	if not fights:
		clip = "Palm" if _target != null else "Idle"
		at = 0.02 if _target != null else _t
	if Puppets.has(kind): tint = Color(1.12, 1.12, 1.16, 0.9)      # it has a body, and colours, of its own
	Puppets.show_on(self, self, kind if Puppets.has(kind) else "elemental", clip, at, to, Player.HERO3_H * 1.42, Vector2(0, bob - 22.0), _t, tint)
	_draw_bars(Vector2(0, -60), 60.0, c)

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
