class_name Player
extends CharacterBody2D
## Top-down player: accelerated movement, invulnerable dash, placeholder slash.

signal attacked(origin: Vector2, dir: Vector2)

@export var stats: PlayerStats = PlayerStats.new()

var health: Health
var facing: Vector2 = Vector2.RIGHT
var dash_cooldown_left: float = 0.0
var _dash_left: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _attack_cd: float = 0.0
var _slash_flash: float = 0.0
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

func is_dashing() -> bool:
	return _dash_left > 0.0

## Starts a dash toward dir (or facing). Returns false if on cooldown/dead.
func try_dash(dir: Vector2 = Vector2.ZERO) -> bool:
	if dash_cooldown_left > 0.0 or is_dashing() or health.is_dead():
		return false
	_dash_dir = (dir if dir != Vector2.ZERO else facing).normalized()
	_dash_left = stats.dash_time
	dash_cooldown_left = stats.dash_cooldown
	health.invulnerable = true
	return true

## Placeholder slash: hits every "damageable" in a cone. Phase 2 replaces with weapons.
func try_attack(dir: Vector2 = Vector2.ZERO) -> int:
	if _attack_cd > 0.0 or is_dashing() or health.is_dead():
		return 0
	if dir != Vector2.ZERO:
		facing = dir.normalized()
	_attack_cd = stats.attack_recovery
	_slash_flash = 0.12
	var hits := 0
	var half := deg_to_rad(stats.attack_arc_deg) * 0.5
	for n in get_tree().get_nodes_in_group("damageable"):
		var t := n as Node2D
		var to := t.global_position - global_position
		if to.length() <= stats.attack_range and absf(facing.angle_to(to)) <= half:
			if t.has_method("take_hit") and t.take_hit(stats.attack_damage, global_position):
				hits += 1
	attacked.emit(global_position, facing)
	return hits

func _physics_process(delta: float) -> void:
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_slash_flash = maxf(_slash_flash - delta, 0.0)
	if health.is_dead():
		velocity = Vector2.ZERO
		return
	var aim := get_global_mouse_position() - global_position
	if aim.length() > 4.0:
		facing = aim.normalized()
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if is_dashing():
		_dash_left -= delta
		velocity = _dash_dir * stats.dash_speed
		_trail.append(global_position)
		if _dash_left <= 0.0:
			health.invulnerable = false
	else:
		if input != Vector2.ZERO:
			velocity = velocity.move_toward(input * stats.move_speed, stats.acceleration * delta)
		else:
			velocity = velocity.move_toward(Vector2.ZERO, stats.friction * delta)
		if Input.is_action_just_pressed("dash"):
			try_dash(input)
		if Input.is_action_pressed("attack"):
			try_attack(aim)
	if _trail.size() > 0 and not is_dashing():
		_trail.pop_front()
	move_and_slide()
	queue_redraw()

func _draw() -> void:
	for i in _trail.size():
		var a := float(i + 1) / float(_trail.size() + 1) * 0.4
		draw_circle(to_local(_trail[i]), 12.0, Color(0.5, 0.8, 1.0, a))
	var body := Color(0.8, 0.2, 0.2) if not health or not health.invulnerable else Color(0.6, 0.9, 1.0)
	draw_circle(Vector2.ZERO, 14.0, body)
	draw_line(Vector2.ZERO, facing * 22.0, Color.WHITE, 3.0)
	if _slash_flash > 0.0 and stats:
		var half := deg_to_rad(stats.attack_arc_deg) * 0.5
		draw_arc(Vector2.ZERO, stats.attack_range, facing.angle() - half, facing.angle() + half, 16, Color(1, 0.9, 0.6, 0.9), 4.0)
