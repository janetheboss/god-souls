class_name Player
extends CharacterBody2D
## Top-down player: accelerated movement, invulnerable dash, weapon via WeaponController.

@export var stats: PlayerStats = PlayerStats.new()

var health: Health
var weapons: WeaponController
var mods := Modifiers.new()
var facing: Vector2 = Vector2.RIGHT
var dash_cooldown_left: float = 0.0
var dash_since: float = 99.0
var controls_enabled: bool = true
var slow: float = 1.0  ## set each frame by hazards; reset after use
var _dash_left: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _lunge_left: float = 0.0
var _lunge_vel: Vector2 = Vector2.ZERO
var _hurt_flash: float = 0.0
var _trail: Array[Vector2] = []

func _ready() -> void:
	InputSetup.ensure()
	add_to_group("player")
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 14.0
	shape.shape = circle
	add_child(shape)
	health = Health.new()
	health.max_health = stats.max_health
	health.hit_invuln_time = stats.hit_invuln_time
	add_child(health)
	weapons = WeaponController.new()
	weapons.player = self
	add_child(weapons)
	weapons.equip("sword")

func equip(id: String) -> void:
	weapons.equip(id)

## Re-derives health from mods (call after mods change). Raises current by the gain.
func apply_mods() -> void:
	health.set_max(stats.max_health * (1.0 + mods.total("max_health")))

func move_speed() -> float:
	return stats.move_speed * (1.0 + mods.total("move_speed")) * slow

func dash_cooldown() -> float:
	return stats.dash_cooldown * (1.0 - mods.total("dash_cd"))

func is_dashing() -> bool:
	return _dash_left > 0.0

## Starts a dash toward dir (or facing). Returns false if on cooldown/dead.
func try_dash(dir: Vector2 = Vector2.ZERO) -> bool:
	if dash_cooldown_left > 0.0 or is_dashing() or health.is_dead():
		return false
	_dash_dir = (dir if dir != Vector2.ZERO else facing).normalized()
	_dash_left = stats.dash_time
	dash_cooldown_left = dash_cooldown()
	dash_since = 0.0
	health.invulnerable = true
	Sfx.play("dash")
	return true

## Short burst of movement (attack lunges, recoil).
func lunge(dir: Vector2, distance: float) -> void:
	_lunge_left = 0.12
	_lunge_vel = dir.normalized() * distance / 0.12

## Hostile damage entry point. Returns true if the hit landed.
func hurt(amount: float, from: Vector2) -> bool:
	if not health.take_damage(amount):
		return false
	_hurt_flash = 0.2
	velocity += (global_position - from).normalized() * 200.0
	Sfx.play("player_hurt")
	return true

func reset_for_run() -> void:
	health.reset()
	dash_cooldown_left = 0.0
	dash_since = 99.0
	_dash_left = 0.0
	velocity = Vector2.ZERO

func _physics_process(delta: float) -> void:
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)
	dash_since += delta
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	if health.is_dead():
		velocity = Vector2.ZERO
		return
	var aim := get_global_mouse_position() - global_position
	var input := Vector2.ZERO
	if controls_enabled:
		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if aim.length() > 4.0 and not is_dashing():
			facing = aim.normalized()
	if is_dashing():
		_dash_left -= delta
		velocity = _dash_dir * stats.dash_speed
		_trail.append(global_position)
		if _dash_left <= 0.0:
			health.invulnerable = false
	elif _lunge_left > 0.0:
		_lunge_left -= delta
		velocity = _lunge_vel
	else:
		if input != Vector2.ZERO:
			velocity = velocity.move_toward(input * move_speed(), stats.acceleration * delta)
		else:
			velocity = velocity.move_toward(Vector2.ZERO, stats.friction * delta)
		if controls_enabled:
			if Input.is_action_just_pressed("dash"):
				try_dash(input)
	if controls_enabled and not is_dashing():
		if Input.is_action_pressed("attack"):
			weapons.press_primary(aim)
		if Input.is_action_just_pressed("special"):
			weapons.press_special(aim)
		if Input.is_action_just_released("special"):
			weapons.release_special()
		if Input.is_action_just_pressed("reload"):
			weapons.start_reload()
	if not _trail.is_empty() and not is_dashing():
		_trail.pop_front()
	move_and_slide()
	slow = 1.0
	queue_redraw()

func _draw() -> void:
	for i in _trail.size():
		var a := float(i + 1) / float(_trail.size() + 1) * 0.4
		draw_circle(to_local(_trail[i]), 12.0, Color(0.5, 0.8, 1.0, a))
	var body := Color(0.8, 0.2, 0.2)
	if health and health.invulnerable:
		body = Color(0.6, 0.9, 1.0)
	if _hurt_flash > 0.0:
		body = Color.WHITE
	draw_circle(Vector2.ZERO, 14.0, body)
	draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.5), false, 2.0)
	var wc := weapons.tier_color() if weapons else Color.WHITE
	draw_line(facing * 8.0, facing * 26.0, wc, 4.0)
	if weapons and weapons.charging:
		var ratio := clampf(weapons.charge / maxf(weapons.def.special.charge as float, 0.01), 0.0, 1.0)
		draw_arc(Vector2.ZERO, 22.0, 0.0, TAU * ratio, 24, Color(1, 0.9, 0.4), 3.0)
