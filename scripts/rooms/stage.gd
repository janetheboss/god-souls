class_name Stage
extends Node3D
## The solid world under the fight. Everything that fights stays on the flat 2D canvas; what it stands on is real 3D: a floor,
## rock and masonry with height, torches that light them, shadows. The camera is orthographic and tilted, and the depth of the
## floor is stretched by exactly what the tilt squeezes, so a point of the floor lies on screen where the 2D world has it:
## clicks, collisions and warnings need no knowledge of any of this.
## Units: U per 2D pixel. A height is given in the pixels it covers on screen.

const U := 0.01
const PITCH := deg_to_rad(52.0)
const FINE := 5                   ## height samples a map cell
const WALL := 118.0               ## how high rock and walls stand, px on screen
const DEEP := 620.0               ## how far down a chasm goes
const SHADOWED := 5               ## torches near him that cast shadows; the rest only shine

const CODE := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D heights : filter_nearest, repeat_disable;
uniform sampler2D ground_a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ground_b : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wall : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roof : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // what lies on top of it
uniform sampler2D abyss : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 span;
uniform vec2 plate = vec2(1200.0, 660.0);
uniform float chasm = 0.0;
uniform float wet = 0.0;
uniform vec4 accent : source_color;
uniform vec2 k;                // 3D size of one px: along the floor (y), upward
uniform sampler2D near : filter_linear, repeat_disable;   // the floor, blurred: rock far from any path sinks into the dark
uniform vec2 grid;             // height samples
varying vec2 p;
varying float up;
varying vec3 wn;
float hash(vec2 q) { vec3 v = fract(vec3(q.xyx) * 0.1031); v += dot(v, v.yzx + 33.33); return fract((v.x + v.y) * v.z); }
float noise(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
vec2 mirror(vec2 uv) { return abs(mod(uv + 1.0, 2.0) - 1.0); }
void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz / vec2(0.01, k.x);
	vec2 uv = p / span; vec2 d = 1.0 / grid;
	up = texture(heights, uv).r;
	float dx = texture(heights, uv + vec2(d.x, 0.0)).r - texture(heights, uv - vec2(d.x, 0.0)).r;
	float dy = texture(heights, uv + vec2(0.0, d.y)).r - texture(heights, uv - vec2(0.0, d.y)).r;
	wn = normalize(vec3(-dx * k.y / (2.0 * d.x * span.x * 0.01), 1.0, -dy * k.y / (2.0 * d.y * span.y * k.x)));
	VERTEX.y = up * k.y;
}
vec3 floor_at(vec2 q) {
	float mixv = smoothstep(0.42, 0.58, noise(q / 900.0));
	return mix(texture(ground_a, mirror(q / plate)).rgb, texture(ground_b, mirror(q / plate * vec2(0.83, 0.91) + 0.37)).rgb, mixv);
}
float lum(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
vec3 rock(vec2 q, vec3 w) {   // seen from three sides, blended, so no seam shows where it turns
	return texture(wall, vec2(q.x, -up) / 430.0).rgb * w.z + texture(wall, vec2(q.y, -up) / 430.0).rgb * w.x + texture(roof, q / 560.0).rgb * w.y;
}
void fragment() {
	vec3 n; vec3 c;
	const float STEP = 2.0;
	if (abs(up) < 2.5) {
		c = floor_at(p);
		float l = lum(c);
		vec2 g = vec2(lum(floor_at(p + vec2(STEP, 0.0))) - l, lum(floor_at(p + vec2(0.0, STEP))) - l) * 5.0;
		n = normalize(vec3(-g.x, 1.0, -g.y));
		c *= 1.3;
		ROUGHNESS = mix(0.78, 0.3, wet * smoothstep(0.35, 0.1, l));
		SPECULAR = 0.45;
	} else {
		n = normalize(wn);
		vec3 w = pow(abs(n), vec3(5.0)); w /= max(w.x + w.y + w.z, 0.001);
		c = rock(p, w);
		float l = lum(c);
		vec2 g = vec2(lum(rock(p + vec2(STEP, 0.0), w)) - l, lum(rock(p + vec2(0.0, STEP), w)) - l) * 4.0;
		n = normalize(n - vec3(g.x, 0.0, g.y));
		float open = texture(near, p / span).r;
		if (chasm > 0.5) {                      // the cliffs go down into cloud
			float d = clamp(-up / 620.0, 0.0, 1.0);
			EMISSION = texture(abyss, mirror(p / vec2(1900.0, 1080.0))).rgb * 0.6 * smoothstep(0.5, 1.0, d);
			c *= 1.4 * (1.0 - smoothstep(0.1, 0.8, d));
		} else {
			c *= mix(1.5, 0.62, w.y) * mix(0.1, 1.0, smoothstep(0.0, 0.3, open));
		}
		ROUGHNESS = 0.86;
		SPECULAR = 0.3;
	}
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
"""
static var _shader: Shader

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

## It is somewhere else at once: nothing is drawn between.
static func jumped(n: Node2D) -> void:
	n.set("was", n.global_position)
	n.reset_physics_interpolation()

static func at(p: Vector2, up: float = 0.0) -> Vector3:
	return Vector3(p.x * U, up * U / cos(PITCH), p.y * U / sin(PITCH))

## The lobby: its painted flagstones laid flat and its painted back wall stood upright, exactly where they were, but real: fires light
## them, the hero and the shrines throw shadows on them. wall_y: where the wall meets the floor.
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
	var ground: MeshInstance3D = slab.call(WeaponArt.world("floor_5_0"), Vector2(size.x * U, (size.y - wall_y) * k.x), 6.0)
	ground.rotation.x = -PI * 0.5
	ground.position = at(Vector2(size.x * 0.5, (size.y + wall_y) * 0.5))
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

static func make(map: RiftMap, fd: Dictionary) -> Stage:
	var s := Stage.new()
	s._ground(map, fd)
	s._sky(fd)
	return s

## The floor and all the rock as one sheet with heights: flat where he can walk; elsewhere it stands up sharply at the back of
## every space, and rises gently away from the near side, so nothing ever hides the floor behind it.
static func heights(map: RiftMap, chasm: bool) -> Image:
	var gw := map.w * FINE
	var gh := map.h * FINE
	var im := map.image()
	im.convert(Image.FORMAT_L8)
	im.resize(gw, gh, Image.INTERPOLATE_BILINEAR)
	var v := im.get_data()
	var ns := FastNoiseLite.new()
	ns.seed = map.w * 7 + map.start.y
	ns.frequency = 0.055
	var rough := not RiftMap.BUILT.has(map.layout)
	var nd := ns.get_image(gw, gh, false, false, false).get_data() if rough else PackedByteArray()
	var out := PackedFloat32Array()
	out.resize(gw * gh)
	var px := RiftMap.CELL / FINE
	for x in gw:
		var b := 60.0      # px of rock since the last floor to the north
		var i := x
		for y in gh:
			var here := float(v[i])
			if rough:
				here += (nd[i] - 128) * 0.28
			if here >= 128.0:
				b = 0.0
				out[i] = 0.0
			else:
				var edge := minf((128.0 - here) / 42.0, 1.0)   # the last step up follows the true edge, not the samples: no staircase
				if chasm:
					out[i] = -DEEP * edge
				else:
					b += px
					out[i] = minf(b * 0.86, WALL + (nd[i] * 0.22 - 28.0 if rough else 0.0)) * edge
			i += gw
	return Image.create_from_data(gw, gh, false, Image.FORMAT_RF, out.to_byte_array())

func _ground(map: RiftMap, fd: Dictionary) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var art := fd.art as int
	var mt := ShaderMaterial.new()
	mt.shader = _shader
	var chasm: bool = fd.get("chasm", false)
	var span := Vector2(map.w, map.h) * RiftMap.CELL
	mt.set_shader_parameter("heights", ImageTexture.create_from_image(heights(map, chasm)))
	mt.set_shader_parameter("grid", Vector2(map.w, map.h) * FINE)
	var soft := map.image()
	soft.resize(map.w / 5, map.h / 5, Image.INTERPOLATE_TRILINEAR)
	soft.resize(map.w * 2, map.h * 2, Image.INTERPOLATE_CUBIC)
	mt.set_shader_parameter("near", ImageTexture.create_from_image(soft))
	mt.set_shader_parameter("ground_a", WeaponArt.world("floor_%d_0" % fd.get("ground", art)))
	mt.set_shader_parameter("ground_b", WeaponArt.world("floor_%d_%d" % [fd.get("ground", art), fd.get("second", 1)]))
	mt.set_shader_parameter("wall", WeaponArt.world("wall_%d" % fd.get("wall", art)))
	var over := WeaponArt.world("roof_%d" % fd.get("wall", art))
	mt.set_shader_parameter("roof", over if over != null else WeaponArt.world("wall_%d" % fd.get("wall", art)))
	mt.set_shader_parameter("abyss", WeaponArt.world("abyss_%d" % art))
	mt.set_shader_parameter("span", span)
	mt.set_shader_parameter("plate", Vector2(1200, 660) * float(fd.get("plate", 1.0)))
	mt.set_shader_parameter("chasm", 1.0 if chasm else 0.0)
	mt.set_shader_parameter("wet", fd.get("wet", 0.5))
	mt.set_shader_parameter("accent", fd.accent)
	mt.set_shader_parameter("k", Vector2(U / sin(PITCH), U / cos(PITCH)))
	var cells := 16      # in pieces, so only what is seen is drawn
	for cy in range(0, map.h, cells):
		for cx in range(0, map.w, cells):
			var n := Vector2i(mini(cells, map.w - cx), mini(cells, map.h - cy))
			var pm := PlaneMesh.new()
			pm.size = Vector2(n.x * RiftMap.CELL * U, n.y * RiftMap.CELL * U / sin(PITCH))
			pm.subdivide_width = n.x * FINE - 1
			pm.subdivide_depth = n.y * FINE - 1
			var mi := MeshInstance3D.new()
			mi.mesh = pm
			mi.material_override = mt
			mi.position = at((Vector2(cx, cy) + Vector2(n) * 0.5) * RiftMap.CELL)
			mi.custom_aabb = AABB(Vector3(-pm.size.x * 0.5, -DEEP * U * 2.0, -pm.size.y * 0.5), Vector3(pm.size.x, (DEEP + WALL * 1.5) * U * 2.0, pm.size.y))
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
	env.ambient_light_color = (fd.tint as Color).lerp(fd.accent as Color, 0.12)
	env.ambient_light_energy = fd.get("ambient", 0.24)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 0.7
	env.ssao_intensity = 2.6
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
	lamp.shadow_caster_mask = 0xFFFFF & ~8   # he carries it: it does not throw his own shadow under him
	for i in 10:
		var l := _omni(Color.WHITE, 200.0, 0.0)
		l.visible = false
		_sparks.append(l)
		_spark_t.append(0.0)
	RenderingServer.frame_pre_draw.connect(_follow)
	Spells.open(self)

func _omni(col: Color, reach: float, power: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.omni_range = reach * U * 1.5
	l.omni_attenuation = 1.2
	l.light_energy = power
	l.light_specular = 0.7
	l.shadow_blur = 1.5
	l.layers = 3   # both eyes
	add_child(l)
	return l

## A flame at p, `up` px above the floor.
func torch(p: Vector2, up: float, col: Color, reach: float = 330.0, power: float = 2.6) -> OmniLight3D:
	var l := _omni(col, reach, power)
	l.position = at(p, up)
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
		torches[i].light_energy = _flicker[i] * (1.0 + 0.1 * sin(_t * 9.0 + i * 1.7) + 0.07 * sin(_t * 23.0 + i))
	if Engine.get_process_frames() % 20 == 0 and not torches.is_empty():   # only the nearest cast shadows
		var order := range(torches.size())
		order.sort_custom(func(a: int, b: int) -> bool: return torches[a].position.distance_squared_to(lamp.position) < torches[b].position.distance_squared_to(lamp.position))
		for i in order.size():
			torches[order[i]].shadow_enabled = i < SHADOWED
			torches[order[i]].visible = i < 24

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
