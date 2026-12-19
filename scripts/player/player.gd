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
var _last_run_frame: int = -1
var _death_t: float = 0.0
var _form_mat: ShaderMaterial

func _ready() -> void:
	InputSetup.ensure()
	add_to_group("player")
	_form_mat = ShaderMaterial.new()
	_form_mat.shader = Shader.new()
	_form_mat.shader.code = FORM_SHADER
	material = _form_mat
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
	_build_atmosphere()

const VIGNETTE_SHADER := "shader_type canvas_item;\nvoid fragment() { float d = distance(UV, vec2(0.5)); COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.38, 0.85, d) * 0.55); }"

## Hades-style atmosphere: a warm light pool that follows the hero (lights the dark room tint) and a screen vignette.
func _build_atmosphere() -> void:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	tex.gradient = Gradient.new()
	tex.gradient.set_color(0, Color.WHITE)
	tex.gradient.set_color(1, Color(1, 1, 1, 0))
	var lamp := PointLight2D.new()
	lamp.texture = tex
	lamp.texture_scale = 2.6
	lamp.color = Color(1.0, 0.78, 0.55)
	lamp.energy = 0.85
	lamp.position = Vector2(0, -20)
	add_child(lamp)
	var layer := CanvasLayer.new()
	layer.layer = 2
	var v := ColorRect.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = VIGNETTE_SHADER
	v.material = m
	layer.add_child(v)
	add_child(layer)

## Camera leans a little toward where the hero aims and drifts with their position in the room (never past the room edge).
func _lead_camera(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var rm := get_parent() as Room
	if cam == null or rm == null:
		return
	var aim := (get_global_mouse_position() - global_position).limit_length(260.0)
	var want := rm.bounds.get_center() + (global_position - rm.bounds.get_center()) * 0.1 + aim * 0.09
	cam.position = cam.position.lerp(want, minf(delta * 4.0, 1.0))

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
	if is_dashing():   # a dash is just a dash: no attack lunge stacks on top of it or fires when it ends
		return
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
		queue_redraw()   # keep drawing so the death animation plays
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
	if controls_enabled and Input.is_action_just_pressed("dash") and not is_dashing():
		if try_dash(input):
			_lunge_left = 0.0   # a dash cancels an attack lunge instead of being swallowed by it
	if is_dashing():
		_dash_left -= delta
		velocity = _dash_dir * stats.dash_speed
		_trail.append(global_position)
		if _dash_left <= 0.0:
			velocity = _dash_dir * minf(move_speed(), velocity.length())   # stop crisply: no slide carrying the dash's speed on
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
	_lead_camera(delta)
	# a dust kick on each footfall of the run cycle (frames 3 and 9 are the push-off frames), not on a timer
	var rf := int(_t * _run_rate(speed)) % 12
	if speed > 150.0 and not is_dashing() and (rf == 3 or rf == 9) and rf != _last_run_frame and get_parent() != null and not (health != null and health.is_dead()):
		Fx.burst(get_parent(), global_position + Vector2(-_look_x * 8.0, 16.0), Color(0.62, 0.56, 0.5), 4, 24.0)
	_last_run_frame = rf

## Walk-cycle frames per second: a brisk walk, faster as ground speed rises (one 12-frame cycle = two steps).
func _run_rate(speed: float) -> float:
	return clampf(speed / 12.0, 8.0, 30.0)

func _draw() -> void:
	if weapons != null and WeaponArt.sheet(weapons.weapon_id) != null and WeaponArt.hero(0) != null:
		_draw_sprites()
		_draw_weapon_aura()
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
const BOARD_SCALE := {"hammer": 1.3, "spear": 1.12}   # heavy/long weapons are drawn bigger so their reach reads on screen
const RUN_H := 300.0     # run-sheet frame figure height (same on-screen size as the idle)
const SHEET_H := 270.0   # figure height in the idle/walk sheet frames, so they match the hero's on-screen size

func _draw_hero(i: int, alpha: float = 1.0, mod: Color = Color.WHITE, at: Vector2 = Vector2.ZERO, stretch: Vector2 = Vector2.ONE, lean: float = 0.0) -> void:
	_draw_tex(WeaponArt.hero(i), alpha, mod, at, stretch, lean)

func _draw_tex(tex: Texture2D, alpha: float, mod: Color, at: Vector2, stretch: Vector2, lean: float, ref_h: float = 0.0) -> void:
	var k := HERO_H / (ref_h if ref_h > 0.0 else float(WeaponArt.hero(0).get_height()))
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

## Per weapon: figure height in its supplied-sheet frames (px, -> on-screen hero height), combo steps, dash-attack and special as [attack name, frames].
const ATTACKS := {
	"sword": {"ref": 135.0, "steps": [["light", [0, 2, 3, 4, 5, 6]], ["upward", [0, 1, 2, 3, 4]], ["heavy", [0, 1, 2, 3, 4]]], "dash": ["dash", [0, 1, 2, 3, 4]], "special": ["spin", [0, 1, 2, 3, 4, 5]]},
	"spear": {"ref": 93.0, "steps": [["pierce", [0]], ["pierce", [1]], ["heavy", [0, 1, 1, 1]]], "dash": ["pierce", [1]], "special": ["ranged", [0, 1, 2]]},   # the held spear (_draw_held_spear) carries the motion
	"bow": {"ref": 120.0, "steps": [["light", [0, 1, 2, 3, 4, 5]]], "dash": ["multi", [0, 1]], "special": ["heavy", [0, 1, 2, 3, 4]]},
	"gun": {"ref": 115.0, "steps": [["light", [0, 1, 2, 3, 4, 5]]], "dash": ["multi", [0, 1, 2]], "special": ["heavy", [1, 0]]},
	"daggers": {"ref": 112.0, "steps": [["light", [0, 1, 2, 3, 4, 5, 6]], ["heavy", [0, 1, 2, 3, 4]]], "dash": ["dash", [0, 1, 2, 3]], "special": ["blades", [0, 1, 2, 3]]},
	"claws": {"ref": 105.0, "steps": [["light", [0, 1, 2, 3, 4, 5, 6]], ["heavy", [0, 1, 2, 3, 4]]], "dash": ["dash", [0, 1, 2, 3]], "special": ["burst", [0, 1]]},
	"hammer": {"ref": 116.0, "tint": false, "steps": [["basic", [0, 1, 2, 3, 4]]], "dash": ["dash", [0, 1, 2, 3]], "special": ["quake", [0, 1, 2, 3]]},   # gold effects: no red-to-form recolour
}
const FORM_AURA := [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.4, 0.7, 1.0), Color(1.0, 0.85, 0.4), Color(0.95, 0.15, 0.15), Color(0.65, 0.4, 1.0), Color(1.0, 0.8, 0.25), Color(0.55, 0.2, 0.95)]

## Glow at the weapon's business end for forms 2+, with orbiting sparks on the two legendary forms. Pure overlay: the hero art is untouched.
func _draw_weapon_aura() -> void:
	var f := weapons.form_index
	if f < 2 or (health != null and health.is_dead()):
		return
	var col: Color = FORM_AURA[clampi(f, 0, 7)]
	var attacking := weapons.anim > 0.0 or weapons.charging
	var reach := (float(weapons.def.get("range", 60.0)) * 0.55 if weapons.def.get("kind", "") in ["arc", "thrust", "slam"] else 40.0) if attacking else 22.0
	var tip := Vector2(_look_x * reach, 4.0 if attacking else 2.0)
	var pulse := 1.0 + 0.12 * sin(_t * 7.0)
	var base := (9.0 + 2.5 * f) * (1.5 if attacking else 0.8) * pulse
	for i in 5:
		var k := float(i) / 4.0
		draw_circle(tip, base * (1.0 - k * 0.7), Color(col.r, col.g, col.b, (0.05 + 0.07 * k) * (1.4 if f >= 6 else 1.0)))
	if f >= 6:
		var n := 6 if f == 6 else 7
		for j in n:   # legendary: orbiting embers (gold) / void motes (black-violet)
			var an := _t * (2.2 if f == 6 else -1.6) + TAU * float(j) / float(n)
			var r := base * (0.9 + 0.35 * sin(_t * 3.0 + float(j)))
			var c2 := col if f == 6 else (Color(0.1, 0.05, 0.15, 0.9) if j % 2 == 0 else col)
			draw_circle(tip + Vector2(cos(an), sin(an) * 0.7) * r, 1.8 if f == 6 else 2.4, Color(c2.r, c2.g, c2.b, 0.85))

## Weapon look per evolution form (0..7): [effect hue shift, steel colour, steel mix, steel gain]. The form changes the weapon (blade metal and slash effects), never the hero.
const FORM_LOOK := [
	[0.0, Color(1, 1, 1), 0.0, 1.0],        # base steel, red slashes
	[0.0, Color(0.72, 0.76, 0.86), 0.6, 0.9],   # reinforced: dark iron
	[0.6, Color(0.55, 0.78, 1.0), 0.7, 1.1],    # frost blue
	[0.12, Color(1.0, 0.84, 0.4), 0.7, 1.1],    # divine gold
	[0.0, Color(0.85, 0.12, 0.14), 0.8, 1.0],   # blood red
	[0.78, Color(0.6, 0.4, 1.0), 0.8, 1.0],     # spectral violet
	[0.13, Color(1.0, 0.78, 0.18), 0.9, 1.35],  # legendary: radiant gold
	[0.82, Color(0.05, 0.05, 0.07), 0.95, 0.55],# legendary: pure black, violet effects
]
## Recolours (a) the bright red slash effects by hue and (b) bright low-saturation steel pixels in the forward half of the frame (where the weapon is,
## not the face/body). The hero's dark-red cape and armour stay untouched. shift 0 and steel_mix 0 = untouched.
const FORM_SHADER := """
shader_type canvas_item;
uniform float shift = 0.0;
uniform vec3 steel = vec3(1.0);
uniform float steel_mix = 0.0;
uniform float gain = 1.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float d = mx - mn + 1e-5;
	float sat = d / (mx + 1e-5);
	if (shift > 0.0) {
		float h = (mx == c.r) ? mod((c.g - c.b) / d, 6.0) : ((mx == c.g) ? (c.b - c.r) / d + 2.0 : (c.r - c.g) / d + 4.0);
		h = h / 6.0;
		float red = 1.0 - smoothstep(0.07, 0.1, min(h, 1.0 - h));
		float eff = red * smoothstep(0.4, 0.6, sat) * smoothstep(0.42, 0.62, mx);
		vec3 k = vec3(1.0, 2.0 / 3.0, 1.0 / 3.0);
		vec3 rot = mx * mix(vec3(1.0), clamp(abs(fract(vec3(h + shift) + k) * 6.0 - 3.0) - 1.0, 0.0, 1.0), sat);
		c.rgb = mix(c.rgb, rot, eff);
	}
	if (steel_mix > 0.0) {
		float m = smoothstep(0.5, 0.62, mx) * (1.0 - smoothstep(0.25, 0.4, sat)) * smoothstep(0.5, 0.64, UV.x) * steel_mix;
		c.rgb = mix(c.rgb, clamp(steel * mx * gain, 0.0, 1.0), m);
	}
	COLOR = c;
}
"""

## Sword and spear swings drawn from the supplied sheets (see ATTACKS), tinted per weapon tier by the form shader.
## Returns false if the frames are missing (the weapon board is used instead).
func _draw_sheet_attack(id: String, mod: Color) -> bool:
	var def: Dictionary = ATTACKS[id]
	var pick: Array = def.dash if weapons.anim_dash else (def.special if weapons.anim_special else (def.steps as Array)[weapons.anim_step % (def.steps as Array).size()])
	var frames := pick[1] as Array
	var pp := 1.0 - weapons.anim
	var fi := mini(int(pp * frames.size()), frames.size() - 1)
	var stretch := Vector2.ONE
	if id == "hammer" and not weapons.anim_special:
		# heavy timing: the swing frames fill the wind-up and the impact frame lands exactly when the damage does, then squash on contact
		var hit := clampf(float(weapons.def.windup) / maxf(weapons.anim_dur, 0.01), 0.2, 0.9) * 0.9   # a hair early, so the hit-stop freezes on the impact frame
		fi = heavy_frame(pp, hit, frames.size())
		var k := 1.0 - clampf((pp - hit) / 0.3, 0.0, 1.0) if pp >= hit else 0.0
		stretch = Vector2(1.0 + 0.14 * k, 1.0 - 0.12 * k) if pp >= hit else Vector2(1.0 - 0.03 * pp / hit, 1.0 + 0.06 * pp / hit)
	var tex := WeaponArt.attack_frame(id, pick[0] as String, frames[fi] as int)
	if tex == null:
		return false
	_form_look(def.get("tint", true))
	var surge := 7.0 * sin(clampf(pp * 1.6, 0.0, 1.0) * PI) * _look_x
	_draw_tex(tex, 1.0, mod, Vector2(surge, 0.0), stretch, 0.0, def.ref as float)
	if id == "spear":
		_draw_held_spear("%s_%02d" % [pick[0], frames[fi]], tex, pp, Vector2(surge, 0.0), mod)
	return true

const SPEAR_HELD := "res://art/hero/spear/held.png"   # tools/make_spear_held.py: tip right, axis on the middle row
const SPEAR_SCALE := 0.45     # held.png (380 px) is drawn 171 world px long
const SPEAR_GRIP := 0.22      # hand position along the spear, from the butt
## Hand (frame px) and spear angle (degrees, + = tip down) in each spear body frame.
const SPEAR_HOLD := {"pierce_00": [Vector2(118, 33), 3.0], "pierce_01": [Vector2(122, 48), 4.0], "heavy_00": [Vector2(112, 57), -23.0],
	"heavy_01": [Vector2(100, 40), 0.0], "lunge_00": [Vector2(150, 28), 0.0], "ranged_00": [Vector2(78, 60), 4.0], "ranged_01": [Vector2(85, 47), 0.0], "ranged_02": [Vector2(80, 46), 0.0]}

## Spear slide along its shaft at progress pp of a thrust: draw back, drive out past the hand to the reach, ease home.
static func spear_slide(pp: float) -> float:
	if pp < 0.18:
		return lerpf(0.0, -24.0, pp / 0.18)
	if pp < 0.32:
		return lerpf(-24.0, 6.0, (pp - 0.18) / 0.14)
	return lerpf(6.0, 0.0, (pp - 0.32) / 0.68)

## Holding the spear special: the special's opening pose, spear drawn back by the charge with light on the blade.
func _draw_spear_charge(mod: Color) -> bool:
	var tex := WeaponArt.attack_frame("spear", "ranged", 0)
	if tex == null:
		return false
	var ch := clampf(weapons.charge / maxf(weapons.def.special.charge as float, 0.01), 0.0, 1.0)
	var at := Vector2(-4.0 * ch * _look_x, 0.0)
	_form_look(true)
	_draw_tex(tex, 1.0, mod, at, Vector2(1.0 + 0.03 * ch, 1.0 - 0.04 * ch), 0.0, ATTACKS.spear.ref as float)
	_draw_held_spear("ranged_00", tex, 0.0, at, mod, ch)
	return true

## Sweep finisher spear angle (degrees) at progress pp: raise, cut down through the arc, settle low.
static func spear_sweep_angle(pp: float) -> float:
	if pp < 0.22:
		return lerpf(-23.0, -70.0, pp / 0.22)
	if pp < 0.55:
		return lerpf(-70.0, 30.0, ease((pp - 0.22) / 0.33, 0.6))
	return lerpf(30.0, 15.0, (pp - 0.55) / 0.45)

## The long spear in the hero's hand, over the body frame: thrusts slide it out to the reach, the finisher swings it.
func _draw_held_spear(key: String, body: Texture2D, pp: float, at: Vector2, mod: Color, charge: float = -1.0) -> void:
	var tex := WeaponArt._load(SPEAR_HELD)
	if tex == null or not SPEAR_HOLD.has(key):
		return
	var hold: Array = SPEAR_HOLD[key]
	var k := HERO_H / (ATTACKS.spear.ref as float)
	var bs := body.get_size()
	var hand := Vector2(((hold[0] as Vector2).x - bs.x * 0.5) * k, ((hold[0] as Vector2).y - bs.y) * k)
	var sweep := key.begins_with("heavy")
	var ang := deg_to_rad(spear_sweep_angle(pp) if sweep else float(hold[1]))
	var slide := 0.0 if sweep else spear_slide(pp) + (14.0 if weapons.anim_special or weapons.anim_dash else 0.0)   # dash and special drive further
	if charge >= 0.0:   # held special: drawn back with the charge, trembling when full
		slide = -42.0 * charge + (sin(_t * 70.0) * 1.2 if charge >= 1.0 else 0.0)
	var w := tex.get_width() * SPEAR_SCALE
	var h := tex.get_height() * SPEAR_SCALE
	var dir := Vector2.from_angle(ang)
	var base := Transform2D(Vector2(_look_x, 0.0), Vector2(0.0, 1.0), at + Vector2(0, 17))
	if charge > 0.0:   # crimson light gathering on the blade
		var tc := weapons.tier_color().lerp(Color(1.0, 0.25, 0.25), 0.55)
		var c := hand + dir * (w * (1.0 - SPEAR_GRIP) + slide - 10.0)
		draw_set_transform_matrix(base)
		draw_circle(c, 5.0 + 10.0 * charge, Color(tc.r, tc.g, tc.b, 0.3 * charge))
		draw_circle(c, 2.0 + 3.0 * charge, Color(1.0, 0.85, 0.6, 0.8 * charge))
		for j in 5:
			var a2 := TAU * float(j) / 5.0 + _t * 3.0
			var r := (1.0 - fmod(_t * 2.2 + float(j) / 5.0, 1.0)) * 24.0 * charge
			draw_circle(c + Vector2(cos(a2), sin(a2)) * r, 1.5, Color(tc.r, tc.g, tc.b, 0.9 * charge))
		if charge >= 1.0:
			draw_arc(c, 13.0 + 3.0 * sin(_t * 12.0), 0.0, TAU, 20, Color(tc.r, tc.g, tc.b, 0.8), 1.5)
	if charge < 0.0 and not sweep and pp > 0.16 and pp < 0.45:   # thrust streak along the shaft
		var a := 1.0 - absf(pp - 0.3) / 0.15
		var tip := hand + dir * (w * (1.0 - SPEAR_GRIP) + slide)
		draw_set_transform_matrix(base)
		draw_line(tip - dir * 70.0, tip + dir * 6.0, Color(1.0, 0.85, 0.6, 0.35 * a), 5.0)
		draw_line(tip - dir * 50.0, tip + dir * 4.0, Color(1.0, 1.0, 0.95, 0.6 * a), 1.5)
	draw_set_transform_matrix(base * Transform2D(ang, hand))
	draw_texture_rect(tex, Rect2(-w * SPEAR_GRIP + slide, -h * 0.5, w, h), false, mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _form_look(tint: bool) -> void:
	var look: Array = FORM_LOOK[clampi(weapons.form_index, 0, 7)]
	_form_mat.set_shader_parameter("shift", float(look[0]) if tint else 0.0)
	_form_mat.set_shader_parameter("steel", Vector3((look[1] as Color).r, (look[1] as Color).g, (look[1] as Color).b))
	_form_mat.set_shader_parameter("steel_mix", float(look[2]))
	_form_mat.set_shader_parameter("gain", float(look[3]))

const BOW_REF := 120.0                        # figure height in the bow frames (as ATTACKS.bow.ref)
const BOW_GRIP := Vector2(105.0, 44.0)        # bow hand in aim_00.png (tools/make_bow_aim.py cuts the old bow off past x=101)
const BOW_SHOULDER := Vector2(94.0, 37.0)     # front shoulder, and the draw hand's shoulder, in aim_00.png
const BOW_BACK := Vector2(84.0, 40.0)
const BOW_TEX := "res://art/hero/bow/held.png"   # painted bow, string removed (tools/make_bow_held.py)
const BOW_TEX_GRIP := Vector2(88.0, 165.0)       # its grip, and the string ends at the tips (make_bow_held.GRIP / TIPS)
const BOW_TEX_TOP := Vector2(33.0, 60.0)
const BOW_TEX_BOT := Vector2(35.0, 270.0)
const BOW_TEX_SCALE := 0.32                       # tip to tip about 67 world px

## Bow: the aim body plus a drawn bow. Charging pulls the string back with the charge and gathers light on the arrowhead;
## a shot snaps the string (it keeps quivering), kicks the bow back, then nocks the next arrow.
func _draw_bow(mod: Color) -> bool:
	var tex := WeaponArt.attack_frame("bow", "aim", 0)
	if tex == null:
		return false
	var pull := 0.0
	var glow := 0.0
	var since := -1.0   # seconds since the release, -1 while drawing
	if weapons.charging:
		glow = clampf(weapons.charge / maxf(weapons.def.special.charge as float, 0.01), 0.0, 1.0)
		pull = 0.3 + 0.7 * glow
	else:
		var pp := 1.0 - weapons.anim
		since = pp * weapons.anim_dur
		pull = clampf((pp - 0.55) / 0.45, 0.0, 1.0) * 0.45   # nock and half-draw the next arrow
	var kick := exp(-since * 16.0) * (1.8 if weapons.anim_special else 1.0) if since >= 0.0 else 0.0
	var shake := sin(_t * 70.0) * 0.7 if glow >= 1.0 else 0.0   # full draw trembles
	var bob := -absf(sin(_t * 10.0)) * 3.0 if velocity.length() > 10.0 else 0.0
	var at := Vector2((shake - kick * 6.0) * _look_x, bob)
	# body: leans back into the draw, sinks into the stance, jerks back on the release; the cape sways and whips
	var ang := -0.16 * pull - 0.14 * kick + sin(_t * 2.5) * 0.015
	var crouch := 0.07 * pull + 0.05 * kick
	var cape := 2.0 + 2.0 * pull + 6.0 * kick
	var k := HERO_H / BOW_REF
	var sz := tex.get_size()
	var px := func(v: Vector2) -> Vector2:
		var q := bow_pose(v, sz, ang, crouch, cape, _t)
		return Vector2((q.x - sz.x * 0.5) * k, (q.y - sz.y) * k)
	_form_look(true)
	draw_set_transform_matrix(Transform2D(Vector2(_look_x, 0.0), Vector2(0.0, 1.0), at + Vector2(0, 17)))
	_draw_bow_body(tex, px, mod)
	var g: Vector2 = px.call(BOW_GRIP) + Vector2(kick * -2.0, 0.0)
	var steel := Color(0.16, 0.18, 0.28) * mod
	var ink := Color(0.04, 0.03, 0.06) * mod
	var tc := weapons.tier_color().lerp(Color(1.0, 0.25, 0.25), 0.55)   # crimson energy, tinted by the weapon tier
	# bow arm
	draw_line(px.call(BOW_SHOULDER), g, ink, 5.5)
	draw_line(px.call(BOW_SHOULDER), g, steel, 3.5)
	# the painted bow (tools/make_bow_held.py), held at the grip; it flexes deeper as the string is drawn
	var btex := WeaponArt._load(BOW_TEX)
	var fx := 1.0 + 0.22 * pull
	var fy := 1.0 - 0.05 * pull
	var bsc := Vector2(BOW_TEX_SCALE * fx, BOW_TEX_SCALE * fy)
	var top := g + (BOW_TEX_TOP - BOW_TEX_GRIP) * bsc
	var bot := g + (BOW_TEX_BOT - BOW_TEX_GRIP) * bsc
	var tip_x := top.x
	var quiver := sin(_t * 95.0) * 3.0 * exp(-since * 9.0) if since >= 0.0 else 0.0
	var nock := Vector2(tip_x - pull * 22.0 + quiver, g.y)
	draw_polyline(PackedVector2Array([top, nock, bot]), Color(0.95, 0.92, 0.85, 0.95) * mod, 1.2)
	if btex != null:
		draw_set_transform_matrix(Transform2D(Vector2(_look_x, 0.0), Vector2(0.0, 1.0), at + Vector2(0, 17)) * Transform2D(Vector2(bsc.x, 0.0), Vector2(0.0, bsc.y), g - BOW_TEX_GRIP * bsc))
		draw_texture(btex, Vector2.ZERO, mod)
		draw_set_transform_matrix(Transform2D(Vector2(_look_x, 0.0), Vector2(0.0, 1.0), at + Vector2(0, 17)))
	# draw hand on the string
	draw_line(px.call(BOW_BACK), nock + Vector2(-2.0, 0.0), steel, 3.5)
	draw_circle(nock + Vector2(-1.0, 0.0), 2.4, steel)
	if pull > 0.2:   # nocked arrow
		var head := Vector2(g.x + 16.0, g.y)   # the arrow always rests past the bow
		draw_line(nock, head, Color(0.82, 0.74, 0.6) * mod, 1.6)
		draw_colored_polygon(PackedVector2Array([head + Vector2(7, 0), head + Vector2(0, -3), head + Vector2(0, 3)]), tc.lightened(0.3))
		draw_colored_polygon(PackedVector2Array([nock + Vector2(1, 0), nock + Vector2(7, -3.5), nock + Vector2(9, 0)]), Color(0.8, 0.12, 0.2) * mod)
		draw_colored_polygon(PackedVector2Array([nock + Vector2(1, 0), nock + Vector2(9, 0), nock + Vector2(7, 3.5)]), Color(0.6, 0.08, 0.15) * mod)
		if glow > 0.0:   # charge gathering on the arrowhead
			var c := head + Vector2(4, 0)
			draw_circle(c, 4.0 + 9.0 * glow, Color(tc.r, tc.g, tc.b, 0.28 * glow))
			draw_circle(c, 2.0 + 3.0 * glow, Color(1.0, 0.85, 0.6, 0.8 * glow))
			for j in 6:
				var a := TAU * float(j) / 6.0 + _t * 3.0
				var r := (1.0 - fmod(_t * 2.2 + float(j) / 6.0, 1.0)) * 26.0 * glow
				draw_circle(c + Vector2(cos(a), sin(a)) * r, 1.6, Color(tc.r, tc.g, tc.b, 0.9 * glow))
			if glow >= 1.0:
				draw_arc(c, 14.0 + 3.0 * sin(_t * 12.0), 0.0, TAU, 20, Color(tc.r, tc.g, tc.b, 0.8), 1.5)
	if since >= 0.0 and since < 0.16:   # release flash, bigger for the charged shot
		var f := since / 0.16
		var big := 2.2 if weapons.anim_special else 1.0
		var c2 := Vector2(g.x + 12.0, g.y)
		draw_arc(c2, (6.0 + 26.0 * f) * big, 0.0, TAU, 24, Color(tc.r, tc.g, tc.b, 1.0 - f), 2.5)
		draw_line(c2, c2 + Vector2((30.0 + 60.0 * f) * big, 0.0), Color(1, 1, 1, (1.0 - f) * 0.8), 2.0 * big)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

const BOW_HIP := Vector2(85.0, 80.0)      # hip in aim_00.png: the torso bends about it
const BOW_COLS := [0.0, 33.0, 50.0, 67.0, 84.0, 110.0, 168.0]
const BOW_ROWS := [0.0, 25.2, 44.1, 56.7, 69.3, 80.0, 100.8, 126.0]   # 0.2 / 0.55 / 0.8 rows line up with the gear bands

## Where pixel p of the bow aim frame (size sz) lands in the posed body: legs squash toward the feet by crouch,
## everything above the hip rotates about it by ang (more toward the head), the cape (left of the body) sways by cape px.
static func bow_pose(p: Vector2, sz: Vector2, ang: float, crouch: float, cape: float, t: float) -> Vector2:
	var s := 1.0 - crouch
	var q := Vector2(p.x, sz.y - (sz.y - p.y) * s)
	var hip := Vector2(BOW_HIP.x, sz.y - (sz.y - BOW_HIP.y) * s)
	if q.y < hip.y:
		var w := smoothstep(0.0, 1.0, (hip.y - q.y) / (hip.y - 22.0))
		q = hip + (q - hip).rotated(ang * w)
	if p.x < 75.0 and p.y > 30.0:
		q.x += sin(t * 6.0 + p.y * 0.08) * cape * (75.0 - p.x) / 40.0
	return q

## The aim frame drawn as a bent grid so the body can pose; armor tints redrawn over their bands like _draw_gear.
func _draw_bow_body(tex: Texture2D, px: Callable, mod: Color) -> void:
	var sz := tex.get_size()
	var bands := {"helm": Vector2(0.0, 0.2), "chest": Vector2(0.2, 0.55), "boots": Vector2(0.8, 1.0)}
	for r in BOW_ROWS.size() - 1:
		var y0: float = BOW_ROWS[r]
		var y1: float = BOW_ROWS[r + 1]
		var tints: Array[Color] = [mod]
		for slot in gear:
			var b: Vector2 = bands[slot]
			if y0 >= b.x * sz.y - 0.5 and y1 <= b.y * sz.y + 0.5:
				var c: Color = WeaponsData.TIER_COLORS[gear[slot] as int]
				tints.append(Color(c.r, c.g, c.b, 0.42))
		for c in BOW_COLS.size() - 1:
			var x0: float = BOW_COLS[c]
			var x1: float = BOW_COLS[c + 1]
			var pts := PackedVector2Array([px.call(Vector2(x0, y0)), px.call(Vector2(x1, y0)), px.call(Vector2(x1, y1)), px.call(Vector2(x0, y1))])
			var uvs := PackedVector2Array([Vector2(x0, y0) / sz, Vector2(x1, y0) / sz, Vector2(x1, y1) / sz, Vector2(x0, y1) / sz])
			for tc in tints:
				draw_primitive(pts, PackedColorArray([tc, tc, tc, tc]), uvs, tex)

const GUN_REF := 115.0                         # figure height in the gun frames (as ATTACKS.gun.ref)
const GUN_MUZZLE := [Vector2(182.0, 46.0), Vector2(187.0, 52.0)]   # barrel mouth in gun heavy_00 / heavy_01
const GUN_PORT := Vector2(165.0, 48.0)          # where spent shells leave the gun in heavy_01

## Gun shots, in the two-handed braced pose. Normal shots: a small kick, a short muzzle flash, one shell.
## Special (shotgun burst): the pose kicks back, a crimson-gold blast cone fans out at the
## real spread and pellet count, embers fly, smoke rolls off the barrel and spent shells spin away.
func _draw_gun_blast(mod: Color) -> bool:
	var pp := 1.0 - weapons.anim
	var big := weapons.anim_special
	var fi := 1 if pp < 0.7 or not big else 0   # braced while firing; only the burst lowers into a recovery (rapid fire stays aimed)
	var tex := WeaponArt.attack_frame("gun", "heavy", fi)
	if tex == null:
		return false
	var since := pp * weapons.anim_dur
	var kick := exp(-since * 14.0) * (1.0 if big else 0.35)
	var lean := -0.1 * kick
	var at := Vector2(-kick * 12.0 * _look_x, 0.0)
	_form_look(true)
	_draw_tex(tex, 1.0, mod, at, Vector2(1.0 - 0.05 * kick, 1.0 + 0.03 * kick), lean, GUN_REF)
	var k := HERO_H / GUN_REF
	var sz := tex.get_size()
	var local := func(v: Vector2) -> Vector2:   # frame pixel -> facing space, with the same lean shear as _draw_tex
		var q := Vector2((v.x - sz.x * 0.5) * k, (v.y - sz.y) * k)
		return Vector2(q.x - lean * q.y, q.y)
	draw_set_transform_matrix(Transform2D(Vector2(_look_x, 0.0), Vector2(0.0, 1.0), at + Vector2(0, 17)))
	var m: Vector2 = local.call(GUN_MUZZLE[fi])
	var sp: Dictionary = weapons.def.special if big else weapons.def
	var n := maxi((sp.count as int) + int(weapons._m("proj_count")), 1)
	var half := maxf(deg_to_rad(sp.spread as float) * 0.5, 0.12)
	var size := 1.0 if big else 0.4
	var flash_t := 0.16 if big else 0.07
	var crimson := Color(0.85, 0.1, 0.16)
	var gold := Color(1.0, 0.8, 0.35)
	var tc := weapons.tier_color().lerp(crimson, 0.6)
	if since < flash_t:   # blast: jagged crimson star, orange body, gold-white core, all inside the real spread
		var f := since / flash_t
		var a := 1.0 - f
		var L := (30.0 + 55.0 * sqrt(f)) * size
		var layers := [[1.0, 1.0, Color(tc.r * 0.85, tc.g * 0.5, tc.b * 0.5, a)], [0.72, 0.7, Color(0.95, 0.32, 0.05, a)], [0.45, 0.4, Color(1.0, 0.93, 0.7, a)]]
		for ly in layers:
			var pts := PackedVector2Array([m + Vector2(-3.0, 0.0)])
			for q in 9:
				var u := lerpf(-1.0, 1.0, float(q) / 8.0)
				var r := L * (ly[0] as float) * (1.0 if q % 2 == 0 else 0.62) * (1.0 - 0.25 * u * u)
				pts.append(m + Vector2.from_angle(u * half * 1.25 * (ly[1] as float + 0.3)) * r)
			draw_colored_polygon(pts, ly[2] as Color)
		draw_circle(m, (3.0 + 4.0 * a) * maxf(size, 0.6), Color(1.0, 0.97, 0.85, a))
		if big:
			draw_arc(m + Vector2(4.0, 0.0), 10.0 + 34.0 * f, -half - 0.35, half + 0.35, 14, Color(1.0, 0.75, 0.4, a), 2.0)
	if since < 0.09:   # pellet tracers at the real spread, one per pellet
		for i in n:
			var ang := lerpf(-half, half, float(i) / float(maxi(n - 1, 1)))
			var dir := Vector2.from_angle(ang)
			var d0 := since * 900.0
			draw_line(m + dir * d0, m + dir * (d0 + 26.0), Color(1.0, 0.9, 0.6, 1.0 - since / 0.09), 2.0)
	for i in (8 if big else 3):   # embers thrown along the cone
		var ea := lerpf(-half * 1.3, half * 1.3, fmod(float(i) * 0.618, 1.0))
		var dist := since * (260.0 + 90.0 * float(i % 3))
		var ep := m + Vector2.from_angle(ea) * dist + Vector2(0.0, 300.0 * since * since)
		var life := 1.0 - clampf(since / 0.3, 0.0, 1.0)
		if life > 0.0:
			draw_circle(ep, 1.4 + float(i % 2), Color(gold.r, gold.g * 0.8, gold.b * 0.5, life))
	for i in (5 if big else 1):   # smoke rolling off the barrel
		var t0 := float(i) * 0.025
		if since > t0:
			var st := since - t0
			var sp2 := m + Vector2(6.0 + float(i) * 9.0 + st * 40.0, -st * 55.0 - float(i % 2) * 4.0)
			var al := 0.55 * (1.0 - clampf(pp * 1.15, 0.0, 1.0))
			draw_circle(sp2, (4.0 + st * 45.0) * maxf(size, 0.6), Color(0.42, 0.38, 0.4, al))
			draw_circle(sp2 + Vector2(-1.5, -1.5), (2.5 + st * 30.0) * maxf(size, 0.6), Color(0.6, 0.55, 0.55, al * 0.6))
	var port: Vector2 = local.call(GUN_PORT)
	for i in (2 if big else 1):   # spent shells spin up and back
		var st := since - 0.05 * float(i)
		if st > 0.0:
			var sh := port + Vector2(-70.0 * st - 10.0 * float(i), -150.0 * st + 0.5 * 1100.0 * st * st)
			var rot := st * 30.0
			draw_set_transform_matrix(Transform2D(Vector2(_look_x, 0.0), Vector2(0.0, 1.0), at + Vector2(0, 17)) * Transform2D(rot, sh))
			draw_rect(Rect2(-3.5, -2.0, 7.0, 4.0), Color(0.05, 0.03, 0.05) * mod)
			draw_rect(Rect2(-2.5, -1.2, 3.5, 2.4), Color(0.7, 0.1, 0.15) * mod)
			draw_rect(Rect2(1.0, -1.2, 1.8, 2.4), gold * mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

## Hammer frame index at progress pp: swing frames spread over [0, hit), the last (impact) frame from hit on.
static func heavy_frame(pp: float, hit: float, n: int) -> int:
	return mini(int(pp / hit * (n - 1)), n - 2) if pp < hit else n - 1

## One weapon-board frame, flipped to face _look_x, with forward offset, squash/stretch and lean.
func _draw_board(id: String, col: int, mod: Color, off: Vector2, stretch: Vector2, lean: float) -> void:
	var sheet := WeaponArt.sheet(id)
	var cell: Vector2 = WeaponArt.CELL[id]
	var sc := HERO_H / (cell.y * 0.8)
	sc *= float(BOARD_SCALE.get(id, 1.0))
	draw_set_transform_matrix(Transform2D(Vector2(_look_x * sc * stretch.x, 0.0), Vector2(-_look_x * lean * sc, sc * stretch.y), Vector2(off.x * _look_x, 17.0 + off.y)))
	draw_texture_rect_region(sheet, Rect2(-cell.x * 0.30, -cell.y * 0.93, cell.x, cell.y), WeaponArt.frame_rect(id, weapons.form_index, col), mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Sprite rendering: hero gif frames for idle/walk/run/dash/hurt/death, weapon-board frames while attacking.
func _draw_sprites() -> void:
	var dead := health != null and health.is_dead()
	_form_mat.set_shader_parameter("shift", 0.0)
	_form_mat.set_shader_parameter("steel_mix", 0.0)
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
		var di := 0 if _death_t < 0.1 else (1 if _death_t < 0.24 else (2 if _death_t < 0.42 else (3 if _death_t < 0.6 else (4 if _death_t < 0.78 else 5))))
		var dtex := WeaponArt.hero_sheet("dead", di)
		if dtex != null:
			_draw_tex(dtex, 1.0, mod, Vector2.ZERO, Vector2.ONE, 0.0, SHEET_H)
		else:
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
	if id == "bow" and (weapons.charging or (weapons.anim > 0.0 and not is_dashing())) and _draw_bow(mod):
		return
	if id == "gun" and weapons.anim > 0.0 and not is_dashing() and _draw_gun_blast(mod):
		return
	if id == "spear" and weapons.charging and _draw_spear_charge(mod):
		return
	if col >= 0 and ATTACKS.has(id) and not weapons.charging and _draw_sheet_attack(id, mod):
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
		var dsh := WeaponArt.hero_sheet("run", 3)   # a long-stride run frame, stretched and leaned into the dash
		if dsh != null:
			_draw_tex(dsh, 1.0, mod, Vector2.ZERO, Vector2(1.14, 0.94), 0.12, RUN_H)
		else:
			_draw_hero(3, 1.0, mod, Vector2.ZERO, Vector2(1.18, 0.92), 0.18)
	elif _hurt_flash > 0.12:
		var hs := WeaponArt.hero_sheet("idle", 0)
		if hs != null:
			_draw_tex(hs, 1.0, mod, Vector2(-_look_x * 3.0, 0.0), Vector2(1.04, 0.95), -0.08, SHEET_H)
		else:
			_draw_hero(12, 1.0, mod)
	elif speed > 30.0:
		# 12-frame walk cycle from the supplied sheet (two steps); the step rate follows ground speed. Mirrored to face the travel direction.
		var rate := _run_rate(speed)
		var wt := WeaponArt.hero_sheet("walk", int(_t * rate) % 12)
		if wt != null:
			# a walk, not a run: upright, feet stay down, only a small rise as each leg passes under the body
			var st := absf(sin(_t * rate / 12.0 * TAU))
			_draw_tex(wt, 1.0, mod, Vector2(0.0, -st * 1.5), Vector2.ONE, 0.02, SHEET_H)
		else:
			_draw_hero(1 if sin(_t * 9.0) > 0.0 else 0, 1.0, mod, Vector2.ZERO, Vector2.ONE, 0.07)
	else:
		var it := WeaponArt.hero_sheet("idle", 0)   # the supplied idle frames are each redrawn (head, cape, stance shift), so cycling them made him wander
		if it != null:
			_draw_tex(it, 1.0, mod, Vector2.ZERO, Vector2(1.0, 1.0 + 0.012 * sin(_t * 2.2)), 0.0, SHEET_H)   # breathing, scaled from the feet so he stays planted
		else:
			_draw_hero(0, 1.0, mod, Vector2(0, _bob), Vector2(1.0, 1.0 + 0.012 * sin(_t * 2.5)))
	if weapons.def.has("mag") and weapons.reload_left > 0.0:
		draw_arc(Vector2(0, -60), 10.0, 0.0, TAU * (1.0 - weapons.reload_left / float(weapons.def.reload)), 16, Color(1, 0.9, 0.4), 3.0)
