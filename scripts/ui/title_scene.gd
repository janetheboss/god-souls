class_name TitleScene
extends SubViewport
## What stands behind the title: the Rift Gate at night, solid and burning, and before it the hero he played last, in what he wears. The models are the town's and the
## heroes' own; only the light and the eye are made for here.

const HIGH := 1.78            ## how tall he stands (metres); all else by that measure
const RED := Color(1.0, 0.2, 0.09)
const FIRE := Color(1.0, 0.5, 0.18)

var _t: float = 0.0
var _cam: Camera3D
var _hole: MeshInstance3D
var _lamps: Array = []         ## [the light, how bright, its own beat]
var _hero: Node3D = null
var _body: Dictionary = {}     ## what Puppets needs to know of him
var _turn: float = 0.0         ## he has just stepped forward: 1 .. 0
var _bones: Skeleton3D
var _soles: Array = []         ## [bone of a foot, how high it is when he stands flat on the ground]
var _how: Array = []           ## his line of STANCE
var _arm: String = ""

## How he stands here with each weapon, so that one sees it: [clip, how it is held, how far he is turned]. Held: "stand", on the floor beside him; "down", its
## head on the floor; else where its point is turned, for what is in the right hand (in the left one it is the mirror of that).
static var STANCE: Dictionary = {
	"sword": ["Idle", Vector3(-0.62, -0.52, 0.45), -0.16], "hammer": ["Idle", "down", -0.16], "spear": ["Idle_Lantern", "stand", -0.16], "bow": ["Idle", Vector3(-0.12, 1.0, 0.05), -0.16],
	"gun": ["Idle", Vector3(-0.5, -0.62, 0.45), -0.16], "daggers": ["Idle", Vector3(-0.55, -0.62, 0.45), -0.16], "claws": ["Idle", Vector3(-0.42, -0.8, 0.35), -0.16],
	"staff": ["Idle_Lantern", "stand", -0.16], "axe": ["Idle", "down", -0.16], "orb": ["Idle_Talking", "", -0.16]}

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
	_hole.set_instance_shader_parameter("col", Color(0.62, 0.035, 0.02))
	_hole.set_instance_shader_parameter("a1", 0.3)
	Spells._k(_hole, 0.5)
	add_child(_hole)
	for x: float in [-1.0, 1.0]:
		_put("pillar", 4.7, Vector3(3.7 * x, 0.0, -3.9), PI * float(x > 0.0))
		_put("pillar", 5.2, Vector3(5.6 * x, 0.0, -1.7), PI * float(x > 0.0))
		_put("brazier", 1.0, Vector3(2.15 * x, 0.0, -2.5))
		_flame(Vector3(2.15 * x, 0.98, -2.5))
		_lamp(Vector3(2.15 * x, 1.7, -2.3), FIRE, 3.4, 6.5, 1.0 + x * 0.37)
	_lamp(Vector3(0.1, 2.2, -3.4), RED, 1.1, 7.0, 0.4)          # what comes out of the gate: it draws his edge
	var key := SpotLight3D.new()                                   # and a warm light from the front, so that one sees who he is
	key.position = Vector3(-2.6, 3.9, 4.2)
	key.light_color = Color(1.0, 0.87, 0.72)
	key.light_energy = 17.0
	key.light_specular = 0.35
	key.shadow_blur = 1.6
	key.spot_range = 12.0
	key.spot_angle = 24.0
	key.shadow_enabled = true
	add_child(key)
	key.look_at(Vector3(0.0, 1.0, 0.0))
	var front := OmniLight3D.new()
	front.position = Vector3(1.3, 1.5, 2.9)
	front.light_color = Color(1.0, 0.8, 0.62)
	front.light_energy = 1.3
	front.omni_range = 4.5
	front.light_specular = 0.3
	add_child(front)
	var cold := DirectionalLight3D.new()
	cold.rotation_degrees = Vector3(-30, 128, 0)
	cold.light_color = Color(0.5, 0.64, 1.0)
	cold.light_energy = 0.7
	add_child(cold)
	for x: float in [-1.0, 1.0]:      # two lights behind him draw his outline: the fire's on one side, the night's on the other
		var rim := SpotLight3D.new()
		rim.position = Vector3(2.3 * x, 2.7, -2.0)
		rim.light_color = Color(1.0, 0.42, 0.16) if x > 0.0 else Color(0.45, 0.6, 1.0)
		rim.light_energy = 14.0
		rim.spot_range = 5.0
		rim.spot_angle = 26.0
		add_child(rim)
		rim.look_at(Vector3(0.0, 1.15, 0.0))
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
	e.fog_light_color = Color(0.11, 0.035, 0.03)
	e.fog_density = 0.05
	var night := ProceduralSkyMaterial.new()      # nobody sees this sky but the steel, which has something to mirror
	night.sky_top_color = Color(0.16, 0.19, 0.3)
	night.sky_horizon_color = Color(0.62, 0.34, 0.2)
	night.ground_horizon_color = Color(0.3, 0.13, 0.08)
	night.ground_bottom_color = Color(0.03, 0.02, 0.02)
	e.sky = Sky.new()
	e.sky.sky_material = night
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.08
	return e

func _ground() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = WeaponArt.world("ground_13_a")
	m.normal_enabled = true
	m.normal_texture = WeaponArt.bump("ground_13_a", 3.0)
	m.albedo_color = Color(0.4, 0.39, 0.41)
	m.uv1_scale = Vector3(9, 9, 1)
	m.roughness = 0.5
	m.metallic_specular = 0.4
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
	_arm = arm
	_how = STANCE.get(arm, STANCE.sword)
	anim.play(_how[0])
	_bones = _hero.find_children("*", "Skeleton3D", true, false)[0]
	_soles = []
	for b in ["foot.L", "foot.R", "toe.L", "toe.R"]:
		var i := _bones.find_bone("DEF-" + b)
		if i >= 0: _soles.append([i, _bones.get_bone_global_rest(i).origin.y])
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
	_body.yaw = (_how[2] as float) - 0.9 * _turn * _turn
	_hero.rotation.y = _body.yaw
	Puppets.one(self).sway(_body, 0.16 + 0.07 * sin(_t * 0.7), delta)
	_stand()
	_hold()

## The clips were made for other legs: whichever sole is lowest stands on the floor.
func _stand() -> void:
	var low := 1.0
	for s: Array in _soles: low = minf(low, _bones.get_bone_global_pose(s[0]).origin.y - (s[1] as float))
	_hero.position.y = -low * _hero.scale.y

## What he holds, turned as STANCE says: a fighting stance would point most of it straight at whoever looks. Its flat side is shown, a shield its face.
func _hold() -> void:
	var how: Variant = _how[1]
	if how is String and how == "": return
	var k := _hero.scale.y
	var arm: Array = Puppets.HOLDS.get(_arm, [])
	var held: Array = _body.get("held", [])
	for n in held.size():
		var at: Node3D = held[n]
		var w: Node3D = at.get_child(0)
		var hand: Vector3 = at.global_transform * Vector3(0, 0.085, 0)
		var left: bool = n >= arm.size() or arm[n][1] == "L"
		if n >= arm.size():      # the shield: on his arm, its face to us
			w.global_basis = Basis(Vector3(0.25, 0.0, -1.0).normalized(), Vector3(-1.0, 0.0, -0.25).normalized(), Vector3.UP).scaled(Vector3.ONE * k)
			w.global_position = hand + Vector3(0.02, 0.0, 0.1)
			continue
		var to := Vector3(0.05, 1.0, -0.04) if how is String and how == "stand" else (Vector3(-0.06, -1.0, 0.04) if how is String else (how as Vector3) * Vector3(-1.0 if left else 1.0, 1.0, 1.0))
		to = to.normalized()
		var thin := (Vector3.BACK - to * to.z).normalized() * (-1.0 if _arm == "bow" else 1.0)      # its thin side looks at us, so its broad one lies across; a bow bends away from her
		w.global_basis = Basis(thin, to.cross(thin), to).scaled(Vector3.ONE * k)
		var box := _box(w)
		if _arm == "spear": hand += Vector3(-0.16, 0.0, 0.06)      # its head is broad: beside his face, not before it
		if how is String: hand.y = (-box.position.z if how == "stand" else box.end.z) * k
		w.global_position = hand
