class_name Stage
extends Node3D
## The solid world under the fight. Everything that fights stays on the flat 2D canvas; what it stands on is real 3D: a floor,
## rock and masonry with height, torches that light them, shadows. The camera is orthographic and tilted, and the depth of the
## floor is stretched by exactly what the tilt squeezes, so a point of the floor lies on screen where the 2D world has it:
## clicks, collisions and warnings need no knowledge of any of this.
## Units: U per 2D pixel. A height is given in the pixels it covers on screen.

const U := 0.01
const PITCH := deg_to_rad(52.0)
const SHADOWED := 3               ## torches near him that cast shadows; the rest only shine
const LIT := 20                   ## and past these the rest are out: they are off the screen

var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var lamp: OmniLight3D                 ## goes with the hero
var torches: Array[OmniLight3D] = []
var _flicker: PackedFloat32Array = []
var _shades: Array = []               ## [the 2D node, its shadow body, px above the floor]
var _sparks: Array[OmniLight3D] = []  ## short lights of blasts and spells
var _spark_t: PackedFloat32Array = []
var _t: float = 0.0

## The fight goes in sixty steps a second; a fast screen shows what lies between them. The engine draws those marked by actor() between
## their last two places; whatever follows them in 3D asks where() they are seen, and bodies ask late() for the moment that is shown.
static var smooth: bool = false
static func frac() -> float:
	return Engine.get_physics_interpolation_fraction() if smooth else 1.0

## Seconds what is seen lies behind the last step (never above nought).
static func late() -> float:
	return (frac() - 1.0) / Engine.physics_ticks_per_second

static func actor(n: Node2D) -> void:
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	n.set("was", n.global_position)

static func where(n: Node2D) -> Vector2:
	var w: Variant = n.get("was") if smooth else null
	return n.global_position if w == null else (w as Vector2).lerp(n.global_position, Engine.get_physics_interpolation_fraction())

## A clock that ticks with the game's step, at the moment that is on the screen.
static func seen(clock: float) -> float:
	return maxf(clock + late(), 0.0)

## What takes its time to make (a foe, what an elite wears, the bar over someone, the fire on him) is made one to a picture: true for whoever asks first.
## A blow that struck fourteen brought fourteen bars at once, and the game stood still for it.
static var _turn := -1
static func turn() -> bool:
	if _turn == Engine.get_process_frames(): return false
	_turn = Engine.get_process_frames()
	return true

## It is somewhere else at once: nothing is drawn between.
static func jumped(n: Node2D) -> void:
	n.set("was", n.global_position)
	n.reset_physics_interpolation()

static func at(p: Vector2, up: float = 0.0) -> Vector3:
	return Vector3(p.x * U, up * U / cos(PITCH), p.y * U / sin(PITCH))

## The lobby: black marble laid flat and its painted back wall stood upright: fires light them, the hero and the shrines throw shadows on them. wall_y: where the wall meets the floor.
static func lobby(size: Vector2, wall_y: float, fd: Dictionary) -> Stage:
	var s := Stage.new()
	var k := Vector2(U / sin(PITCH), U / cos(PITCH))
	var slab := func(tex: Texture2D, px: Vector2, bump: float) -> MeshInstance3D:
		var im := tex.get_image()
		if im.is_compressed(): im.decompress()
		im.convert(Image.FORMAT_L8)
		im.convert(Image.FORMAT_RGBA8)
		im.bump_map_to_normal_map(bump)
		im.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.normal_enabled = true
		m.normal_texture = ImageTexture.create_from_image(im)
		m.roughness = 0.62
		m.metallic_specular = 0.45
		m.albedo_color = Color(0.95, 0.93, 0.92)
		var q := QuadMesh.new()
		q.size = px
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		s.add_child(mi)
		return mi
	s.add_child(Terrain.hall(size, fd))
	var back: MeshInstance3D = slab.call(WeaponArt.world("hub_wall"), Vector2(size.x * U, wall_y * k.y), 5.0)
	back.position = at(Vector2(size.x * 0.5, wall_y), wall_y * 0.5)
	s._sky(fd)
	return s

## A carpet on the floor, lit with it and under whatever lies or stands there.
func cloth(tex: Texture2D, r: Rect2) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.95
	m.metallic_specular = 0.1
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var q := QuadMesh.new()
	q.size = Vector2(r.size.x * U, r.size.y * U / sin(PITCH))
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.rotation.x = -PI * 0.5
	mi.position = at(r.get_center(), 0.4)
	add_child(mi)

static func make(map: RiftMap, fd: Dictionary, laid: Terrain = null) -> Stage:
	var s := Stage.new()
	s.add_child(Terrain.build(map, fd, s, laid))
	s._sky(fd)
	return s

func _sky(fd: Dictionary) -> void:
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.1
	cam.far = 120.0
	cam.rotation = Vector3(-PITCH, 0, 0)
	add_child(cam)
	cam.current = true
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.008, 0.012)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = (fd.tint as Color).lerp(fd.accent as Color, 0.12)
	env.ambient_light_energy = fd.get("ambient", 0.24)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()   # a cold light from above and behind: it gives every wall its shadow
	sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(-38.0), 0)
	sun.light_color = (fd.accent as Color).lerp(Color(0.72, 0.8, 1.0), 0.75)
	sun.light_energy = fd.get("sun", 0.5)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 80.0
	sun.shadow_blur = 1.6
	add_child(sun)
	lamp = _omni(Color(1.0, 0.8, 0.58), 540.0, 2.7)
	lamp.shadow_enabled = true
	lamp.light_specular = 0.06       # no white dot of it in every puddle
	lamp.shadow_caster_mask = 0xFFFFF & ~8 & ~Terrain.LAYER   # he carries it: it does not throw his own shadow under him
	for i in 10:
		var l := _omni(Color.WHITE, 200.0, 0.0)
		l.visible = false
		_sparks.append(l)
		_spark_t.append(0.0)
	RenderingServer.frame_pre_draw.connect(_follow)
	Spells.open(self)

var _floors: Array = []               ## [material of a floor, how bright it is]
var ground: Node3D                    ## the rift's floor and walls (Terrain)
var _dim := 1.0
func floor_of(m: ShaderMaterial, bright: float) -> void:
	_floors.append([m, bright])

## Other ground from this picture on (Upheaval). The old one, unseen, is given back.
func reground(root: Node3D, t: Terrain, bright: float) -> Node3D:
	var was := ground
	was.visible = false
	root.visible = true
	ground = root
	_floors.pop_front()      # the ground is the first floor there was
	_floors.push_front([t._ground, bright])
	t._ground.set_shader_parameter("bright", bright * _dim)
	return was

## A torch goes out for good.
func snuff(l: OmniLight3D) -> void:
	var i := torches.find(l)
	if i >= 0:
		torches.remove_at(i)
		_flicker.remove_at(i)
	l.queue_free()

## The floor grows dark, that what is drawn on it can be seen: a boss has woken. 1: as it was.
func dim(to: float, sec: float) -> void:
	create_tween().tween_method(func(k: float) -> void:
		_dim = k
		for f in _floors: (f[0] as ShaderMaterial).set_shader_parameter("bright", (f[1] as float) * k), _dim, to, sec)

func _omni(col: Color, reach: float, power: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.omni_range = reach * U * 1.5
	l.omni_attenuation = 1.2
	l.light_energy = power
	l.light_specular = 0.35
	l.shadow_blur = 1.5
	l.layers = 3   # both eyes
	add_child(l)
	return l

## A flame at p, `up` px above the floor.
func torch(p: Vector2, up: float, col: Color, reach: float = 330.0, power: float = 2.6) -> OmniLight3D:
	var l := _omni(col, reach, power)
	l.position = at(p, up)
	l.shadow_caster_mask = 0xFFFFF & ~Terrain.LAYER
	torches.append(l)
	_flicker.append(power)
	return l

## A blast or a spell lights the walls for a moment.
func spark(p: Vector2, col: Color, reach: float = 260.0, power: float = 4.0, sec: float = 0.3) -> void:
	var best := 0
	for i in _sparks.size():
		if _spark_t[i] < _spark_t[best]:
			best = i
	var l := _sparks[best]
	l.position = at(p, 46.0)
	l.light_color = col
	l.omni_range = reach * U * 1.5
	l.light_energy = power
	l.visible = true
	l.set_meta("fade", power / maxf(sec, 0.05))
	_spark_t[best] = sec

## A body nobody sees, only its shadow: r px round, h px tall. It goes where `who` goes (null: it stays at p).
func shade(who: Node2D, p: Vector2, r: float, h: float, lift: float = 0.0) -> void:
	var m := MeshInstance3D.new()
	var c: PrimitiveMesh = CapsuleMesh.new() if who != null else CylinderMesh.new()
	if c is CapsuleMesh:
		(c as CapsuleMesh).radius = r * U
		(c as CapsuleMesh).height = maxf(h * U / cos(PITCH), r * U * 2.0)
		(c as CapsuleMesh).radial_segments = 8
		(c as CapsuleMesh).rings = 2
	else:
		(c as CylinderMesh).top_radius = r * U * 0.9
		(c as CylinderMesh).bottom_radius = r * U
		(c as CylinderMesh).height = h * U / cos(PITCH)
		(c as CylinderMesh).radial_segments = 10
	m.mesh = c
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	m.position = at(p, h * 0.5 + lift)
	if who is Player:
		m.layers = 8
	add_child(m)
	if who != null:
		_shades.append([who, m, h * 0.5 + lift])

func _process(delta: float) -> void:
	_t += delta
	for i in range(_shades.size() - 1, -1, -1):
		var s: Array = _shades[i]
		if is_instance_valid(s[0]) and (s[0] as Node).is_inside_tree():
			(s[1] as Node3D).position = at(where(s[0] as Node2D) + Vector2(0, 14), s[2] as float)
		else:
			(s[1] as Node).queue_free()
			_shades.remove_at(i)
	for i in _sparks.size():
		if _spark_t[i] > 0.0:
			_spark_t[i] -= delta
			_sparks[i].light_energy = maxf(_sparks[i].light_energy - (_sparks[i].get_meta("fade") as float) * delta, 0.0)
			_sparks[i].visible = _spark_t[i] > 0.0
	for i in torches.size():
		if not torches[i].visible: continue
		torches[i].light_energy = _flicker[i] * (1.0 + 0.1 * sin(_t * 9.0 + i * 1.7) + 0.07 * sin(_t * 23.0 + i))
	if Engine.get_process_frames() % 20 == 0 and not torches.is_empty():   # only the nearest cast shadows
		var order := range(torches.size())
		order.sort_custom(func(a: int, b: int) -> bool: return torches[a].position.distance_squared_to(lamp.position) < torches[b].position.distance_squared_to(lamp.position))
		for i in order.size():
			torches[order[i]].shadow_enabled = i < SHADOWED
			torches[order[i]].visible = i < LIT

## Exactly over the 2D camera, shake and all, at the last moment before the frame is drawn.
func _follow() -> void:
	if not is_inside_tree():
		return
	var vp := get_viewport()
	var t := vp.get_canvas_transform()
	var size := vp.get_visible_rect().size
	var mid := t.affine_inverse() * (size * 0.5)
	var back := Vector3(0, sin(PITCH), cos(PITCH)) * 60.0
	var xf := Transform3D(Basis.from_euler(Vector3(-PITCH, 0, 0)), at(mid) + back)
	cam.global_transform = xf
	cam.size = size.y / t.get_scale().y * U
	RenderingServer.camera_set_transform(cam.get_camera_rid(), xf)
	RenderingServer.camera_set_orthogonal(cam.get_camera_rid(), cam.size, cam.near, cam.far)

func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_follow):
		RenderingServer.frame_pre_draw.disconnect(_follow)
