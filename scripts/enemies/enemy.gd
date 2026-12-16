class_name Enemy
extends CharacterBody2D
## Data-driven enemy. Behaviors: melee, ranged, charger, lobber. All attacks telegraph first.

signal died(e: Enemy)

var def_id: String = ""
var def: Dictionary = {}
var elite: bool = false
var health: Health
var hit_radius: float = 16.0
var state: String = "move"     ## move | tele | charge | recover
var state_t: float = 0.0
var cd: float = 1.0
var tele_dir: Vector2 = Vector2.RIGHT
var display_name: String = ""
var _hit_done: bool = false
var _flash: float = 0.0
var _kb: Vector2 = Vector2.ZERO
var _burn_dps: float = 0.0
var _burn_t: float = 0.0
var _player: Player
var _age: float = 0.0

func _init_def() -> Dictionary:
	return EnemiesData.get_def(def_id)

## Call before add_child.
func setup(id: String, is_elite: bool = false) -> void:
	def_id = id
	elite = is_elite

func _ready() -> void:
	def = _init_def()
	display_name = def.get("name", def_id) as String
	hit_radius = def.get("radius", 16.0) as float
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = hit_radius
	shape.shape = c
	add_child(shape)
	health = Health.new()
	health.max_health = def.get("hp", 50.0) as float
	add_child(health)
	health.died.connect(_on_died)
	add_to_group("damageable")
	add_to_group("enemy")
	cd = randf_range(0.6, 1.4)

func player_ref() -> Player:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	return _player

func take_hit(amount: float, _from: Vector2) -> bool:
	if health.is_dead():
		return false
	_flash = 0.1
	return health.take_damage(amount)

func knockback(v: Vector2) -> void:
	_kb = v

func pull_to(pos: Vector2) -> void:
	global_position = pos

func ignite(dps: float, dur: float) -> void:
	_burn_dps = maxf(_burn_dps, dps)
	_burn_t = dur

func _on_died() -> void:
	remove_from_group("damageable")
	remove_from_group("enemy")
	Sfx.play("enemy_die")
	Fx.burst(get_parent(), global_position, def.get("color", Color.WHITE) as Color, 10, hit_radius * 3.0)
	Fx.ring(get_parent(), global_position, hit_radius * 2.5, def.get("color", Color.WHITE) as Color, 0.3)
	died.emit(self)
	queue_free()

func _physics_process(delta: float) -> void:
	if health.is_dead():
		return
	_flash = maxf(_flash - delta, 0.0)
	_age += delta
	if _burn_t > 0.0:
		_burn_t -= delta
		health.take_damage(_burn_dps * delta)
		if _burn_t <= 0.0:
			_burn_dps = 0.0
	state_t -= delta
	cd -= delta
	var p := player_ref()
	if p != null and not p.health.is_dead():
		_think(delta, p, p.global_position - global_position)
	else:
		velocity = Vector2.ZERO
	velocity += _kb
	_kb = _kb.move_toward(Vector2.ZERO, 1500.0 * delta)
	move_and_slide()
	queue_redraw()

func _think(_delta: float, p: Player, to: Vector2) -> void:
	var dist := to.length()
	var dir := to.normalized()
	var spd := def.speed as float
	match def.behavior as String:
		"melee":
			match state:
				"move":
					velocity = dir * spd if dist > (def.range as float) * 0.8 else Vector2.ZERO
					if dist <= (def.range as float) and cd <= 0.0:
						_begin_tele(dir)
				"tele":
					velocity = Vector2.ZERO
					if state_t <= 0.0:
						if global_position.distance_to(p.global_position) <= (def.range as float) + 14.0 and absf(tele_dir.angle_to(p.global_position - global_position)) < 1.2:
							p.hurt(_dmg(), global_position)
						_end_attack()
		"ranged", "lobber":
			var pref: float = def.get("pref", 280.0) as float
			match state:
				"move":
					if dist > pref + 40.0: velocity = dir * spd
					elif dist < pref - 70.0: velocity = -dir * spd
					else: velocity = dir.orthogonal() * spd * 0.5
					if dist <= (def.range as float) and cd <= 0.0:
						_begin_tele(dir)
						if def.behavior == "lobber":  # lobbed blast is aimed now; it lands after the telegraph
							AoeZone.spawn(get_parent(), p.global_position, def.aoe as float, def.tele as float, _dmg(), def.color as Color)
				"tele":
					velocity = Vector2.ZERO
					if state_t <= 0.0:
						if def.behavior == "ranged":
							var d := (p.global_position - global_position).normalized()
							Projectile.spawn(get_parent(), global_position + d * hit_radius, d * (def.proj_speed as float), _dmg(), def.color as Color, true)
							Sfx.play("enemy_shoot")
						_end_attack()
		"charger":
			match state:
				"move":
					velocity = dir * spd * 0.6 if dist > 150.0 else Vector2.ZERO
					if dist <= (def.range as float) and cd <= 0.0:
						_begin_tele(dir)
				"tele":
					velocity = Vector2.ZERO
					if state_t <= 0.0:
						state = "charge"
						state_t = 0.45
						_hit_done = false
				"charge":
					velocity = tele_dir * spd * 5.0
					if not _hit_done and global_position.distance_to(p.global_position) < hit_radius + 14.0:
						_hit_done = p.hurt(_dmg(), global_position)
					if state_t <= 0.0:
						state = "recover"
						state_t = 0.6
				"recover":
					velocity = Vector2.ZERO
					if state_t <= 0.0:
						_end_attack()

func _dmg() -> float:
	return (def.damage as float) * (1.3 if elite else 1.0)

func _begin_tele(dir: Vector2) -> void:
	state = "tele"
	state_t = def.tele as float
	tele_dir = dir
	Sfx.play("enemy_telegraph")

func _end_attack() -> void:
	state = "move"
	cd = def.cd as float

func _draw() -> void:
	var col: Color = def.get("color", Color.WHITE) as Color
	if _flash > 0.0:
		col = Color.WHITE
	if state == "tele":
		var k := 1.0 - clampf(state_t / maxf(def.get("tele", 0.7) as float, 0.01), 0.0, 1.0)
		var tc := Color(1, 0.2, 0.2, 0.25 + 0.4 * k)
		match def.get("behavior", "") as String:
			"melee":
				var rr := (def.range as float) + 14.0
				draw_arc(Vector2.ZERO, rr, tele_dir.angle() - 1.2, tele_dir.angle() + 1.2, 16, tc, 4.0)
			"charger":
				draw_line(Vector2.ZERO, tele_dir * (def.range as float), tc, hit_radius * 2.0)
			"ranged":
				draw_line(Vector2.ZERO, tele_dir * 600.0, tc, 2.0)
	# animation: spawn pop-in, walk bob, wind-up squash, charge stretch
	var pop := clampf(_age / 0.3, 0.0, 1.0)
	var moving := velocity.length() > 10.0
	var bob := sin(_age * (12.0 if moving else 3.0)) * (0.06 if moving else 0.03)
	var sx := (1.0 + bob) * pop
	var sy := (1.0 - bob) * pop
	if state == "tele":
		var k2 := 1.0 - clampf(state_t / maxf(def.get("tele", 0.7) as float, 0.01), 0.0, 1.0)
		sx *= 1.0 + 0.25 * k2
		sy *= 1.0 - 0.2 * k2
	elif state == "charge":
		sx *= 1.3
		sy *= 0.8
	draw_set_transform(Vector2.ZERO, tele_dir.angle() if state == "charge" else 0.0, Vector2(sx, sy))
	draw_circle(Vector2.ZERO, hit_radius, col)
	draw_circle(Vector2.ZERO, hit_radius, Color(1.0, 0.8, 0.2) if elite else Color(0, 0, 0, 0.6), false, 3.0 if elite else 2.0)
	draw_circle(Vector2(hit_radius * 0.35, -hit_radius * 0.2), hit_radius * 0.18, Color(0, 0, 0, 0.7))
	draw_circle(Vector2(hit_radius * 0.35, hit_radius * 0.2), hit_radius * 0.18, Color(0, 0, 0, 0.7))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _burn_t > 0.0:
		draw_circle(Vector2(0, -hit_radius * 0.5), 5.0, Color(1, 0.5, 0.1))
	var w := hit_radius * 2.4
	draw_rect(Rect2(-w / 2, -hit_radius - 12, w, 4), Color(0.2, 0, 0))
	draw_rect(Rect2(-w / 2, -hit_radius - 12, w * health.current / health.max_health, 4), Color(0.85, 0.15, 0.15))
