class_name Player
extends CharacterBody2D
## Top-down player: accelerated movement, invulnerable dash, weapon via WeaponController.

@export var stats: PlayerStats = PlayerStats.new()

var health: Health
var weapons: WeaponController
var mods := Modifiers.new()
var gear: Dictionary = {}   ## slot -> armor tier (0..3) for drawing; set from the save's equipped armor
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
var _look_x: float = 1.0
var _tilt: float = 0.0
var _bob: float = 0.0
var _dust_t: float = 0.0
var _death_t: float = 0.0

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
	collision_layer = 0   # a dash phases through enemies, pillars and walls (kept inside the room)
	collision_mask = 0
	Sfx.play("dash")
	return true

## After a dash ends inside a pillar block, slide out through the nearest edge so the player is never stuck in scenery.
func _leave_scenery() -> void:
	var rm := get_parent() as Room
	if rm == null:
		return
	for o in rm.obstacles:
		var r := o.grow(16.0)
		if r.has_point(position):
			var dl := position.x - r.position.x
			var dr := r.end.x - position.x
			var dt := position.y - r.position.y
			var db := r.end.y - position.y
			var m := minf(minf(dl, dr), minf(dt, db))
			if m == dl: position.x = r.position.x
			elif m == dr: position.x = r.end.x
			elif m == dt: position.y = r.position.y
			else: position.y = r.end.y

## Short burst of movement (attack lunges, recoil).
func lunge(dir: Vector2, distance: float) -> void:
	_lunge_left = 0.12
	_lunge_vel = dir.normalized() * distance / 0.12

## Hostile damage entry point. Returns true if the hit landed.
func set_gear(equipped: Dictionary) -> void:
	gear = ArmorData.gear_tiers(equipped)
	queue_redraw()

func hurt(amount: float, from: Vector2) -> bool:
	if not health.take_damage(amount * (1.0 - minf(mods.total("armor"), 0.6))):
		return false
	_hurt_flash = 0.2
	velocity += (global_position - from).normalized() * 200.0
	Sfx.play("player_hurt")
	Fx.shake(self, 5.0, 0.22)
	return true

func reset_for_run() -> void:
	health.reset()
	dash_cooldown_left = 0.0
	dash_since = 99.0
	_dash_left = 0.0
	collision_layer = 1
	collision_mask = 1
	velocity = Vector2.ZERO

func _physics_process(delta: float) -> void:
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)
	dash_since += delta
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	if health.is_dead():
		velocity = Vector2.ZERO
		return
	var aim := get_global_mouse_position() - global_position
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", 0.3)
	if stick != Vector2.ZERO:
		aim = stick * 120.0   # right stick overrides the mouse while pushed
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
			collision_layer = 1
			collision_mask = 1
			_leave_scenery()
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
	if is_dashing():
		var rm := get_parent() as Room
		if rm != null:
			position = position.clamp(rm.bounds.position + Vector2(30, 80), rm.bounds.end - Vector2(30, 30))
	slow = 1.0
	queue_redraw()

var _t: float = 0.0

func _process(delta: float) -> void:
	_t += delta
	if health != null and health.is_dead():
		_death_t += delta
	else:
		_death_t = 0.0
	# Facing: attacks/charges face the aim, dashes face the dash, walking faces the direction of travel, idle faces the aim.
	var attacking := weapons != null and (weapons.anim > 0.0 or weapons.charging)
	var speed := velocity.length()
	if is_dashing():
		if absf(_dash_dir.x) > 0.1:
			_look_x = signf(_dash_dir.x)
	elif attacking:
		if absf(facing.x) > 0.05:
			_look_x = signf(facing.x)
	elif speed > 25.0 and absf(velocity.x) > 20.0:
		_look_x = signf(velocity.x)
	elif absf(facing.x) > 0.2:
		_look_x = signf(facing.x)
	_tilt = lerpf(_tilt, clampf(velocity.x / 300.0, -1.0, 1.0) * 0.1, minf(delta * 12.0, 1.0)) if not is_dashing() else _tilt
	_bob = -absf(sin(_t * 11.0)) * 2.4 if (speed > 30.0 and not is_dashing()) else sin(_t * 2.5) * 0.8
	_dust_t -= delta
	if speed > 150.0 and not is_dashing() and _dust_t <= 0.0 and get_parent() != null and not (health != null and health.is_dead()):
		_dust_t = 0.17
		Fx.burst(get_parent(), global_position + Vector2(-_look_x * 8.0, 16.0), Color(0.62, 0.56, 0.5), 3, 18.0)

func _draw() -> void:
	if weapons != null and WeaponArt.sheet(weapons.weapon_id) != null and WeaponArt.hero(0) != null:
		_draw_sprites()
		return
	for i in _trail.size():
		var a := float(i + 1) / float(_trail.size() + 1) * 0.4
		draw_circle(to_local(_trail[i]), 12.0, Color(0.5, 0.8, 1.0, a))
	var dead := health != null and health.is_dead()
	var body := Color(0.8, 0.2, 0.2)
	if health and health.invulnerable:
		body = Color(0.6, 0.9, 1.0)
	if _hurt_flash > 0.0:
		body = Color.WHITE
	# body animation: idle breathing, run bob, dash stretch, death collapse
	var speed := velocity.length()
	var bob := sin(_t * (14.0 if speed > 40.0 else 2.5)) * (0.07 if speed > 40.0 else 0.03)
	var sx := 1.0 + bob
	var sy := 1.0 - bob
	var rot := 0.0
	if is_dashing():
		sx = 1.5
		sy = 0.7
		rot = _dash_dir.angle()
	if dead:
		sx = 1.3
		sy = 0.4
		body = body.darkened(0.5)
	draw_set_transform(Vector2.ZERO, rot, Vector2(sx, sy))
	draw_circle(Vector2.ZERO, 14.0, body)
	draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.5), false, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if dead:
		return
	draw_circle(facing * 7.0 + facing.orthogonal() * 4.0, 2.5, Color.WHITE)
	draw_circle(facing * 7.0 - facing.orthogonal() * 4.0, 2.5, Color.WHITE)
	_draw_weapon()
	if weapons and weapons.charging:
		var ratio := clampf(weapons.charge / maxf(weapons.def.special.charge as float, 0.01), 0.0, 1.0)
		draw_arc(Vector2.ZERO, 24.0, 0.0, TAU * ratio, 24, Color(1, 0.9, 0.4), 3.0)

## Weapon silhouette per family; swings/thrusts/recoils using weapons.anim (1 -> 0).
func _draw_weapon() -> void:
	if weapons == null or weapons.def.is_empty():
		return
	var c := weapons.tier_color()
	var k := weapons.anim
	var p := 1.0 - k                 # 0 -> 1 across the swing
	var side := weapons.anim_side
	var kind: String = weapons.def.kind
	var off := 0.0                   # extra rotation
	var push := 0.0                  # forward offset
	var id := weapons.weapon_id
	if k > 0.0:
		match kind:
			"arc":
				off = lerpf(-1.1, 1.1, p) * side * (2.2 if weapons.anim_special else 1.0)
			"thrust":
				push = sin(p * PI) * 34.0
			"slam":
				off = lerpf(-1.9, 0.5, minf(p * 1.6, 1.0))
				push = sin(p * PI) * 8.0
			"projectile":
				push = -sin(p * PI) * 6.0
	elif kind == "arc":
		off = 0.5 * side if id != "whip" else 0.3 * side + sin(_t * 2.0) * 0.1
	draw_set_transform(Vector2.ZERO, facing.angle() + off, Vector2.ONE)
	var o := Vector2(12.0 + push, 0)
	match id:
		"sword":
			draw_line(o, o + Vector2(34, 0), c, 4.0)
			draw_line(o + Vector2(2, -7), o + Vector2(2, 7), c.darkened(0.3), 3.0)
		"spear":
			draw_line(o + Vector2(-8, 0), o + Vector2(52, 0), c.darkened(0.2), 3.0)
			draw_colored_polygon(PackedVector2Array([o + Vector2(52, -6), o + Vector2(66, 0), o + Vector2(52, 6)]), c)
		"hammer":
			draw_line(o, o + Vector2(36, 0), Color(0.6, 0.4, 0.25), 4.0)
			draw_rect(Rect2(o + Vector2(30, -12), Vector2(18, 24)), c)
		"bow":
			draw_arc(o + Vector2(6, 0), 20.0, -1.2, 1.2, 12, c, 3.0)
			var pull := (weapons.charge / maxf(weapons.def.special.charge as float, 0.01) * 10.0) if weapons.charging else 0.0
			draw_line(o + Vector2(6 + 20 * cos(1.2) - pull, -20 * sin(1.2)), o + Vector2(6 + 20 * cos(1.2) - pull, 20 * sin(1.2)), Color(1, 1, 1, 0.6), 1.5)
		"gun":
			draw_rect(Rect2(o + Vector2(0, -4), Vector2(26, 8)), c.darkened(0.3))
			draw_rect(Rect2(o + Vector2(4, 2), Vector2(7, 10)), c.darkened(0.5))
			if k > 0.6:
				draw_circle(o + Vector2(32, 0), 6.0, Color(1, 0.9, 0.5))
		"daggers":
			draw_line(o + Vector2(0, -8), o + Vector2(20, -8), c, 3.0)
			draw_line(o + Vector2(0, 8), o + Vector2(20, 8), c, 3.0)
		"claws":
			for j in 3:
				draw_line(o + Vector2(0, (j - 1) * 6.0), o + Vector2(24, (j - 1) * 9.0), weapons._combo_color(), 3.0)
		"whip":
			var pts := PackedVector2Array()
			var ext := 40.0 + (90.0 * sin(p * PI) if k > 0.0 else 0.0)
			for j in 9:
				var u := float(j) / 8.0
				pts.append(o + Vector2(u * ext, sin(u * 5.0 + _t * 6.0) * (6.0 + 10.0 * k) * u))
			draw_polyline(pts, c, 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

const HERO_H := 84.0

## The equipped weapon's base-design icon, carried at the hand while not attacking (so the loadout is always visible).
func _draw_held_icon(at: Vector2) -> void:
	if weapons == null or weapons.weapon_id.is_empty():
		return
	var ic := WeaponArt.icon(weapons.weapon_id, weapons.form_index)
	if ic == null:
		return
	var h := 34.0
	var w := ic.get_width() * h / maxf(ic.get_height(), 1.0)
	w = minf(w, 52.0)
	draw_set_transform(at + Vector2(_look_x * 15.0, 2.0), _look_x * 0.5 + _tilt, Vector2(_look_x, 1.0))
	draw_texture_rect(ic, Rect2(-w * 0.35, -h * 0.5, w, h), false, Color(1, 1, 1, 0.95))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Pointing direction of each icon as drawn on its sheet (degrees clockwise from up), so a weapon can be aimed exactly.
const ICON_UP := {"sword": 20.0, "spear": 20.0, "hammer": -25.0, "bow": 30.0, "gun": -70.0, "daggers": 15.0}

## The equipped weapon held in the rig frame's weapon hand, aimed `aim` degrees clockwise from up (90 = straight ahead).
func _icon_in_hand(tex: Texture2D, key: String, aim: float, at: Vector2) -> void:
	var hp := WeaponArt.hand(key)
	if hp == Vector2.ZERO or weapons == null or weapons.weapon_id.is_empty():
		return
	var ic := WeaponArt.icon(weapons.weapon_id, weapons.form_index)
	if ic == null:
		return
	var k := HERO_H / float(WeaponArt.hero(0).get_height())
	var pos := at + Vector2((hp.x - tex.get_width() * 0.5) * k * _look_x, (hp.y - tex.get_height()) * k + 17.0)
	var h := 40.0
	var w := minf(ic.get_width() * h / maxf(ic.get_height(), 1.0), 56.0)
	draw_set_transform(pos, deg_to_rad(aim - float(ICON_UP.get(weapons.weapon_id, 0.0))) * _look_x, Vector2(_look_x, 1.0))
	draw_texture_rect(ic, Rect2(-w * 0.5, -h * 0.75, w, h), false, Color(1, 1, 1, 0.97))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Attack drawn from the hero's own rigged frames: coil -> strike -> follow-through -> recover, weapon aimed per phase.
func _draw_attack_rig(mod: Color, pp: float) -> void:
	var kind: String = weapons.def.kind
	var ph := 0 if (weapons.charging or pp < 0.15) else (1 if pp < 0.5 else (2 if pp < 0.75 else 3))
	var tex := WeaponArt.rig("atk", ph)
	var slam := kind == "slam"
	var aim := [-115.0, 150.0 if slam else 92.0, 165.0 if slam else 125.0, 60.0][ph] as float
	if weapons.charging:
		aim = 70.0
	var surge := 0.0 if weapons.charging else (6.0 if ph == 1 else (3.0 if ph == 2 else 0.0))
	var at := Vector2(surge * _look_x, 0.0)
	_draw_tex(tex, 1.0, mod, at, Vector2.ONE, 0.0)
	var key := "atk_%02d" % ph
	var hp := WeaponArt.hand(key)
	if kind in ["arc", "slam", "thrust"] and (ph == 1 or ph == 2) and hp != Vector2.ZERO:   # smear in the tier colour
		var k := HERO_H / float(WeaponArt.hero(0).get_height())
		var c := weapons.tier_color()
		var ctr := at + Vector2((hp.x - tex.get_width() * 0.5) * k * _look_x, (hp.y - tex.get_height()) * k + 17.0)
		var a0 := (-0.9 if ph == 1 else 0.1) * (1.0 if _look_x > 0.0 else -1.0)
		var base := 0.0 if _look_x > 0.0 else PI
		draw_arc(ctr + Vector2(-_look_x * 18.0, 6.0), 46.0, base + a0, base + a0 + 1.0 * (1.0 if _look_x > 0.0 else -1.0), 12, Color(c.r, c.g, c.b, 0.65 if ph == 1 else 0.35), 4.0)
	_icon_in_hand(tex, key, aim, at)

func _draw_hero(i: int, alpha: float = 1.0, mod: Color = Color.WHITE, at: Vector2 = Vector2.ZERO, stretch: Vector2 = Vector2.ONE, lean: float = 0.0) -> void:
	_draw_tex(WeaponArt.hero(i), alpha, mod, at, stretch, lean)

func _draw_tex(tex: Texture2D, alpha: float, mod: Color, at: Vector2, stretch: Vector2, lean: float) -> void:
	var k := HERO_H / float(WeaponArt.hero(0).get_height())
	var w := tex.get_width() * k
	var h := tex.get_height() * k
	# lean shears the top of the sprite toward the facing direction (in world x)
	draw_set_transform_matrix(Transform2D(Vector2(_look_x * stretch.x, 0.0), Vector2(-_look_x * lean, stretch.y), at + Vector2(0, 17)))
	draw_texture_rect(tex, Rect2(-w * 0.5, -h, w, h), false, Color(mod.r, mod.g, mod.b, alpha))
	if alpha >= 0.99 and not gear.is_empty():
		_draw_gear(tex, w, h)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Armor read at a glance: each equipped slot re-tints its band of the hero sprite (head / torso / legs) in the tier colour,
## drawn over the same pixels so it follows every pose. Called inside _draw_hero's transform.
func _draw_gear(tex: Texture2D, w: float, h: float) -> void:
	var bands := {"helm": Vector2(0.0, 0.2), "chest": Vector2(0.2, 0.55), "boots": Vector2(0.8, 1.0)}
	for slot in gear:
		var c: Color = WeaponsData.TIER_COLORS[gear[slot] as int]
		var band: Vector2 = bands[slot]
		var th := float(tex.get_height())
		draw_texture_rect_region(tex, Rect2(-w * 0.5, -h + h * band.x, w, h * (band.y - band.x)), Rect2(0.0, th * band.x, tex.get_width(), th * (band.y - band.x)), Color(c.r, c.g, c.b, 0.42))

## One weapon-board frame, flipped to face _look_x, with forward offset, squash/stretch and lean.
func _draw_board(id: String, col: int, mod: Color, off: Vector2, stretch: Vector2, lean: float) -> void:
	var sheet := WeaponArt.sheet(id)
	var cell: Vector2 = WeaponArt.CELL[id]
	var sc := HERO_H / (cell.y * 0.8)
	draw_set_transform_matrix(Transform2D(Vector2(_look_x * sc * stretch.x, 0.0), Vector2(-_look_x * lean * sc, sc * stretch.y), Vector2(off.x * _look_x, 17.0 + off.y)))
	draw_texture_rect_region(sheet, Rect2(-cell.x * 0.30, -cell.y * 0.93, cell.x, cell.y), WeaponArt.frame_rect(id, weapons.form_index, col), mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Sprite rendering: hero gif frames for idle/walk/run/dash/hurt/death, weapon-board frames while attacking.
func _draw_sprites() -> void:
	var dead := health != null and health.is_dead()
	draw_set_transform(Vector2(0, 17), 0.0, Vector2(1.0, 0.35))   # ground shadow
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.45))
	var tc := weapons.tier_color() if weapons != null else Color.WHITE
	draw_arc(Vector2.ZERO, 24.0 + sin(_t * 3.0) * 1.2, 0.0, TAU, 28, Color(tc.r, tc.g, tc.b, 0.55), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in _trail.size():   # dash afterimages
		_draw_hero(3, float(i + 1) / float(_trail.size() + 1) * 0.35, Color(0.6, 0.85, 1.0), to_local(_trail[i]))
	var mod := Color.WHITE
	if _hurt_flash > 0.0:
		mod = Color(1.6, 0.7, 0.7)
	if dead:
		_draw_hero(12 if _death_t < 0.25 else (13 if _death_t < 0.7 else 14))
		return
	var id := weapons.weapon_id
	var seq: Dictionary = WeaponArt.SEQ[id]
	var col := -1
	var prev := -1
	var pp := 0.0
	if weapons.charging:
		col = seq.hold as int
	elif weapons.anim > 0.0 and not is_dashing():
		var chain: Array
		if weapons.anim_special:
			chain = seq.special as Array
		else:
			var basics: Array = seq.basic as Array
			chain = basics[0 if weapons.anim_side > 0.0 else (1 if basics.size() > 1 else 0)] as Array
		pp = 1.0 - weapons.anim
		# strike frames play over the first 78% with ease-out (fast contact, lingering follow-through); the tail recovers to ready
		var fp := 1.0 - pow(1.0 - clampf(pp / 0.78, 0.0, 1.0), 1.6)
		var ci := mini(int(fp * chain.size()), chain.size() - 1)
		col = chain[ci] as int
		if ci > 0:
			prev = chain[ci - 1] as int
	if col >= 0 and WeaponArt.rig("atk", 0) != null:
		_draw_attack_rig(mod, pp)
		return
	if col >= 0:
		# wind-up (pull back) -> strike (surge forward) -> settle; frames are held, so body motion carries the swing
		var surge := 0.0
		var sq := Vector2.ONE
		var lean := 0.0
		if weapons.charging:
			surge = -3.0
			lean = -0.05
			sq = Vector2(0.98, 1.02)
		else:
			var kind: String = weapons.def.kind
			var amp := 14.0 if kind in ["thrust", "slam", "arc"] else 5.0
			# anticipation (0-0.12): coil back and down; strike (0.12-0.4): lunge + stretch; recovery (0.4-1): overshoot, settle
			var coil := sin(clampf(pp / 0.12, 0.0, 1.0) * PI * 0.5) * (1.0 - clampf((pp - 0.12) / 0.06, 0.0, 1.0))
			var strike := sin(clampf((pp - 0.1) / 0.3, 0.0, 1.0) * PI * 0.5)
			var settle := 1.0 - clampf((pp - 0.4) / 0.6, 0.0, 1.0)
			surge = amp * strike * settle * settle - 5.0 * coil - amp * 0.18 * sin(clampf((pp - 0.4) / 0.6, 0.0, 1.0) * PI)
			lean = 0.13 * strike * settle - 0.07 * coil
			var dip := 0.035 * sin(clampf((pp - 0.55) / 0.45, 0.0, 1.0) * PI)   # weight drops as the body catches itself
			sq = Vector2(1.0 + 0.07 * strike * settle + 0.03 * coil, 1.0 - 0.04 * strike * settle - 0.04 * coil - dip)
		if prev >= 0 and pp > 0.0 and pp < 0.5:   # smear: previous frame ghosted behind the new one
			_draw_board(id, prev, Color(mod.r, mod.g, mod.b, 0.35 * (1.0 - pp * 2.0)), Vector2(surge - 8.0, 0.0), sq, lean)
		_draw_board(id, col, mod, Vector2(surge, 0.0), sq, lean)
		if not weapons.charging and pp > 0.78 and col != 0:   # recover: crossfade into the ready stance
			_draw_board(id, 0, Color(mod.r, mod.g, mod.b, (pp - 0.78) / 0.22), Vector2(surge, 0.0), sq, lean)
		return
	var speed := velocity.length()
	if is_dashing():
		for j in 6:   # speed streaks trailing behind the dash
			var off := _dash_dir.orthogonal() * (float(j) - 2.5) * 6.0 + Vector2(0, -26)
			var ln := 26.0 + float((j * 7) % 5) * 8.0
			draw_line(off - _dash_dir * 8.0, off - _dash_dir * ln, Color(0.7, 0.9, 1.0, 0.45), 2.0)
		var dp := 1.0 - clampf(_dash_left / maxf(stats.dash_time, 0.01), 0.0, 1.0)   # 0 -> 1 across the dash
		var df := 0 if dp < 0.12 else (1 if dp < 0.55 else (2 if dp < 0.85 else 3))
		var dt := WeaponArt.rig("dash", df)
		if dt != null:
			_draw_tex(dt, 1.0, mod, Vector2.ZERO, Vector2.ONE, 0.0)
		else:
			_draw_hero(3, 1.0, mod, Vector2.ZERO, Vector2(1.18, 0.92), 0.18)
	elif _hurt_flash > 0.12:
		_draw_hero(12, 1.0, mod)
	elif speed > 30.0:
		# rigged walk/run cycle (8 frames cut from the hero's own painted frame); stride rate follows ground speed so feet don't skate
		var run := speed > 150.0
		var fr := int(_t * clampf(speed / 7.0, 6.0, 44.0)) % 8
		var wt := WeaponArt.rig("run" if run else "walk", fr)
		var at := Vector2.ZERO
		if wt != null:
			_draw_tex(wt, 1.0, mod, at, Vector2.ONE, 0.0)
		else:
			_draw_hero(1 if sin(_t * 9.0) > 0.0 else 0, 1.0, mod, at, Vector2.ONE, 0.07)
		_icon_in_hand(wt, "%s_%02d" % ["run" if run else "walk", fr], 40.0, at)
	else:
		var ik := int(_t * 1.6) % 4
		var it := WeaponArt.rig("idle", ik)
		if it != null:
			_draw_tex(it, 1.0, mod, Vector2.ZERO, Vector2.ONE, 0.0)
			_icon_in_hand(it, "idle_%02d" % ik, 38.0, Vector2.ZERO)
		else:
			_draw_hero(0, 1.0, mod, Vector2(0, _bob), Vector2(1.0, 1.0 + 0.012 * sin(_t * 2.5)))
	if weapons.def.has("mag") and weapons.reload_left > 0.0:
		draw_arc(Vector2(0, -60), 10.0, 0.0, TAU * (1.0 - weapons.reload_left / float(weapons.def.reload)), 16, Color(1, 0.9, 0.4), 3.0)
