class_name Ally
extends CharacterBody2D
## A summon or pet fighting for the hero: one class, driven by a HelpersData.ALLIES row.
## It has health (foes attack it, shots and blasts hit it), stays about the hero, picks the nearest foe there, walks round the walls to it, attacks, and dies or
## times out. ai: melee (walk up and strike), ranged (keep distance, shoot), charger (dash in, heavy hit), support (curse and drain).
## What its body does meanwhile is read from the same numbers (_act, by HelpersData.MOVES): a blow is drawn back while _cd runs out, so nothing waits for it.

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
const COME_S := 0.5             ## so long it is on its way, and does nothing else
var moves: Dictionary = {}
var _n: int = 0                 ## blows struck: each is another movement
var _pace: float = 2.9          ## its gait's own speed, in heights a second
var _tall: float = 50.0
var _feet: Vector2 = Vector2.ZERO      ## where it was drawn last, from its place
var _tint: Color = Color.WHITE
var _side: float = 1.0          ## from there it comes
var _calm: float = 0.0          ## seconds without a foe, standing
var _flinch: float = 0.0
const LEASH := 520.0            ## px from the hero: whoever is farther off is no business of theirs
const STEPS := 13               ## nor whoever is farther on foot, behind a wall
const STRAY := 760.0            ## px: left behind so far, it comes to him anew
const LOOK_S := 0.3             ## seconds between two looks round for the nearest
var _look: float = 0.0
var _way := Mover.new()         ## round the corners

static func spawn(parent: Node, at: Vector2, kind_id: String, hero: Player, dur: float) -> Ally:
	var a := Ally.new()
	a.kind = kind_id
	a.def = HelpersData.ALLIES[kind_id]
	a.moves = HelpersData.moves(kind_id)
	a._side = -1.0 if randf() < 0.5 else 1.0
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
	collision_mask = 8      # rock, and nothing else, whatever it is and however it moves
	motion_mode = MOTION_MODE_FLOATING
	var body := CollisionShape2D.new()
	body.shape = CircleShape2D.new()
	(body.shape as CircleShape2D).radius = 12.0
	add_child(body)
	health = Health.new()
	health.max_health = (def.hp as float) * (1.0 + _m("minion_hp")) * (player.health.max_health / 100.0 if player != null else 1.0)   # as his own life grows
	health.hit_invuln_time = 0.25
	add_child(health)
	health.died.connect(_die)
	Fx.ring(get_parent(), global_position, (def.size as float) * 2.5, def.color as Color, 0.35)
	Sfx.play("special_" + (player.weapons.weapon_id if player != null and player.weapons != null else "sword"))

func _m(stat: String) -> float:
	return player.mods.total(stat) if player != null else 0.0

func hurt(amount: float, from: Vector2) -> bool:
	var rm := get_parent() as Room
	if not health.take_damage(amount * (rm.threat if rm != null else 1.0)):
		return false
	_hurt_flash = 0.15
	_flinch = 0.3
	Puppets.struck(self, global_position - from, 0.8)
	return true

## ALLIES gives its damage for a hero whose plain blows deal 14 a second; it grows with his.
func power(_at: Node2D = null) -> float:
	var his := player.weapons.second() / 14.0 * player.legend.swell("shadow") * player.boons.times() if player != null and player.legend != null else 1.0
	return (def.dmg as float) * his * (1.0 + _m("minion_dmg"))

func _die() -> void:
	Fx.burst(get_parent(), global_position, def.color as Color, 8, 30.0)
	leave(true)

## It is over for it: it falls, or (its time is up, or he calls others) takes its leave. What is seen of that is no helper any more.
func leave(killed: bool = false) -> void:
	remove_from_group("ally")
	Fallen.part(self, killed)
	gone.emit(self)
	queue_free()

## The foe nearest to it, of those about the hero. (The one it fights already counts as a little nearer: it does not waver between two.)
func _nearest_foe() -> Node2D:
	var best: Node2D = null
	var bd := INF
	for e in get_tree().get_nodes_in_group("enemy"):
		var n := e as Node2D
		var d := n.global_position.distance_to(global_position) - (40.0 if is_instance_valid(_target) and n == _target else 0.0)
		if d < bd and _about(n):
			bd = d
			best = n
	return best

## About the hero, on his side of the walls, and awake.
func _about(n: Node2D) -> bool:
	if n.get("asleep") == true or n.global_position.distance_to(player.global_position) > LEASH: return false
	var rm := get_parent() as Room
	if rm == null: return true
	var far := rm.steps(n.global_position)
	return far >= 0 and far <= STEPS

func _process(delta: float) -> void:
	_stride += delta * velocity.length() / maxf(_tall * _pace, 1.0)
	if Stage.smooth: queue_redraw()

func _physics_process(delta: float) -> void:
	var heard := Spells.say(0.6 if player == null or player.lead else SkillRunner.OTHERS, player != null and not player.lead)
	_step(delta)
	Spells.unsay(heard)

func _step(delta: float) -> void:
	was = global_position
	_t += delta
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	_flinch = maxf(_flinch - delta, 0.0)
	if life > 0.0:
		life -= delta
		if life <= 0.0: return leave()
	_cd -= delta
	if def.ai == "stand": return _stand(delta)
	if _t < COME_S: return
	_look -= delta
	if _look <= 0.0 or not is_instance_valid(_target) or not _target.is_in_group("enemy"):
		_look = LOOK_S
		_target = _nearest_foe()
	var rm := get_parent() as Room
	var him := player.global_position
	if global_position.distance_to(him) > STRAY:
		global_position = player.helpers.beside()
		Stage.jumped(self)
		_t = 0.0
		return
	var spd := (def.speed as float) * (1.0 + _m("minion_ms"))
	if _target == null:   # no foe: follow the hero
		var own := float(get_instance_id() % 628) * 0.01      # a place of its own beside him, where it sits down; what flies goes round him
		var home := him + (Vector2(cos(_t + own) * 60.0, -30.0 + sin(_t * 1.3) * 20.0) if def.get("fly", false) else Vector2(cos(own) * 84.0, sin(own) * 52.0))
		if rm != null and not rm.map.clear_line(him, home): home = him
		var far := home.distance_to(global_position)
		velocity = _way.towards(self, home) * minf(maxf(spd, player.move_speed() * 1.1), far * 3.0) if far > (40.0 if def.get("fly", false) else 110.0 if _calm > 0.0 else 12.0) else Vector2.ZERO
	else:
		_fight(delta, spd)
	for a in player.helpers.allies:      # they keep off each other's toes
		if a == self or not is_instance_valid(a) or a.def.ai == "stand": continue
		var off: Vector2 = global_position - (a as Ally).global_position
		if off.length() < (64.0 if _calm <= 0.0 else 26.0): velocity += (off.normalized() if off.length() > 1.0 else Vector2.from_angle(get_instance_id())) * (64.0 - off.length()) * 7.0
	if _dash_t > 0.0:
		_dash_t -= delta
		velocity = _dash_dir * spd * 3.0
		if is_instance_valid(_target) and WeaponController.gap(_target, global_position) < 14.0: _dash_t = 0.0      # it lands before them, not in them
	move_and_slide()
	if rm != null:
		position = position.clamp(rm.bounds.position + Vector2(20, 60), rm.bounds.end - Vector2(20, 20))
	_calm = _calm + delta if _target == null and velocity.length() < 12.0 else 0.0
	if not Stage.smooth: queue_redraw()

var _blows: int = 0      ## stand: how many it has still to strike
var _puff: float = 0.0

func _stand(delta: float) -> void:
	var side := Vector2(-1.0 if player.facing.x >= 0.0 else 1.0, 0.0)
	var home := player.global_position + side * 40.0 + Vector2(0, -12.0)
	var rm := get_parent() as Room
	var open := func(a: Vector2, b: Vector2) -> bool: return rm == null or rm.sees(a, b)      # (it has no feet: over a chasm it goes)
	if not open.call(player.global_position, home): home = player.global_position
	var near := func(t: Node2D) -> bool: return is_instance_valid(t) and t.is_in_group("enemy") and not (t as Enemy).asleep and t.global_position.distance_to(player.global_position) < (def.range as float) and open.call(player.global_position, t.global_position)
	if _target == null or not near.call(_target):
		_target = null
		_blows = 0
		var bd := def.range as float
		for t in player.weapons._targets():
			if near.call(t) and t.global_position.distance_to(global_position) < bd:
				bd = t.global_position.distance_to(global_position)
				_target = t
	_shown = maxf(_shown - delta, 0.0)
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
	var next := global_position + velocity * delta
	global_position = next if open.call(global_position, next) else player.global_position      # no wall lets it through: it steps out of him anew
	_puff -= delta
	if _puff <= 0.0 and Fx.solid(get_parent()) != null:
		_puff = 0.05
		Spells.now.puff(def.el as String, global_position + Vector2(randf_range(-18, 18), 2), randf_range(14.0, 80.0), 24.0, def.color as Color)
	if not Stage.smooth: queue_redraw()

## Its great power. "undo" waits for a blow (undo), the others go off by themselves once foes are near.
var _gift_t: float = 1.5
var _shown: float = 0.0      ## seconds it still stands there with its arms thrown up
func gift_every() -> float: return (def.gift_s as float) / (1.0 + _m("stand"))

func _give(delta: float) -> void:
	_gift_t = maxf(_gift_t - delta, 0.0)
	if _gift_t > 0.0 or def.gift == "undo" or _target == null: return
	if def.gift == "click" and not player.weapons._targets().any(func(t: Node2D) -> bool: return t is Enemy and (t as Enemy).status.has("brand_burst")): return
	_gift_t = gift_every()
	_shown = 0.95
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
	_shown = 0.6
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
	_n += 1
	var d := (_target.global_position - global_position).normalized()
	var me := global_position
	var p := Projectile.spawn(get_parent(), global_position + d * 16.0, d.rotated(randf_range(-0.7, 0.7)) * 640.0, power(), def.color as Color, false, 0, func(t: Node2D, amount: float) -> void: player.smite(t, amount, me))
	p.lift = 60.0
	p.seek = 8.0
	p.life = 1.3
	p.look = "letter"

func _fight(_delta: float, spd: float) -> void:
	var to := _target.global_position - global_position
	var d := to.length()
	var rate := (def.rate as float) / (1.0 + _m("minion_as"))
	var rm := get_parent() as Room
	var close: bool = def.ai in ["melee", "charger"]
	var free := rm == null or (rm.map.clear_line(global_position, _target.global_position) if close else rm.sees(global_position, _target.global_position))
	if not free:      # a corner between them: round it first
		velocity = _way.towards(self, _target.global_position) * spd
		return
	match def.ai as String:
		"melee", "charger":
			if WeaponController.gap(_target, global_position) > (def.range as float):
				velocity = to.normalized() * spd
				if def.ai == "charger" and _cd <= 0.0 and d < 220.0 and _dash_t <= 0.0:
					_dash_t = 0.22   # the charge: a short burst at the foe
					_dash_dir = to.normalized()
			else:
				velocity = -to.normalized() * spd * 0.45 if WeaponController.gap(_target, global_position) < 6.0 else Vector2.ZERO      # room to strike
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
	_n += 1
	if not t.has_method("take_hit") or not player.smite(t, power(t), global_position):
		return
	Fx.burst(get_parent(), t.global_position, def.color as Color, 4, 16.0)
	if def.has("sway"): player.skills.sway(t, {"sway": def.sway, "col": def.color})
	if def.has("bombs"): player.skills.sway(t, {"sway": "brand", "brand": "burst", "id": "stand", "worth": 0.75, "col": def.color})      # whoever it touches is one
	if def.has("mend"): player.health.win(player.health.max_health * (def.mend as float))
	var solid := Fx.solid(get_parent()) != null
	if def.ai == "stand" and solid:
		var d := (t.global_position - global_position).normalized()
		Spells.now.fist(global_position + d * 6.0 + d.orthogonal() * randf_range(-22, 22), d, 62.0 if not def.has("wide") else 90.0, def.color as Color, 0.55)
	if def.has("wide"):
		if solid: Spells.now.impact(t.global_position, def.wide as float, def.color as Color, def.ai != "stand", "frost" if def.ai == "stand" else "")
		for o in player.weapons._targets():
			if o != t and WeaponController.gap(o, t.global_position) < (def.wide as float) and player.smite(o, power(o) * 0.7, global_position): player.skills.sway(o, {"sway": def.sway})
	if def.has("leaps"):
		var near := player.weapons._targets().filter(func(o: Node2D) -> bool: return o != t and o.global_position.distance_to(t.global_position) < 200.0)
		for o in near.slice(0, def.leaps as int):
			if solid: Spells.now.beam(t.global_position, 40.0, (o as Node2D).global_position, 40.0, 5.0, def.color as Color, 0.12, 24.0)
			player.smite(o, power(o) * 0.6, global_position)
	if def.has("knock") and t.has_method("knockback"):
		player.shove(t, (t.global_position - global_position).normalized() * (def.knock as float))
		if t is Enemy and not t is Boss and (t as Enemy).state == "tele":   # the hound's bite breaks a wind-up
			(t as Enemy).state = "move"
			(t as Enemy).cd = maxf((t as Enemy).cd, 0.6)
	if def.get("curse", false) and t is Enemy:
		player.curse(t, "curse", SpellWords.SAME.curse, SpellWords.SAME.curse_s)

func _shoot(dir: Vector2) -> void:
	_n += 1
	var pierce: int = def.get("pierce", 0) as int
	if def.ai == "support":   # Succubus: curses the foe (it takes more damage) and drains it, healing the summons around
		if _target is Enemy:
			player.curse(_target, "curse", 0.15, 4.0)
		if player.smite(_target, power(_target), global_position):
			Fx.beam(get_parent(), global_position, dir, global_position.distance_to(_target.global_position), 3.0, def.color as Color, 0.18)
			for a in get_tree().get_nodes_in_group("ally"):
				var al := a as Ally
				if al != null and al.global_position.distance_to(global_position) < 200.0:
					al.health.heal(power() * 0.5)
		return
	var me := global_position      # the shot outlives whoever sent it: it takes along what it needs
	var marks: bool = def.get("mark", false)
	var his := player
	Projectile.spawn(get_parent(), global_position + dir * 10.0, dir * 520.0, power(), def.color as Color, false, pierce,
		func(t: Node2D, amount: float) -> void:
			if his.smite(t, amount, me) and marks and t is Enemy: his.curse(t, "mark", SpellWords.SAME.curse, SpellWords.SAME.crow_s))
	if def.get("hole", false) and _target != null and randf() < 0.35:   # Void Lord: a small black hole pulls foes and hurts them
		_black_hole(_target.global_position)

func _black_hole(at: Vector2) -> void:
	Fx.ring(get_parent(), at, 70.0, def.color as Color, 0.5)
	for e in get_tree().get_nodes_in_group("enemy"):
		var n := e as Node2D
		if n.global_position.distance_to(at) < 90.0:
			player.smite(n, power() * 0.6, at)
			if n.has_method("knockback") and not n is Boss:
				player.shove(n, (at - n.global_position).normalized() * 220.0)

func _draw() -> void:
	if is_queued_for_deletion(): return      # (as with foes)
	var c: Color = def.color as Color
	if _hurt_flash > 0.0:
		c = Color.WHITE
	var r: float = def.size as float
	var bob := sin(_t * 6.0) * (4.0 if def.get("fly", false) else 1.5)
	var lift := -r * (2.2 if def.get("fly", false) else 1.0)
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, r * 1.15 * clampf(_t / 0.3, 0.2, 1.0), Color(0, 0, 0, 0.3))   # shadow
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var body := Vector2(0, lift + bob)
	var fly: bool = def.get("fly", false)
	var model: String = player.look_body() if kind in ["double", "spirit", "abbot"] and player != null else ("spider" if kind == "loom_mother" else (kind if Puppets.has(kind) else "elemental") if def.ai == "stand" else def.get("model", kind) as String)   # a second him, or a master who looked like him: his body, his arms, whatever he wears now
	var crowd := player.helpers.allies.size() if player != null else 1      # ten masters: each is posed every third frame, and glides on every one
	var holds := crowd > 4 and (Engine.get_process_frames() + get_index()) % (3 if crowd > 7 else 2) != 0
	if Puppets.has(model):
		var it := Puppets.one(self).body(self, model)
		var twin := kind in ["double", "spirit", "abbot"] and player != null and not it.is_empty()
		if twin:
			if not holds: player.dress_body(Puppets.one(self), it, moves.get("bare", false))
			it["wind"] = clampf(velocity.length() / 385.0, 0.0, 1.0)
		if def.ai == "stand": return _draw_stand(it, bob)
		_tall = Player.HERO3_H * 0.96 * (def.get("tall", 1.0) as float) if twin else (r * 2.7 if model == "spider" else r * 3.9)
		_tint = Color(1.9, 1.55, 0.9, 0.66) if kind in ["spirit", "abbot"] else Color(1.4, 1.2, 0.85, 0.8) if twin else Color(0.75, 1.25, 1.9, 0.82) if kind == "hound" else def.get("tint", Color.WHITE) as Color
		_feet = Vector2(0, bob + (lift + r if fly else 4.0))
		var act := _act()
		var off := _arrive() if _t < COME_S else Vector2.ZERO
		if act[0] == "Death01" and not it.is_empty(): it["at"] = act[1]      # it gets up: the fall runs backwards, and that is one movement
		var col := Color(3, 3, 3) if _hurt_flash > 0.0 else _tint
		col.a *= clampf(_t / 0.18, 0.0, 1.0)
		if not Puppets.show_on(self, self, model, act[0], act[1], act[2], _tall, _feet + off, _t, col, 1, holds and _t > 1.0).is_empty():
			_draw_bars(Vector2(0, (lift + r if fly else 4.0) - _tall * 0.5), _tall * 0.5, c)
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

## What its body does now: [clip, moment, where it looks]. A blow is drawn back as _cd runs out (or as it comes up to them) and followed through after.
func _act() -> Array:
	var go := velocity.length()
	var to := velocity if go > 10.0 else Vector2.ZERO
	if _t < COME_S: return _coming()
	var close: bool = def.ai in ["melee", "charger"]
	var blows: Array = moves.get("cast", moves.blows) if not close else moves.blows
	var idle: String = moves.get("idle", "Idle")
	if kind == "double":
		blows = player.moves().combo
		idle = player.moves().idle
	var rate := (def.rate as float) / (1.0 + _m("minion_as"))
	if _target != null and is_instance_valid(_target):
		var way := _target.global_position - global_position
		var since := rate - _cd
		var over := minf(rate * 0.45, 0.36)
		if _n > 0 and since < over:
			var b: Array = blows[(_n - 1) % blows.size()]
			return [b[0], lerpf(b[2], b[3], since / over), way]
		if _dash_t > 0.0 and moves.has("leap"): return [moves.leap, (0.22 - _dash_t) / 0.22 * 0.4, way]
		var soon := maxf(_cd, (WeaponController.gap(_target, global_position) - (def.range as float)) / maxf(def.speed as float, 1.0)) if close else (_cd if way.length() < (def.range as float) else 9.0)
		var wind := minf(rate * 0.5, 0.34)
		if soon < wind:
			var b: Array = blows[_n % blows.size()]
			return [b[0], lerpf(b[1], b[2], 1.0 - pow(clampf(soon / wind, 0.0, 1.0), 1.6)), way]
	if def.get("fly", false): return ["Run" if go > 60.0 else idle, _t + (get_instance_id() % 97) * 0.01, to]
	if go > 12.0:
		var gait: Array = moves.gait
		var fast := go / maxf(_tall, 1.0)
		var g: Array = gait[0] if fast < sqrt((gait[0][1] as float) * (gait[1][1] as float)) * 1.15 else gait[1] if fast < sqrt((gait[1][1] as float) * (gait[2][1] as float)) else gait[2]
		_pace = g[1]
		return [g[0], _stride, to]
	if _flinch > 0.0: return ["Hit_Chest", 0.33 - _flinch, Vector2.ZERO]
	if _calm > 2.2 and moves.get("sits", false): return ["Sit", _calm - 2.2, Vector2.ZERO]
	return [idle, _t + (get_instance_id() % 97) * 0.03, Vector2.ZERO]

## On its way: a beast bounds out of the dark, a bird swoops down, a spider lets itself down on its thread, the dead get up, a master steps out of the light.
func _coming() -> Array:
	var way := Vector2(-_side, 0.35)
	match moves.come as String:
		"rise": return ["Death01", lerpf(1.9, 0.0, smoothstep(0.0, 1.0, _t / COME_S)), way]
		"descend": return ["NinjaJump_Idle", _t, way] if _t < 0.26 else ["NinjaJump_Land", (_t - 0.26) * 2.2, way]
	return ["Come", _t * 1.35, way]

## How far from its place it is still seen.
func _arrive() -> Vector2:
	var k := clampf(_t / 0.3, 0.0, 1.0)
	match moves.come as String:
		"bound": return Vector2(_side * 150.0 * (1.0 - k), -_tall * 0.55 * (1.0 - k * k))
		"swoop":
			k = smoothstep(0.0, 1.0, _t / 0.44)
			return Vector2(_side * 210.0, -230.0) * (1.0 - k)
		"drop":
			var h := -290.0 * (1.0 - k * k)
			draw_line(Vector2(0, _feet.y - 320.0), Vector2(0, _feet.y + h - _tall * 0.4), Color(0.9, 0.9, 1.0, 0.5 * (1.0 - smoothstep(0.35, COME_S, _t))), 1.2)
			return Vector2(0, h)
		"descend":
			k = clampf(_t / 0.28, 0.0, 1.0)
			return Vector2(0, -170.0 * (1.0 - k * k))
	return Vector2.ZERO

## Tall as a man and a half, half seen, its feet off the floor. It steps out of him with folded arms; fists too fast to follow and one last great
## one; a crushing blow drawn back on the way there; its great power with both arms thrown up.
func _draw_stand(it: Dictionary, bob: float) -> void:
	var foe := _target != null and is_instance_valid(_target)
	var go := velocity.length()
	var to := _target.global_position - global_position if foe and go < 900.0 else (velocity if go > 60.0 and foe else player.facing)
	var c := def.color as Color
	_tint = Color(1.12, 1.12, 1.16, 0.9) if Puppets.has(kind) else Color(0.2 + c.r * 0.95, 0.2 + c.g * 0.95, 0.2 + c.b * 0.95, 0.84)      # some have a body, and colours, of their own
	it["wind"] = 0.5
	var rate := (def.rate as float) / (1.0 + _m("minion_as"))
	var since := rate - _cd
	var clip: String = moves.idle
	var at := _t
	if _shown > 0.0:
		clip = "Call"
		at = 0.25 + (0.95 - _shown) * 1.1
	elif def.get("throws", false):
		if foe:
			var t: Array = (moves["throw"] as Array)[_n % 2 if since > rate * 0.5 else (_n + 1) % 2]
			clip = t[0]
			at = lerpf(t[1], t[2], since / rate * 2.0 - 1.0) if since > rate * 0.5 else lerpf(t[2], t[3], since / rate * 2.0)
	elif def.has("wide"):      # one blow, as heavy as a wall
		var b: Array = moves.crush
		if _n > 0 and since < 0.4:
			clip = b[0]
			at = lerpf(b[2], b[3], since / 0.4)
		elif foe and (_cd < 0.3 or _blows > 0):
			clip = b[0]
			at = lerpf(b[1], b[2], clampf(1.0 - _beat / 0.2, 0.0, 1.0) if _blows > 0 else 0.0)
	elif _blows > 1:
		clip = "Flurry"
		at = fposmod(_t * 1.9, 0.25)
	elif _n > 0 and since < 0.34 and foe:      # the last of them, thrown with all of its weight
		var b: Array = moves.blows[0]
		clip = b[0]
		at = lerpf(b[2], b[3], since / 0.34)
	elif go > 420.0 and foe:
		clip = "Dash"
		at = 0.12
	elif foe:
		clip = "Breath"
		at = 0.42
	var k := smoothstep(0.0, 1.0, _t / 0.38)
	_tall = Player.HERO3_H * 1.42 * lerpf(0.55, 1.0, k)
	_feet = Vector2(0, bob - 22.0)
	var col := _tint
	col.a *= k
	Puppets.show_on(self, self, kind if Puppets.has(kind) else "elemental", clip, at, to, _tall, _feet + (player.global_position - global_position) * (1.0 - k), _t, col)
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
