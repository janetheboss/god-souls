class_name Enemy
extends CharacterBody2D
## Data-driven enemy. Behaviors: melee, ranged, charger, lobber. All attacks telegraph first.

signal died(e: Enemy)

var def_id: String = ""
var def: Dictionary = {}
var elite: bool = false
var health: Health
var hit_radius: float = 16.0
var body_c: Vector2 = Vector2.ZERO   ## whole-body hit ellipse, refreshed from the drawn sprite (see WeaponController.gap)
var body_rx: float = 16.0
var body_ry: float = 16.0
var state: String = "move"     ## move | tele | charge | recover
var state_t: float = 0.0
var cd: float = 1.0
var tele_dir: Vector2 = Vector2.RIGHT
var display_name: String = ""
var _hit_done: bool = false
var _flash: float = 0.0
var _kb: Vector2 = Vector2.ZERO
var _ignores_player: bool = false
var _burn_dps: float = 0.0
var _burn_t: float = 0.0
var _player: Player
var _age: float = 0.0
var _look: float = 1.0
var face_dir: Vector2 = Vector2.RIGHT   ## where the enemy is looking; lags behind the player so dash-throughs expose its back
var _stuck_t: float = 0.0       ## time spent pushing against an obstacle without moving
var _detour_t: float = 0.0
var _detour_side: float = 1.0
var _strike_t: float = 0.0     ## >0 right after an attack fires: drives the lunge pose
var _sprite_info: Dictionary = {}   ## last drawn sprite (for the death ghost)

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
	body_rx = hit_radius
	body_ry = hit_radius
	material = Outline.material()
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

## True when `pos` is more than ~105 degrees off the direction this enemy is facing.
func is_behind(pos: Vector2) -> bool:
	var to := pos - global_position
	return to.length() > 1.0 and face_dir.dot(to.normalized()) < -0.25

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
	Fx.ghost(get_parent(), global_position, _sprite_info, 0.9 if self is Boss else 0.45)
	if self is Boss:
		Fx.shake(self, 14.0, 0.5)
		Fx.hitstop(self, 0.12)
	elif elite:
		Fx.shake(self, 8.0, 0.3)
		Fx.hitstop(self, 0.07)
	else:
		Fx.shake(self, 1.8, 0.1)
	died.emit(self)
	queue_free()

func _physics_process(delta: float) -> void:
	if health.is_dead():
		return
	_flash = maxf(_flash - delta, 0.0)
	_strike_t = maxf(_strike_t - delta, 0.0)
	_age += delta
	if _burn_t > 0.0:
		_burn_t -= delta
		health.take_damage(_burn_dps * delta)
		if _burn_t <= 0.0:
			_burn_dps = 0.0
	state_t -= delta
	cd -= delta
	var p := player_ref()
	if p != null and not _ignores_player:   # the hero's body must never shove an enemy out of the way
		add_collision_exception_with(p)
		_ignores_player = true
	if p != null and not p.health.is_dead():
		if absf(p.global_position.x - global_position.x) > 6.0 and state != "charge":
			_look = signf(p.global_position.x - global_position.x)
		elif state == "charge" and absf(tele_dir.x) > 0.2:
			_look = signf(tele_dir.x)
		var to_p := (p.global_position - global_position).normalized()
		if state == "tele" or state == "charge":
			face_dir = tele_dir
		elif to_p != Vector2.ZERO:
			face_dir = face_dir.lerp(to_p, minf(delta * 4.0, 1.0)).normalized()
		_think(delta, p, p.global_position - global_position)
	else:
		velocity = Vector2.ZERO
	# obstacle detour: an enemy lined up exactly behind a column used to push into it forever
	if _detour_t > 0.0:
		_detour_t -= delta
		velocity = velocity.rotated(1.2 * _detour_side)
	elif _stuck_t > 0.3:
		_detour_t = 0.8
		_detour_side = -_detour_side if randf() < 0.5 else _detour_side
		_stuck_t = 0.0
	var wanted := velocity.length()
	velocity += _kb
	_kb = _kb.move_toward(Vector2.ZERO, 1500.0 * delta)
	move_and_slide()
	if wanted > 10.0 and get_real_velocity().length() < wanted * 0.25:
		_stuck_t += delta
	else:
		_stuck_t = maxf(_stuck_t - delta * 2.0, 0.0)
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
							AoeZone.spawn(get_parent(), p.global_position, def.aoe as float, def.tele as float, _dmg(), def.color as Color).art = def.get("spell", "")
				"tele":
					velocity = Vector2.ZERO
					if state_t <= 0.0:
						if def.behavior == "ranged":
							var d := (p.global_position - global_position).normalized()
							Projectile.spawn(get_parent(), global_position + d * hit_radius, d * (def.proj_speed as float), _dmg(), def.color as Color, true).art = def.get("spell", "")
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
	return (def.damage as float) * (1.5 if elite else 1.0)

func _begin_tele(dir: Vector2) -> void:
	state = "tele"
	state_t = def.tele as float
	tele_dir = dir
	Sfx.play("enemy_telegraph")

## Wind-up progress 0..1 (Boss overrides: its wind-up timer lives in _wind).
func tele_k() -> float:
	return 1.0 - clampf(state_t / maxf(def.get("tele", 0.7) as float, 0.01), 0.0, 1.0)

func _end_attack() -> void:
	if def.get("behavior", "") != "charger":
		_strike_t = 0.24
	state = "move"
	cd = def.cd as float

func _draw() -> void:
	var col: Color = def.get("color", Color.WHITE) as Color
	if _flash > 0.0:
		col = Color.WHITE
	Telegraph.draw(self)
	CreatureArt.draw(self)
	Telegraph.overlay(self)
	if _burn_t > 0.0:
		draw_circle(Vector2(0, -hit_radius * 0.5), 5.0, Color(1, 0.5, 0.1))
	if self is Boss or (health.current >= health.max_health and not elite):
		return   # bosses use the HUD bar; full-health normals stay clean
	var w := hit_radius * 2.4
	var by := -hit_radius * (4.2 if def.behavior == "charger" else 6.4)
	var fr := clampf(health.current / health.max_health, 0.0, 1.0)
	draw_rect(Rect2(-w / 2 - 1, by - 1, w + 2, 7), Color(0.9, 0.72, 0.3) if elite else Color(0.04, 0.02, 0.03, 0.95))
	draw_rect(Rect2(-w / 2, by, w, 5), Color(0.14, 0.03, 0.04))
	draw_rect(Rect2(-w / 2, by, w * fr, 5), Color(0.85, 0.15, 0.15))
	draw_rect(Rect2(-w / 2, by, w * fr, 2), Color(1, 0.55, 0.5, 0.6))
