class_name TitleScene
extends SubViewport
## What stands behind the title: the Rift Gate at night, solid and burning, and before it the hero he played last, in what he wears. The models are the town's and the
## heroes' own; only the light and the eye are made for here.

const HIGH := 1.86            ## how tall he stands (metres); all else by that measure
const RED := Color(1.0, 0.2, 0.09)
const FIRE := Color(1.0, 0.5, 0.18)

var _t: float = 0.0
var _cam: Camera3D
var _hole: MeshInstance3D
var _lamps: Array = []         ## [the light, how bright, its own beat]
var _hero: Node3D = null
var _body: Dictionary = {}     ## what Puppets needs to know of him
var _turn: float = 0.0         ## he has just stepped forward: 1 .. 0

func _init() -> void:
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS

func _ready() -> void:
	_cam = Camera3D.new()
	_cam.fov = 36.0
	_cam.environment = _air()
	add_child(_cam)
	_look(0.0)
	_ground()
	_put("gate", 5.4, Vector3(0.1, 0.0, -4.6))
	_hole = MeshInstance3D.new()
	_hole.mesh = Spells.mesh("disc")
	_hole.material_override = Spells._mat("swirl", false)
	_hole.position = Vector3(0.1, 0.40 * 5.4, -4.55)
	_hole.scale = Vector3(0.235, 1.0, 0.36) * 5.4
	_hole.rotation.x = PI * 0.5
	_hole.set_instance_shader_parameter("col", Color(0.85, 0.07, 0.04))
	_hole.set_instance_shader_parameter("a1", 0.3)
	Spells._k(_hole, 0.5)
	add_child(_hole)
	for x: float in [-1.0, 1.0]:
		_put("pillar", 4.7, Vector3(3.7 * x, 0.0, -3.9), PI * float(x > 0.0))
		_put("pillar", 5.2, Vector3(5.6 * x, 0.0, -1.7), PI * float(x > 0.0))
		_put("brazier", 1.0, Vector3(2.15 * x, 0.0, -2.5))
		_flame(Vector3(2.15 * x, 0.98, -2.5))
		_lamp(Vector3(2.15 * x, 1.7, -2.3), FIRE, 3.4, 6.5, 1.0 + x * 0.37)
	_lamp(Vector3(0.1, 2.2, -3.4), RED, 5.0, 9.0, 0.4)          # what comes out of the gate: it draws his edge
	var key := SpotLight3D.new()                                   # and a warm light from the front, so that one sees who he is
	key.position = Vector3(-2.6, 3.9, 4.2)
	key.light_color = Color(1.0, 0.87, 0.72)
	key.light_energy = 30.0
	key.spot_range = 12.0
	key.spot_angle = 24.0
	key.shadow_enabled = true
	add_child(key)
	key.look_at(Vector3(0.0, 1.0, 0.0))
	var front := OmniLight3D.new()
	front.position = Vector3(1.3, 1.5, 2.9)
	front.light_color = Color(1.0, 0.8, 0.62)
	front.light_energy = 1.5
	front.omni_range = 4.5
	front.light_specular = 0.3
	add_child(front)
	var cold := DirectionalLight3D.new()
	cold.rotation_degrees = Vector3(-30, 128, 0)
	cold.light_color = Color(0.5, 0.64, 1.0)
	cold.light_energy = 0.8
	add_child(cold)
	_embers()

func _air() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.028, 0.012, 0.014)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.36, 0.44)
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.1
	e.fog_enabled = true
	e.fog_light_color = Color(0.2, 0.055, 0.035)
	e.fog_density = 0.055
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.08
	return e

func _ground() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = WeaponArt.world("ground_13_a")
	m.normal_enabled = true
	m.normal_texture = WeaponArt.bump("ground_13_a", 3.0)
	m.albedo_color = Color(0.5, 0.45, 0.45)
	m.uv1_scale = Vector3(9, 9, 1)
	m.roughness = 0.5
	m.metallic_specular = 0.6
	var n := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(36, 36)
	n.mesh = p
	n.material_override = m
	add_child(n)

func _put(id: String, high: float, at: Vector3, turn: float = 0.0) -> void:
	var n: Node3D = (load("res://art/models/p_%s.glb" % id) as PackedScene).instantiate()
	add_child(n)
	var box := _box(n)
	n.scale = Vector3.ONE * high / maxf(box.size.y, 0.01)
	n.position = at - Vector3.UP * box.position.y * n.scale.y
	n.rotation.y = turn

static func _box(n: Node3D) -> AABB:
	var box := AABB()
	for m in n.find_children("*", "MeshInstance3D", true, false): box = box.merge((m as MeshInstance3D).get_aabb())
	return box

func _lamp(at: Vector3, c: Color, e: float, far: float, beat: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = c
	l.light_energy = e
	l.omni_range = far
	add_child(l)
	_lamps.append([l, e, beat])

func _sparks(n: int, life: float, big: float, c: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * big
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Spells.soft()
	m.disable_fog = true
	q.material = m
	p.mesh = q
	p.amount = n
	p.lifetime = life
	p.preprocess = life
	p.color = c
	p.direction = Vector3.UP
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.add_point(0.18, Color.WHITE)
	fade.set_color(fade.get_point_count() - 1, Color(1, 0.4, 0.2, 0))
	p.color_ramp = fade
	return p

func _flame(at: Vector3) -> void:
	for q in [[34, 0.85, 0.34, Color(1.0, 0.36, 0.07, 0.24), 1.3], [18, 0.55, 0.18, Color(1.0, 0.72, 0.3, 0.3), 1.0]]:
		var p := _sparks(q[0], q[1], q[2], q[3])
		p.position = at
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.13
		p.spread = 9.0
		p.gravity = Vector3.ZERO
		p.initial_velocity_min = (q[4] as float) * 0.7
		p.initial_velocity_max = q[4]
		p.scale_amount_min = 0.6
		var thin := Curve.new()
		thin.add_point(Vector2(0, 0.75))
		thin.add_point(Vector2(0.25, 1.0))
		thin.add_point(Vector2(1, 0.1))
		p.scale_amount_curve = thin
		add_child(p)

func _embers() -> void:
	var p := _sparks(70, 7.0, 0.035, Color(1.0, 0.5, 0.2))
	p.position = Vector3(0, 0.0, -1.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(5.0, 0.1, 3.5)
	p.spread = 25.0
	p.gravity = Vector3(0.05, 0.1, 0.0)
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.5
	p.scale_amount_min = 0.4
	add_child(p)

## Who stands there: a class, in what the save has it wear.
func hero(save: Dictionary, cls: String) -> void:
	if _hero != null: _hero.queue_free()
	var d := ClassData.get_def(cls)
	var id: String = d.body
	_hero = (load(Puppets.DIR + id + ".glb") as PackedScene).instantiate()
	add_child(_hero)
	_hero.scale = Vector3.ONE * HIGH / maxf(_box(_hero).size.y, 0.01)
	var has := _hero.find_children("*", "AnimationPlayer", true, false)
	var anim: AnimationPlayer = has[0] if not has.is_empty() else AnimationPlayer.new()
	if has.is_empty():
		_hero.add_child(anim)
		anim.root_node = anim.get_path_to(_hero)
	if not anim.has_animation("Walk"): anim.add_animation_library("", Puppets._library())
	_body = {"node": _hero, "id": id, "yaw": 0.0}
	var relics := Chest.state(save, cls).relics
	var arm: String = RelicsData.get_def(relics.get("weapon", "") as String).get("weapon", d.arm)
	anim.play("Idle" if arm == "claws" else Player.MOVES3.get(arm, Player.MOVES3.sword).idle)      # (the guard with claws is a crouch)
	var pp := Puppets.one(self)
	pp.arm(_body, arm, Color.WHITE, d.get("shield", false) as bool, relics.get("weapon", "") as String)
	var sid := LookData.dressed(relics)
	pp.dye(_body, LookData.SETS.get(sid, {}), pp.wear(_body, LookData.worn(relics, "head"), LookData.worn(relics, "shoulders"), WeaponArt.worn("back_" + sid) if sid != "" and RelicsData.set_count(relics, sid) >= 4 else null))
	_turn = 1.0

func _look(_d: float) -> void:
	var at := Vector3(-0.34 + 0.10 * sin(_t * 0.21), 1.24 + 0.03 * sin(_t * 0.33), 4.6)
	_cam.look_at_from_position(at, Vector3(-0.34 + 0.04 * sin(_t * 0.21), 1.24, 0.0))

func _process(delta: float) -> void:
	_t += delta
	_look(delta)
	for l in _lamps: (l[0] as OmniLight3D).light_energy = (l[1] as float) * (1.0 + 0.10 * sin(_t * 7.0 * (l[2] as float)) + 0.07 * sin(_t * 13.0 * (l[2] as float) + 1.0))
	if _hero == null: return
	_turn = move_toward(_turn, 0.0, delta * 1.6)
	_body.yaw = -0.16 - 0.9 * _turn * _turn
	_hero.rotation.y = _body.yaw
	Puppets.one(self).sway(_body, 0.16 + 0.07 * sin(_t * 0.7), delta)
