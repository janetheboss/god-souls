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

## A colour as it falls on stone: a place is told by its stone, its fires and its shape, not by coloured lamps. (All places were violet, orange and turquoise at once: the user, 31 December 2026.)
static func calm(c: Color, much: float = 0.55) -> Color:
	var g := c.get_luminance()
	return Color(lerpf(c.r, g, much), lerpf(c.g, g, much), lerpf(c.b, g, much), c.a)

static func make(map: RiftMap, fd: Dictionary, laid: Terrain = null) -> Stage:
	var s := Stage.new()
	s.add_child(Terrain.build(map, fd, s, laid))
	s._sky(fd)
	s._roof(map, fd)
	return s

## Nobody sees it, only its shadow: boughs, a vault with holes in it, clouds, tall windows (FloorsData "shade").
const CANOPY := """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform int kind = 1;
uniform float much = 0.5;
varying vec2 q;
void vertex() { q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 100.0; }
void fragment() {
	float open = 0.0; vec2 sway = vec2(sin(TIME * 0.7 + q.y * 0.004), cos(TIME * 0.53 + q.x * 0.005)) * 7.0;
	if (kind == 1) { float n = textureLod(grain, (q + sway) / 1500.0, 0.0).r * 0.5 + textureLod(grain, (q + sway * 1.8) / 430.0 + 0.3, 0.0).r * 0.32 + textureLod(grain, (q + sway * 3.0) / 150.0 + 0.7, 0.0).r * 0.2; open = step(much, n); }
	else if (kind == 2) { float n = textureLod(grain, q / 3100.0 + 0.17, 0.0).r * 0.72 + textureLod(grain, q / 610.0, 0.0).r * 0.28; open = step(much, n); vec2 b = abs(fract(vec2(q.x + q.y * 0.12, q.y - q.x * 0.12) / vec2(150.0, 420.0)) - 0.5); open *= step(0.055, b.x) * step(0.03, b.y); }
	else if (kind == 3) { float n = textureLod(grain, q / 6200.0 + vec2(TIME * 0.0021, TIME * 0.0009), 0.0).r * 0.7 + textureLod(grain, q / 1700.0 + vec2(TIME * 0.0035, 0.0), 0.0).r * 0.3; float dots = fract(52.98 * fract(dot(floor(q / 2.0), vec2(0.0671, 0.00584)))); open = step(much + (dots - 0.5) * 0.09, n); }
	else if (kind == 4) { vec2 c = vec2(520.0, 980.0); vec2 id = floor(q / c); vec2 p = (fract(vec2(q.x - q.y * 0.42, q.y) / c) - 0.5) * c; id = floor(vec2(q.x - q.y * 0.42, q.y) / c); p.y = -p.y; p.x = abs(p.x); float arch = p.y < -120.0 ? length(vec2(p.x + 70.0, p.y + 120.0)) - 205.0 : p.x - 135.0; open = step(arch, 0.0) * step(p.y, 330.0); open *= step(7.0, p.x) * step(0.075, abs(fract(p.y / 88.0) - 0.5)) * step(0.05, abs(fract(p.x / 66.0) - 0.5)); open *= step(much, fract(sin(dot(id, vec2(12.98, 78.23))) * 43758.5)); }
	else { float n = textureLod(grain, (q + sway) / 1300.0, 0.0).r; float n2 = textureLod(grain, (q - sway) / 520.0 + 0.4, 0.0).r; open = step(0.045, abs(n - 0.5)) * step(0.03, abs(n2 - 0.47)); }
	if (open > 0.5) discard;
}
"""
static var _canopy: Shader
func _roof(map: RiftMap, fd: Dictionary) -> void:
	if not fd.has("shade") or DisplayServer.get_name() == "headless": return
	if _canopy == null:
		_canopy = Shader.new()
		_canopy.code = CANOPY
	var m := ShaderMaterial.new()
	m.shader = _canopy
	m.set_shader_parameter("grain", Spells.noise())
	m.set_shader_parameter("kind", fd.shade[0])
	m.set_shader_parameter("much", fd.shade[1])
	var pm := PlaneMesh.new()
	pm.size = Vector2(map.w * RiftMap.CELL + 5000.0, map.h * RiftMap.CELL / sin(PITCH) + 5000.0) * U
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.layers = 1 << 5      # only the sun knows of it
	mi.position = at(Vector2(map.w, map.h) * RiftMap.CELL * 0.5) + Vector3(0, 9.0, 0)
	add_child(mi)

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
	var cool := calm(Color(fd.get("sky", "8fa6d8")))      # what no fire reaches is cold: only so a fire is warm
	env.ambient_light_color = cool
	env.ambient_light_energy = fd.get("ambient", 0.3) * 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.42
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()   # a cold light from above and behind: it gives every wall its shadow
	sun.rotation = Vector3(deg_to_rad(-37.0), deg_to_rad(-52.0), 0)      # low, from the upper left: long shadows
	sun.light_color = Color(fd.sun_col) if fd.has("sun_col") else cool.lerp(Color.WHITE, 0.25)
	sun.light_energy = fd.get("sun", 0.85) * 1.9
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 80.0
	sun.shadow_blur = 1.6
	add_child(sun)
	add_to_group("stage")
	lamp = _omni(Color(1.0, 0.85, 0.68), 540.0, 2.5)
	lamp.light_specular = 0.06       # no white dot of it in every puddle
	lamp.shadow_caster_mask = 0xFFFFF & ~8 & ~Terrain.LAYER & ~32   # he carries it: it does not throw his own shadow under him
	for i in 10:
		var l := _omni(Color.WHITE, 200.0, 0.0)
		l.visible = false
		_sparks.append(l)
		_spark_t.append(0.0)
	RenderingServer.frame_pre_draw.connect(_follow)
	Spells.open(self)
	look()

## As fine as he wants it (Looks).
func look() -> void:
	lamp.shadow_enabled = Looks.quality > 0
	sun.directional_shadow_max_distance = 80.0
	sun.shadow_blur = 1.6 if Looks.quality > 0 else 0.0
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][Looks.quality])      # or the shade of the boughs is a sieve

## Nothing lies in there: a pool has been laid (Terrain "strew").
func clear_of(r: Rect2) -> void:
	for n in ground.get_children():
		if not n.has_meta("strew"): continue
		var mm := (n as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			var t := mm.get_instance_transform(i)
			if r.has_point(Vector2(t.origin.x / U, t.origin.z / U * sin(PITCH))): mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), t.origin))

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
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID      # two pictures for each instead of six: a horde casts sixty shadows
	l.layers = 3   # both eyes
	add_child(l)
	return l

## A flame at p, `up` px above the floor.
func torch(p: Vector2, up: float, col: Color, reach: float = 330.0, power: float = 2.6) -> OmniLight3D:
	var l := _omni(col, reach, power)
	l.position = at(p, up)
	l.shadow_caster_mask = 0xFFFFF & ~Terrain.LAYER & ~32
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
	power *= Spells.voice * (0.5 if Spells.theirs else 1.0)
	power /= 1.0 + 0.4 * _sparks.filter(func(q: OmniLight3D) -> bool: return q.visible).size()      # ten blasts at once are no ten suns
	l.light_energy = power
	l.visible = true
	l.set_meta("fade", power / maxf(sec, 0.05))
	_spark_t[best] = sec

## A body nobody sees, only its shadow: r px round, h px tall. It goes where `who` goes (null: it stays at p).
func shade(who: Node2D, p: Vector2, r: float, h: float, lift: float = 0.0) -> void:
	if who != null and not who is Player: 
		_shades.append([who, null, h * 0.5 + lift, Vector3(r * U, maxf(h * U / cos(PITCH), r * U * 2.0) * 0.5, r * U)])
		return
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

## The shadows of all foes and helpers are one thing to draw, for every light: a horde of sixty took five hundred calls.
const HORDE := 200
var _horde: MultiMesh
func _herd() -> void:
	_horde = MultiMesh.new()
	_horde.transform_format = MultiMesh.TRANSFORM_3D
	var c := CapsuleMesh.new()
	c.radius = 1.0
	c.height = 3.0
	c.radial_segments = 8
	c.rings = 2
	_horde.mesh = c
	_horde.instance_count = HORDE
	_horde.visible_instance_count = 0
	_horde.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(240, 60, 240))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _horde
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(mi)

func _process(delta: float) -> void:
	_t += delta
	var many := 0
	for i in range(_shades.size() - 1, -1, -1):
		var s: Array = _shades[i]
		if is_instance_valid(s[0]) and (s[0] as Node).is_inside_tree():
			var p := at(where(s[0] as Node2D) + Vector2(0, 14), s[2] as float)
			if s[1] != null: (s[1] as Node3D).position = p
			elif many < HORDE and (s[0] as Node2D).visible and p.distance_squared_to(lamp.position) < 200.0:
				if _horde == null: _herd()
				var big: Vector3 = s[3]
				_horde.set_instance_transform(many, Transform3D(Basis.from_scale(Vector3(big.x, big.y / 1.5, big.z)), p))
				many += 1
		else:
			if s[1] != null: (s[1] as Node).queue_free()
			_shades.remove_at(i)
	if _horde != null: _horde.visible_instance_count = many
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
			torches[order[i]].shadow_enabled = i < Looks.shadowed()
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
