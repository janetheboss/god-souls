class_name Dressing
extends RefCounted
## What stands and lies in a rift: things in order along the back walls (lights either side of a statue), litter where a wall ends, the great
## round floor piece, light falling in, mist that crawls. It draws its own random numbers, so more or less of it never changes a fight.
## A thing against a back wall stands in the 3D world, a painting cut out and set upright, lit and throwing its shadow, for nobody can get behind
## it; the others stay on the canvas, sorted among the living.

const LIGHTS: Array = ["brazier", "candelabra"]
const SMALL: Array = ["pot", "crystal", "root", "rune"]
const HANGS: Array = ["banner"]
const GLOWS: Dictionary = {0: 460.0, 1: 330.0, 4: 460.0, 6: 520.0, 11: 380.0, 12: 330.0, 13: 420.0, 16: 420.0}   ## a light on the walls every so many px: a torch in its iron, crystals (12), the houses' windows (13)

const FLAT := "shader_type spatial;\nrender_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_never;\n" + """
uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float bright = 1.0;
uniform float strong = 1.0;
uniform float glow = 0.4;
void fragment() {
	vec4 c = texture(a, UV); float hi = max(c.r, max(c.g, c.b)); float lo = min(c.r, min(c.g, c.b));
	ALBEDO = c.rgb * bright; ALPHA = c.a * strong; ROUGHNESS = 0.8; SPECULAR = 0.3;
	EMISSION = c.rgb * smoothstep(0.35, 0.8, hi) * smoothstep(0.4, 0.8, (hi - lo) / max(hi, 0.01)) * glow;
}
"""
## A painting cut out and stood up: its relief catches the fires round it.
const CARD := "shader_type spatial;\nrender_mode cull_disabled, diffuse_burley, specular_schlick_ggx, alpha_to_coverage;\n" + """
uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D an : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() {
	vec4 c = texture(a, UV); ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.45; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(a, 0)); float hi = max(c.r, max(c.g, c.b)); float lo = min(c.r, min(c.g, c.b));
	ALBEDO = c.rgb * 1.5; ROUGHNESS = 0.7; SPECULAR = 0.4; NORMAL_MAP = texture(an, UV).rgb; NORMAL_MAP_DEPTH = 1.2;
	EMISSION = c.rgb * (0.12 + smoothstep(0.35, 0.8, hi) * smoothstep(0.4, 0.8, (hi - lo) / max(hi, 0.01)));       // what is painted burning burns
}
"""
## Ground mist: thin, slow, thicker at the walls. It lies under the fighters.
const MIST := "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, blend_mix;\n" + """
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D near : filter_linear, repeat_disable;
uniform vec2 span;
uniform float deep;
uniform vec4 col : source_color;
uniform float much = 0.2;
varying vec2 q;
void vertex() { q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 100.0; }
void fragment() {
	float open = texture(near, vec2(q.x, q.y * deep) / span).r;
	float n = texture(noise, q / 900.0 + vec2(TIME * 0.008, TIME * 0.003)).r * 0.6 + texture(noise, q / 380.0 - vec2(TIME * 0.013, -TIME * 0.005)).r * 0.5;
	ALBEDO = col.rgb; ALPHA = smoothstep(0.42, 0.85, n) * much * mix(1.0, 0.45, smoothstep(0.4, 0.95, open));
}
"""
## Light falling in from somewhere above, dust turning in it.
const SHAFT := "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, blend_add;\n" + """
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 col : source_color;
void fragment() {
	float side = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x); float n = texture(noise, vec2(UV.x * 0.45 + TIME * 0.004, 0.2)).r; float d = texture(noise, UV * vec2(1.0, 1.6) + vec2(0.0, -TIME * 0.02)).r;
	ALBEDO = col.rgb; ALPHA = side * smoothstep(0.2, 0.75, n) * (0.55 + 0.6 * d) * smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.75, UV.y) * col.a;
}
"""
## A pool of something bad: it fills its ellipse to the bank, which is where it begins to hurt (Room.burns).
const POOL := "shader_type spatial;\nrender_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_never;\n" + """
uniform sampler2D surf : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 rim : source_color;
uniform vec2 half_;
uniform vec2 flow;
varying vec2 q;
void vertex() { q = VERTEX.xz * 100.0; }
void fragment() {
	vec2 o = q / half_; float r = pow(pow(abs(o.x), 2.6) + pow(abs(o.y), 2.6), 1.0 / 2.6); float n = texture(noise, q / 260.0).r - 0.5;
	float e = (1.0 - r) * min(half_.x, half_.y) + n * 16.0;       // px in from the bank
	if (e < -7.0) discard;
	vec2 w = vec2(texture(noise, q / 420.0 + TIME * 0.02).r, texture(noise, q / 420.0 - TIME * 0.017 + 0.5).r) - 0.5;
	vec3 s = texture(surf, q / 340.0 + flow * TIME + w * 0.09).rgb;
	float bank = smoothstep(9.0, -1.0, e);
	vec3 c = mix(s, rim.rgb * 0.08, bank) * mix(0.55, 1.0, smoothstep(0.0, 26.0, e));
	ALBEDO = c; ROUGHNESS = mix(0.12, 0.9, bank); SPECULAR = 0.6;
	EMISSION = s * mix(0.35, 0.8, smoothstep(0.25, 0.8, max(s.r, max(s.g, s.b)))) * (1.0 - bank) + rim.rgb * 0.5 * smoothstep(3.0, 8.0, e) * smoothstep(17.0, 8.0, e);
	ALPHA = smoothstep(-7.0, -1.0, e);
}
"""
## A living flame on a sheet that faces us.
const FLAME := "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, blend_add;\n" + """
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec4 col : source_color;
uniform float seed;
void fragment() {
	float up = 1.0 - UV.y; float x = UV.x * 2.0 - 1.0; float t = TIME * 0.9 + seed;
	x += (texture(noise, vec2(seed, up * 0.45 - t * 0.55)).r - 0.5) * 1.5 * up;
	float n = texture(noise, vec2(UV.x * 0.8 + seed, up * 0.6 - t)).r * 0.6 + texture(noise, vec2(UV.x * 1.7 - seed, up * 1.1 - t * 1.7)).r * 0.5;
	float body = (1.0 - abs(x) / (0.72 * pow(1.0 - up, 0.55) + 0.04)) + (n - 0.55) * 1.5;
	float f = smoothstep(0.0, 0.55, body) * smoothstep(0.0, 0.12, up) * smoothstep(1.0, 0.7, up);
	ALBEDO = mix(col.rgb, vec3(1.0, 0.95, 0.8), smoothstep(0.75, 1.6, body) * 0.8) * 1.5; ALPHA = f;
}
"""
static var _sh: Dictionary = {}

var room: Room
var map: RiftMap
var fd: Dictionary
var art: int
var stage: Stage
var rng := RandomNumberGenerator.new()
var _used: Array[Vector2] = []
var _litter: Dictionary = {}      ## painting -> [Transform3D]

## What `put` makes at p is remembered with its place, so that it can go when the ground breaks open there (Room.make_way).
func _note(p: Vector2, put: Callable) -> void:
	var a := stage.get_child_count()
	var b := room.get_child_count()
	put.call()
	var made: Array[Node] = []
	for i in range(a, stage.get_child_count()): made.append(stage.get_child(i))
	for i in range(b, room.get_child_count()): made.append(room.get_child(i))
	room.standing.append([p, made])

static func furnish(r: Room) -> void:
	WeaponArt.fetch(pictures(r.fd), true)
	var d := Dressing.new()
	d.room = r
	d.map = r.map
	d.fd = r.fd
	d.art = r.fd.art
	d.stage = r.stage
	d.rng.seed = hash([r.def.get("seed", 1), "look"])
	r.dressing = d
	d._used.append(r.shrine_at)
	d._used.append_array(r.stones)
	d._pillars()
	d._along_back_walls()
	d._along_sides()
	d._scatter()
	d._seals()
	d._air()
	d._lay()

## The pictures all that is made of, for WeaponArt.fetch.
static func pictures(d: Dictionary) -> Array:
	var art := d.art as int
	var out: Array = [["hazard_%d" % art, 0.0]]
	for k: String in (d.props as Array) + ["column"]:
		var what := "brazier_cold" if k == "brazier" else k
		for at in ["res://art/props/real/f%d_%s.png" % [art, what], "res://art/props/real/%s.png" % what, "res://art/props/%s.png" % what]:
			if FileAccess.file_exists(at):
				out.append([at, 4.0])
				break
	for n in 6: out.append(["res://art/decals/real/f%d_%d.png" % [art, n], 0.0])
	return out

static func mat(kind: String, code: String, with: Dictionary) -> ShaderMaterial:
	if not _sh.has(kind):
		_sh[kind] = Shader.new()
		(_sh[kind] as Shader).code = code
	var m := ShaderMaterial.new()
	m.shader = _sh[kind]
	for k in with: m.set_shader_parameter(k, with[k])
	return m

func _free(p: Vector2, gap: float) -> bool:
	return p.distance_to(room.shrine_at) > 175.0 and p.distance_to(room.portal) > 150.0 and not _used.any(func(o: Vector2) -> bool: return o.distance_to(p) < gap) \
		and not room.hazards.any(func(h: Dictionary) -> bool: return (h.rect as Rect2).grow(22.0).has_point(p)) and not map.door.grow(1).has_point(map.cell_of(p))

func _has(kind: String) -> bool:
	return kind in (fd.props as Array)

func _pick(from: Array) -> String:
	var have := (fd.props as Array).filter(func(k: String) -> bool: return k in from)
	return have[rng.randi() % have.size()] if not have.is_empty() else ""

func _size(kind: String) -> float:
	return Room.PROP_H.get("%d_%s" % [art, kind], Room.PROP_H.get(kind, 70.0)) as float

# --- standing things -----------------------------------------------------------------------------------------------
## kind at p, its foot. back: it stands against a wall, so it may be a body in the world.
func _stand(kind: String, p: Vector2, scale: float, back: bool) -> void:
	if kind == "": return
	_used.append(p)
	_note(p, _raise.bind(kind, p, scale, back))

func _raise(kind: String, p: Vector2, scale: float, back: bool) -> void:
	var h := _size(kind) * scale
	if kind == "brazier":      # a bowl, and over it a living flame
		h *= 0.72
		if DisplayServer.get_name() != "headless": _flame(p, h)
	var tex := WeaponArt.prop("brazier_cold" if kind == "brazier" else kind, art)
	var lamp: Variant = Room.LAMPS.get("%d_%s" % [art, kind])
	var shines: bool = lamp != null or kind in Room.LIT
	if back and DisplayServer.get_name() != "headless": _card(tex, p, h, not shines)
	else: room.stand(tex, p, h, rng.randf() < 0.5, not shines)
	if lamp != null: stage.torch(p + Vector2(0, 6), h * 0.9, lamp, 280.0, 2.0)
	elif kind in Room.LIT: stage.torch(p + Vector2(0, 8), h * 0.95, (fd.accent as Color).lerp(Color(1.0, 0.75, 0.5), 0.5), 330.0, 2.0 if kind != "crystal" else 1.2)

## An iron arm on the wall with a torch in it.
static var _iron: StandardMaterial3D
func _sconce(p: Vector2) -> void:
	if _iron == null:
		_iron = StandardMaterial3D.new()
		_iron.albedo_color = Color(0.13, 0.11, 0.1)
		_iron.metallic = 0.5
		_iron.roughness = 0.5
	for q in [[Vector3(4, 26, 4), 50.0, 5.0], [Vector3(5, 5, 12), 46.0, 1.0], [Vector3(11, 9, 11), 62.0, 6.0]]:
		var b := BoxMesh.new()
		b.size = (q[0] as Vector3) * Stage.U
		var mi := MeshInstance3D.new()
		mi.mesh = b
		mi.material_override = _iron
		mi.position = Stage.at(p + Vector2(0, q[2]), q[1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.add_child(mi)
	_fire(stage, p + Vector2(0, 7), 80.0, Vector2(30, 42), fd.accent)

func _flame(p: Vector2, h: float) -> void:
	flame(stage, p, h, fd.accent, 0.62 if art == 13 else 1.2)      # out of a barrel only its tip shows

static func flame(on: Stage, p: Vector2, h: float, accent: Color, tall: float = 1.2) -> void:
	_fire(on, p + Vector2(0, 3), h * (0.7 + tall * 0.5) if tall > 1.0 else h * 1.18, Vector2(h * minf(tall, 0.9), h * tall), accent)

## A flame of that size, its middle `up` px over p.
static func _fire(on: Stage, p: Vector2, up: float, size: Vector2, accent: Color) -> void:
	var q := QuadMesh.new()
	q.size = size * Stage.U
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat("flame", FLAME, {"noise": Spells.noise(), "col": accent.lerp(Color(1.0, 0.5, 0.15), 0.25), "seed": randf() * 7.0})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.basis = Basis.from_euler(Vector3(-Stage.PITCH * 0.6, 0, 0))
	mi.position = Stage.at(p, up)
	on.add_child(mi)

func _card(tex: Texture2D, p: Vector2, h: float, shades: bool = true) -> void:
	card(stage, tex, p, h, rng.randf() < 0.5, shades)

## A painting cut out and stood upright at p, h px tall.
static func card(on: Stage, tex: Texture2D, p: Vector2, h: float, turned: bool = false, shades: bool = true) -> void:
	if tex == null or DisplayServer.get_name() == "headless": return
	var q := QuadMesh.new()
	q.size = Vector2(tex.get_width() * h / tex.get_height() * Stage.U, Spells.high(h))
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat("card", CARD, {"a": tex, "an": WeaponArt.bump_of(tex, 4.0)})
	mi.position = Stage.at(p, h * 0.5)
	if not shades: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # what carries a light would cut it in two
	if turned: mi.rotation.y = PI        # seen from its back it is its own mirror image
	on.add_child(mi)

## A lone rock in a hall is a pillar.
func _pillars() -> void:
	for y in range(1, map.h - 1):
		for x in range(1, map.w - 1):
			var c := Vector2i(x, y)
			if map.at(c) == 0 and map.at(c + Vector2i.UP) + map.at(c + Vector2i.DOWN) + map.at(c + Vector2i.LEFT) + map.at(c + Vector2i.RIGHT) == 4:
				_stand("column", map.pos_of(c) + Vector2(0, 30), 1.1, false)

func _along_back_walls() -> void:
	var neat := RiftMap.BUILT.has(map.layout)
	for y in range(3, map.h - 2):
		var x := 1
		while x < map.w:
			var from := x
			while x < map.w and map.at(Vector2i(x, y)) == 1 and map.at(Vector2i(x, y - 1)) == 0 and map.at(Vector2i(x, y - 2)) == 0: x += 1
			if x - from >= 2: _run(Vector2(from, y) * RiftMap.CELL, (x - from) * RiftMap.CELL, neat)
			x += 1

## One straight piece of back wall, `long` px from `a` (where its foot begins).
func _run(a: Vector2, long: float, neat: bool) -> void:
	if fd.get("chasm", false): return       # there is no wall: only an edge
	var glow: float = GLOWS.get(art, 0.0)
	if glow > 0.0:
		var many := maxi(roundi(long / glow), 1)
		for i in many:
			var p := a + Vector2(long * (i + 0.5) / many, 12.0)
			if art == 12: _stand("crystal", p + Vector2(0, 6), rng.randf_range(0.6, 0.9), true)
			else:
				_note(p, func() -> void:
					stage.torch(p + Vector2(0, 6), 66.0, (fd.accent as Color).lerp(Color(1.0, 0.75, 0.45), 0.6), 250.0, 1.7).light_specular = 0.1
					if art != 13 and DisplayServer.get_name() != "headless": _sconce(p))
	if neat:      # by the same measure to either side of the middle
		var n := maxi(int(long / 175.0), 1)
		if n % 2 == 0: n -= 1
		var gap := long / n
		var mid := n / 2
		var great := _pick(["statue", "rune", "column"])
		var fire := _pick(LIGHTS)
		var third := _pick(HANGS + ["column"])
		for i in n:
			var off := absi(i - mid)
			var kind: String = great if off == 0 and n > 1 else (fire if off % 2 == 1 or n == 1 else third)
			var p := a + Vector2(gap * (i + 0.5), 17.0 if kind not in HANGS else 9.0)
			if _free(p, 80.0): _stand(kind, p, 1.0, true)
		return
	var at := rng.randf_range(20.0, 120.0)
	while at < long - 20.0:
		var roll := rng.randf()
		var kind := _pick(LIGHTS + ["crystal"]) if roll < 0.24 else (_pick(["statue", "column", "tree", "banner"]) if roll < 0.5 else _pick(SMALL))
		var p := a + Vector2(at, 18.0)
		if _free(p, 90.0):
			_stand(kind, p, rng.randf_range(0.85, 1.15), true)
			if kind in SMALL and rng.randf() < 0.5: _stand(kind, p + Vector2(rng.randf_range(34, 48) * (1 if rng.randf() < 0.5 else -1), 9.0), rng.randf_range(0.5, 0.7), true)
		at += rng.randf_range(120.0, 260.0)

## Down the side walls and along the edges of islands: fewer, and on the canvas, for one may pass behind them.
func _along_sides() -> void:
	var chasm: bool = fd.get("chasm", false)
	for y in range(2, map.h - 2):
		for x in range(1, map.w - 1):
			var c := Vector2i(x, y)
			if map.at(c) == 0: continue
			var left := map.at(c + Vector2i.LEFT) == 0
			var right := map.at(c + Vector2i.RIGHT) == 0
			var north := chasm and map.at(c + Vector2i.UP) == 0
			if left == right and not north or rng.randf() > (0.09 if not north else 0.16): continue
			var p := map.pos_of(c) + Vector2(-9 if left else (9 if right else 0), 18.0 if not north else 0.0)
			if _free(p, 150.0): _stand(_pick(LIGHTS + ["crystal"]) if rng.randf() < 0.4 else _pick(SMALL + ["column", "statue", "tree"]), p, rng.randf_range(0.85, 1.1), false)

# --- what lies about -----------------------------------------------------------------------------------------------
func _scatter() -> void:
	for y in range(1, map.h - 1):
		for x in range(1, map.w - 1):
			var c := Vector2i(x, y)
			if map.at(c) == 0: continue
			var walls := 4 - map.at(c + Vector2i.UP) - map.at(c + Vector2i.DOWN) - map.at(c + Vector2i.LEFT) - map.at(c + Vector2i.RIGHT)
			if rng.randf() > (0.24 if walls > 0 else 0.045): continue
			var p := map.pos_of(c)
			if not _free(p, 50.0): continue
			for i in (1 if walls == 0 else rng.randi_range(1, 2)): _drop(p + Vector2(rng.randf_range(-22, 22), rng.randf_range(-20, 20)), rng.randi() % 6)

func _drop(p: Vector2, n: int) -> void:
	if art == 11 and n == 5: n = 0        # painted as a man on his feet: laid down he looks like someone
	var tex := WeaponArt.decal(art, n)
	if tex == null: return
	var h := tex.get_height() * 0.25 * rng.randf_range(0.6, 0.95)
	var b := Basis.from_scale(Vector3(tex.get_width() * h / tex.get_height() * Stage.U * (1.0 if rng.randf() < 0.5 else -1.0), 1.0, h * Stage.U / sin(Stage.PITCH)))
	if not _litter.has(tex): _litter[tex] = []
	(_litter[tex] as Array).append(Transform3D(b, Stage.at(p, 0.5 + rng.randf() * 0.4)))

func _lay() -> void:
	for tex: Texture2D in _litter:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _leaf()
		mm.instance_count = (_litter[tex] as Array).size()
		for i in mm.instance_count: mm.set_instance_transform(i, _litter[tex][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat("flat", FLAT, {"a": tex, "bright": 0.95})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.add_child(mi)

static var _leaf_mesh: PlaneMesh
static func _leaf() -> PlaneMesh:
	if _leaf_mesh == null:
		_leaf_mesh = PlaneMesh.new()
		_leaf_mesh.size = Vector2.ONE
	return _leaf_mesh

static func _sheet(p: Vector2, size: Vector2, up: float, m: Material) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(size.x * Stage.U, size.y * Stage.U / sin(Stage.PITCH))
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Stage.at(p, up)
	return mi

## Fires at the four corners of a stage that has just been opened.
func light_up(r: Rect2) -> void:
	for x in [0.08, 0.92]: for y in [0.12, 0.9]: _stand(_pick(LIGHTS) if _pick(LIGHTS) != "" else "brazier", r.position + r.size * Vector2(x, y), 1.15, true)

## The round paving of the arena: rings of the place's own stone, laid block by block, many cracked or gone, sunk into the floor around it.
const ROUND := "shader_type spatial;\nrender_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_never;\n" + """
uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D an : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float bright = 1.0;
uniform float size = 300.0;
uniform float worn = 0.2;
uniform float tile = 430.0;
uniform vec4 inlay : source_color;
varying vec2 q;
void vertex() { q = VERTEX.xz * 100.0; }
float hash(vec2 p) { vec3 v = fract(vec3(p.xyx) * 0.1031); v += dot(v, v.yzx + 33.33); return fract((v.x + v.y) * v.z); }
void fragment() {
	float r = length(q); float ang = atan(q.y, q.x) / 6.2831853 + 0.5; float w = size / 6.0;
	float ring = floor(r / w); float f = fract(r / w);
	float many = max(floor(6.2831853 * (ring + 0.5) * w / (w * 1.7)), 1.0); if (ring < 1.0) many = 1.0;
	float u = ang * many + 0.5 * mod(ring, 2.0) + hash(vec2(ring, 3.0)); float id = mod(floor(u), many); float fu = fract(u);
	float arc = 6.2831853 * r / many;
	vec2 in_ = vec2(min(fu, 1.0 - fu) * arc, min(f, 1.0 - f) * w); if (ring < 1.0) in_ = vec2(99.0, (1.0 - f) * w);
	float d = min(in_.x, in_.y) + (texture(noise, q / 90.0).r - 0.5) * 5.0;
	float h = hash(vec2(id + 1.0, ring + 7.0)); float h2 = hash(vec2(id + 5.0, ring * 3.0 + 1.0));
	float t = -(floor(u) + 0.5 - 0.5 * mod(ring, 2.0) - hash(vec2(ring, 3.0))) / many * 6.2831853; mat2 rot = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t)));
	vec2 uv = (rot * q) / tile + vec2(h, h2) * 3.0;
	vec3 c = texture(a, uv).rgb * mix(0.72, 1.18, h2); vec3 n = texture(an, uv).rgb * 2.0 - 1.0; n.xy = (n.xy * 1.3) * rot + (vec2(h, h2) - 0.5) * 0.12;
	float stone = smoothstep(1.0, 4.5, d); c *= mix(0.3, 1.0, stone); c *= mix(0.85, 1.12, smoothstep(9.0, 4.0, d) * stone);
	float band = smoothstep(2.6, 1.4, abs(r - w * 4.0)) + smoothstep(2.6, 1.4, abs(r - w * 1.0));      // two thin rings of metal let into the stone
	band *= smoothstep(0.42, 0.55, texture(noise, q / 300.0 + 0.3).r + 0.12);
	float dirt = texture(noise, q / 520.0).r * 0.6 + texture(noise, q / 170.0).r * 0.4;
	float there = smoothstep(worn - 0.03, worn + 0.03, h + (1.0 - r / size) * 0.25 + 0.08) * smoothstep(size, size - 5.0, r + (texture(noise, q / 120.0).r - 0.5) * 16.0);
	c *= mix(0.6, 1.1, dirt);
	ALBEDO = mix(c * bright, inlay.rgb * 0.5, band); METALLIC = band * 0.8; ROUGHNESS = mix(0.8, 0.42, band); SPECULAR = 0.35;
	ALPHA = there * mix(1.0, 0.25, smoothstep(0.62, 0.78, dirt));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x, 1.0, -n.y)), 0.0)).xyz);
}
"""
## A rug, its colours gone and its edges eaten.
const RUG := "shader_type spatial;\nrender_mode cull_disabled, diffuse_burley, specular_disabled, depth_draw_never;\n" + """
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 half_;
uniform vec4 col : source_color;
uniform vec4 gold : source_color;
uniform float bright = 1.0;
varying vec2 q;
void vertex() { q = VERTEX.xz * 100.0; }
void fragment() {
	vec2 e = half_ - abs(q); float d = min(e.x, e.y); float n = texture(noise, q / 230.0).r; float fine = texture(noise, q / 41.0).r;
	float eaten = d + (n - 0.62) * 34.0; if (eaten < 0.0 || n * 0.7 + fine * 0.3 > 0.77) discard;
	vec3 c = col.rgb; float band = step(9.0, d) * step(d, 15.0) + step(34.0, d) * step(d, 37.0);
	vec2 cell = vec2(46.0, 46.0); vec2 g = abs(fract(q / cell + 0.5) - 0.5) * 2.0; float loz = g.x + g.y;
	float inner = step(37.0, d); float mark = inner * (smoothstep(0.1, 0.05, abs(loz - 0.74)) + step(loz, 0.24)) + step(18.0, d) * step(d, 31.0) * step(abs(fract((q.x + q.y) / 26.0) - 0.5), 0.17);
	c = mix(c, col.rgb * 0.42, inner * step(0.98, loz)); c = mix(c, gold.rgb, clamp(band + mark, 0.0, 1.0) * 0.72);
	float weave = 0.86 + 0.14 * sin(q.x * 2.6) * sin(q.y * 2.6); c *= weave * mix(0.5, 1.15, texture(noise, q / 420.0 + 0.4).r) * mix(0.55, 1.0, smoothstep(0.0, 9.0, eaten));
	ALBEDO = c * bright; ROUGHNESS = 1.0;
	float fold = texture(noise, q / 150.0 + 0.2).r - texture(noise, (q + vec2(5.0, 0.0)) / 150.0 + 0.2).r; NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(fold * 5.0, 1.0, fold * 3.0)), 0.0)).xyz);
}
"""
func _seals() -> void:
	if fd.has("rug"):
		var done := 0
		for c in map.spots(rng, 24.0, 14):
			if done >= 4: break
			var wide := true
			for dy in range(-2, 3): for dx in range(-3, 4): if map.at(c + Vector2i(dx, dy)) == 0: wide = false
			var p := map.pos_of(c)
			if not wide or p.distance_to(room.shrine_at) < 420.0 or p.distance_to(room.portal) < 460.0: continue
			done += 1
			var size := Vector2(330, 200) if rng.randf() < 0.6 else Vector2(210, 280)
			var rug := mat("rug", RUG, {"noise": Spells.noise(), "half_": size * 0.5, "col": fd.rug, "gold": Color(0.55, 0.4, 0.18), "bright": 0.95})
			stage.add_child(_sheet(p, Vector2(size.x, size.y * sin(Stage.PITCH)), 0.32, rug))
			stage.floor_of(rug, 0.95)
	var stone: String = "face_%d" % art if not fd.get("whole_wall", false) else "roof_%d" % art
	var great := mat("round", ROUND, {"a": WeaponArt.world(stone), "an": WeaponArt.bump(stone, 6.0), "noise": Spells.noise(), "bright": fd.get("floor_bright", 0.95) * 1.15, "size": 300.0,
		"worn": fd.get("worn", 0.18 if RiftMap.BUILT.has(map.layout) else 0.42), "tile": fd.get("cliff", 430.0), "inlay": (fd.accent as Color).lerp(Color(0.8, 0.6, 0.35), 0.7)})
	room.paving = _sheet(room.portal, Vector2(620, 620 * sin(Stage.PITCH)), 0.3, great)
	stage.add_child(room.paving)
	stage.floor_of(great, fd.get("floor_bright", 0.95) * 1.15)

# --- the air -------------------------------------------------------------------------------------------------------
func _air() -> void:
	var span := Vector2(map.w, map.h) * RiftMap.CELL
	var soft := map.image()
	soft.resize(map.w / 5, map.h / 5, Image.INTERPOLATE_TRILINEAR)
	soft.resize(map.w * 2, map.h * 2, Image.INTERPOLATE_CUBIC)
	var ac: Color = fd.accent
	stage.add_child(_sheet(span * 0.5, span, 9.0, mat("mist", MIST, {"noise": Spells.noise(), "near": ImageTexture.create_from_image(soft), "span": span, "deep": sin(Stage.PITCH),
		"col": ac.lerp(Color(0.5, 0.55, 0.7), 0.6) * 0.55, "much": fd.get("fog", 0.17)})))
	var cool: Color = fd.get("sky", ac.lerp(Color(0.6, 0.72, 1.0), 0.7))
	for c in map.spots(rng, 13.0, 9):       # here and there light falls in
		var p := map.pos_of(c)
		if p.distance_to(room.shrine_at) < 300.0: continue
		var q := QuadMesh.new()
		q.size = Vector2(230.0, 470.0) * Stage.U
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mat("shaft", SHAFT, {"noise": Spells.noise(), "col": Color(cool.r, cool.g, cool.b, 0.11)})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.basis = Basis.from_euler(Vector3(-Stage.PITCH, 0, 0)) * Basis(Vector3(0, 0, 1), -0.42)
		mi.position = Stage.at(p + Vector2(-88, -196), 0.0) + Vector3(0, 2.2, 0)
		stage.add_child(mi)
		stage.torch(p, 150.0, cool, 300.0, 1.3).light_specular = 0.2

## A pool that hurts, laid into the floor.
static func pool(s: Stage, r: Rect2, tex: Texture2D, rim: Color, flow: Vector2) -> void:
	s.add_child(_sheet(r.get_center(), r.size + Vector2(24, 24), 0.7, mat("pool", POOL, {"surf": tex, "noise": Spells.noise(), "rim": rim, "half_": Vector2(r.size.x, r.size.y / sin(Stage.PITCH)) * 0.5, "flow": flow})))
	s.torch(r.get_center(), 26.0, rim, r.size.x * 1.2, 1.2).light_specular = 0.0
