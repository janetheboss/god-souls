class_name Terrain
extends RefCounted
## What a rift's floor, walls and cliffs are made of, as meshes. It only draws: RiftMap's grid still decides what is solid. The edge between
## floor and rock is taken from the grid as closed lines, softened a little, and a painted wall is stood along them (its picture runs on
## along the line, its foot at the bottom, its crown at the top). A wall is never so high that it hides floor behind it: full height where it
## faces us, a kerb where we look over it. A chasm has no rock: the same lines carry a stone lip and a cliff that falls into cloud.

const CELL := RiftMap.CELL
const WALL := 118.0               ## how high rock and walls stand, px on screen
const DEEP := 620.0               ## how far down a chasm goes
const PIECE := 16                 ## map cells a mesh covers, so only what is seen is drawn
const LAYER := 16                ## its own render layer: lamps and torches do not cast its shadow (they would cut the floor into hard wedges)
const OFF := 9.0                  ## a line never leaves the grid's edge by more than this (tests/test_terrain.gd)

## [px into the rock, share of the height] from the foot up; a wall leans back, so its sides are seen too
const BUILT: Array = [[-9.0, 0.0], [-8.0, 0.11], [-3.0, 0.14], [0.0, 0.88], [-4.0, 0.92], [-4.0, 1.0], [6.0, 1.02]]
const ROCK: Array = [[-9.0, 0.0], [-5.0, 0.22], [-3.0, 0.5], [2.0, 0.78], [11.0, 1.0]]
## the lip of an island and the cliff under it: [px out over the drop, px up]
const CLIFF: Array = [[-15.0, 0.0], [-13.0, 9.0], [-2.0, 9.0], [1.0, 0.0], [-2.0, -30.0], [-5.0, -120.0], [-14.0, -260.0], [-40.0, -430.0], [-80.0, -620.0]]

const NOISE := """
float hash(vec2 q) { vec3 v = fract(vec3(q.xyx) * 0.1031); v += dot(v, v.yzx + 33.33); return fract((v.x + v.y) * v.z); }
float noise(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
float lum(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
// what shines of itself in a painting: bright and full of colour (embers, windows, crystals)
float shine(vec3 c) { float hi = max(c.r, max(c.g, c.b)); float lo = min(c.r, min(c.g, c.b)); return smoothstep(0.3, 0.75, hi) * smoothstep(0.35, 0.75, (hi - lo) / max(hi, 0.01)); }
"""

## The floor: two materials, the second lying in patches and gathering at the walls. q: px as they are on the ground, seen from above.
const GROUND := "shader_type spatial;\nrender_mode cull_back, diffuse_burley, specular_schlick_ggx;" + NOISE + """
uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D an : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bn : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D near : filter_linear, repeat_disable;   // the floor blurred: how open it is here
uniform sampler2D edge : filter_linear, repeat_disable;   // the same, sharp: the foot of a wall is dark
uniform vec2 span;
uniform float deep;            // map px in one px of ground, down the screen
uniform float tile = 620.0;
uniform float tile_b = 560.0;
uniform float wet = 0.5;
uniform float much = 0.5;      // how much of the second there is
uniform float glow = 0.4;
uniform float bright = 1.0;
uniform vec4 seep : source_color = vec4(0.0);     // what glows up through the joints here and there; a: how much
varying vec2 q;
void vertex() { q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 100.0; }
void fragment() {
	vec2 m = vec2(q.x, q.y * deep) / span;
	float open = texture(near, m).r; float foot = texture(edge, m).r;
	vec3 ca = texture(a, q / tile).rgb; vec3 cb = texture(b, q / tile_b + 0.37).rgb;
	float patchy = noise(q / 330.0) * 0.6 + noise(q / 120.0 + 7.0) * 0.28 + noise(q / 36.0) * 0.12;
	float want = patchy + (1.0 - smoothstep(0.45, 0.95, foot)) * 0.42 - (1.0 - much);
	float w = smoothstep(-0.07, 0.07, want + (sqrt(lum(cb)) - sqrt(lum(ca))) * 0.5);
	vec3 c = mix(ca, cb, w);
	vec3 n = mix(texture(an, q / tile).rgb, texture(bn, q / tile_b + 0.37).rgb, w) * 2.0 - 1.0;
	float wide = noise(q / 610.0 + 3.0); float mid = noise(q / 170.0 + 11.0);     // no two places the same: worn here, sooty there
	c *= mix(0.72, 1.22, wide * 0.65 + mid * 0.35);
	c *= mix(0.42, 1.0, smoothstep(0.42, 0.98, foot)) * mix(0.8, 1.0, smoothstep(0.3, 0.8, open));
	float pool = wet * smoothstep(0.56, 0.72, noise(q / 210.0 + 21.0) + (0.3 - lum(c)) * 0.35);
	c *= mix(1.0, 0.62, pool); n.xy *= mix(1.0, 0.25, pool);
	ALBEDO = c * bright; ROUGHNESS = mix(mix(0.86, 0.6, wet), 0.24, pool); SPECULAR = mix(0.35, 0.5, pool);
	EMISSION = c * shine(c) * glow;
	if (seep.a > 0.0) {
		float where = smoothstep(0.62, 0.8, noise(q / 240.0 + 51.0) * 0.7 + noise(q / 70.0 + 5.0) * 0.4) * (1.0 - w);
		float joint = smoothstep(0.022, 0.004, lum(ca)); float beat = 0.75 + 0.25 * sin(TIME * 0.9 + noise(q / 160.0) * 12.0);
		EMISSION += (seep.rgb * joint * 1.1 + vec3(0.5) * joint * joint * joint * seep.rgb + seep.rgb * 0.012) * where * beat * seep.a;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x, 1.0, -n.y)), 0.0)).xyz);
}
"""

## A wall front or a cliff: its painting by the mesh's own uv. COLOR.r: how light it is here (dark at the foot); UV2.y: px below the floor.
const FRONT := "shader_type spatial;\nrender_mode cull_disabled, diffuse_burley, specular_schlick_ggx;" + NOISE + """
uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D an : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float glow = 1.0;
uniform float wet = 0.5;
uniform float bright = 1.0;
uniform vec4 mist : source_color = vec4(0.0);
void fragment() {
	vec3 c = texture(a, UV).rgb; float worn = noise(UV2 / 190.0);
	float down = clamp(UV2.y / 560.0, 0.0, 1.0);
	c *= COLOR.r * mix(0.75, 1.2, worn) * bright * mix(1.0, 0.07, smoothstep(0.0, 0.42, down));
	ALBEDO = c; ROUGHNESS = mix(0.85, 0.5, wet * 0.7); SPECULAR = 0.4;
	EMISSION = texture(a, UV).rgb * shine(texture(a, UV).rgb) * glow * COLOR.r * (1.0 - down) + mist.rgb * smoothstep(0.1, 1.0, down);
	NORMAL_MAP = texture(an, UV).rgb; NORMAL_MAP_DEPTH = 1.0;
}
"""

## The top of the rock: lit at its rim, lost in the dark where no path is near. COLOR.r: 1 at the rim.
const TOP := "shader_type spatial;\nrender_mode cull_disabled, diffuse_burley, specular_schlick_ggx;" + NOISE + """
uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D an : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D near : filter_linear, repeat_disable;
uniform vec2 span;
uniform float deep;
uniform float tile = 560.0;
uniform float bright = 1.0;
uniform float crag = 1.0;     // rock: its steep sides catch the light; a roof's do not
uniform vec4 mist : source_color = vec4(0.0);
varying vec3 wp;
varying vec3 wv;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0; wv = NORMAL; }
void fragment() {
	vec2 q = wp.xz; float open = texture(near, vec2(q.x, q.y * deep) / span).r; float rim = COLOR.r;
	vec3 wn = normalize(wv);
	float steep = smoothstep(0.86, 0.55, wn.y);
	vec2 u = q / tile; vec2 v = vec2(q.x, -wp.y) / tile; vec2 s = vec2(q.y, -wp.y) / tile; float turn = smoothstep(0.35, 0.65, abs(wn.x) / (abs(wn.x) + abs(wn.z) + 0.001));
	vec3 c = mix(texture(a, u).rgb, mix(texture(a, v).rgb, texture(a, s).rgb, turn), steep * crag); vec3 n = mix(texture(an, u).rgb, mix(texture(an, v).rgb, texture(an, s).rgb, turn), steep * crag) * 2.0 - 1.0;
	float lit = smoothstep(0.02, 0.42, open);
	c *= mix(0.75, 1.2, noise(q / 260.0)) * mix(0.1, 0.42, lit) * mix(1.0, 3.2, max(smoothstep(0.45, 1.0, rim) * mix(1.0 - steep, 1.0, crag), steep * lit * 0.3 * crag)) * mix(1.0, 0.55, steep * (1.0 - crag)) * bright;
	ALBEDO = c; ROUGHNESS = 0.9; SPECULAR = 0.25;
	EMISSION = mist.rgb * (1.0 - lit) * mix(0.3, 1.0, noise(q / 340.0 + vec2(TIME * 0.02, 0.0)));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn + mix(vec3(n.x, 0.0, -n.y), vec3(n.x, n.y, 0.0), steep) * 0.8), 0.0)).xyz);
}
"""

## What lies under the islands: a painted sky far below, which slides slower than the floor.
const ABYSS := """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D a : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 q;
void vertex() { q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz * 100.0; }
void fragment() {
	vec2 eye = CAMERA_POSITION_WORLD.xz * 100.0; vec2 uv = (q - eye) / vec2(1900.0, 1900.0) + vec2(0.5, 0.95) + eye / 26000.0;
	uv = abs(mod(uv + 1.0, 2.0) - 1.0);
	ALBEDO = texture(a, uv).rgb * 0.62;
}
"""
static var _shaders: Dictionary = {}

var map: RiftMap
var fd: Dictionary
var chasm := false
var built := true
var _high := PackedFloat32Array()  ## how high the rock stands at each lattice point
var _run := PackedInt32Array()     ## rock cells right above each cell
var _lines: Array = []             ## each closed: {at: PackedVector2Array, n: into the rock, cell: which dual cell each point is of}
var _cut: Dictionary = {}          ## a dual cell and the edge it leaves by -> [line, first, last]: the part of a line that crosses it
var _wob := FastNoiseLite.new()
var _ground: ShaderMaterial
var _bits: Dictionary = {}         ## [kind, piece] -> arrays being filled

## A plain floor of the palace's marble, for the lobby: open on all sides.
static func hall(size: Vector2, d: Dictionary) -> Node3D:
	var t := Terrain.new()
	var white := Image.create(4, 4, false, Image.FORMAT_L8)
	white.fill(Color.WHITE)
	var all := ImageTexture.create_from_image(white)
	return t._sheet(size, 0.0, _mat("ground", GROUND, {"a": WeaponArt.world("ground_4_a"), "an": _bump("ground_4_a", 5.0), "b": WeaponArt.world("ground_4_b"), "bn": _bump("ground_4_b", 5.0), "near": all, "edge": all,
		"span": size, "deep": sin(Stage.PITCH), "tile": 640.0, "tile_b": 420.0, "wet": 0.8, "much": 0.36, "glow": 0.3, "bright": d.get("floor_bright", 1.5)}), 0.0)

## The paintings a place is made of, as [name, how deep its relief is].
static func pictures(d: Dictionary) -> Array:
	var art := d.art as int
	var sky: bool = d.get("chasm", false)
	var wall := "wall_%d" % d.get("wall", art)
	var out := [["ground_%d_a" % art, 5.0], ["ground_%d_b" % art, 5.0], ["seal_%d" % art, 0.0]]
	if sky: out.append_array([[wall, 6.0], ["abyss_%d" % art, 0.0]])
	else:
		var face := "face_%d" % art
		out.append([face if WeaponArt.has_world(face) else wall, 6.0])
		out.append(["roof_%d" % art if WeaponArt.has_world("roof_%d" % art) else wall, 6.0])      # never what the floor is made of: solid must look solid
	return out

static func build(m: RiftMap, floor_def: Dictionary, stage: Stage = null) -> Node3D:
	WeaponArt.fetch(pictures(floor_def), true)
	var t := Terrain.new()
	t.map = m
	t.fd = floor_def
	t.chasm = floor_def.get("chasm", false)
	t.built = floor_def.get("built", RiftMap.BUILT.has(m.layout))
	t._wob.seed = m.w * 7 + m.start.y
	t._wob.frequency = 0.011
	t._trace()
	var root := t._make()
	if stage != null: stage.floor_of(t._ground, floor_def.get("floor_bright", 0.95))
	return root

# --- the line between floor and rock -------------------------------------------------------------------------------
func _corners(x: int, y: int) -> Array[Vector2i]:
	return [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x + 1, y + 1), Vector2i(x, y + 1)]

## The lattice edge k of a dual cell as one number shared with the neighbour across it.
func _edge(x: int, y: int, k: int) -> int:
	match k:
		0: return 2 * (y * map.w + x)
		1: return 2 * (y * map.w + x + 1) + 1
		2: return 2 * ((y + 1) * map.w + x)
	return 2 * (y * map.w + x) + 1

func _middle(e: int) -> Vector2:
	var c := Vector2i((e >> 1) % map.w, (e >> 1) / map.w)
	return map.pos_of(c) + (Vector2(0, CELL * 0.5) if e & 1 else Vector2(CELL * 0.5, 0))

func _trace() -> void:
	var g := map.grid
	var w := map.w
	_run.resize(w * map.h)
	for y in range(1, map.h):
		for x in w:
			var i := y * w + x
			_run[i] = _run[i - w] + 1 if g[i - w] == 0 else 0
	_high.resize(w * map.h)
	for i in _high.size(): _high[i] = _tall(map.pos_of(Vector2i(i % w, i / w)))
	var to: Dictionary = {}        # where a line that comes in by an edge goes out, and through which dual cell
	for y in map.h - 1:
		for x in w - 1:
			var i := y * w + x
			var c := [g[i], g[i + 1], g[i + w + 1], g[i + w]]
			if c[0] == c[1] and c[1] == c[2] and c[2] == c[3]: continue
			for k in 4:
				if c[k] == 0 and c[(k + 1) % 4] == 1:       # rock ends here: along its edge to where it begins again
					var j := (k + 1) % 4
					while c[(j + 1) % 4] == 1: j = (j + 1) % 4
					to[_edge(x, y, k)] = [_edge(x, y, j), i]
	var parts := 2 if built else 4
	for first: int in to.keys():
		if not to.has(first): continue
		var pts := PackedVector2Array()
		var via := PackedInt32Array()
		var from := PackedInt32Array()
		var e := first
		while to.has(e):
			pts.append(_middle(e))
			from.append(e)
			via.append(to[e][1])
			var nx: int = to[e][0]
			to.erase(e)
			e = nx
		var n := pts.size()
		var at := PackedVector2Array()
		for i in n:
			_cut[from[i]] = [_lines.size(), i * parts, (i + 1) * parts]
			for s in parts:
				var f := float(s) / parts
				if built: at.append(pts[i].lerp(pts[(i + 1) % n], f))
				else: at.append(pts[i].cubic_interpolate(pts[(i + 1) % n], pts[(i - 1 + n) % n], pts[(i + 2) % n], f))
		var size := at.size()
		var inward := PackedVector2Array()
		inward.resize(size)
		for i in size:
			var d := (at[(i + 1) % size] - at[(i - 1 + size) % size]).normalized()
			inward[i] = Vector2(-d.y, d.x)
		if not built:
			for i in size: at[i] += inward[i] * clampf(_wob.get_noise_2dv(at[i] * 1.7) * 14.0, -OFF * 0.6, OFF * 0.6)
		_lines.append({"at": at, "n": inward})

## px of rock from p to the floor north of it, and so how high it may stand there.
func _rise(p: Vector2) -> float:
	var c := map.cell_of(p)
	if map.at(c) == 1: return 0.0
	return (p.y - (c.y - _run[map._i(c)]) * CELL) * 0.86

func _tall(p: Vector2) -> float:
	return minf(_rise(p), WALL + (0.0 if built else _wob.get_noise_2dv(p * 0.9) * 60.0))

## The way the top of the rock leans at a lattice point.
func _lean(c: Vector2i) -> Vector3:
	var i := map._i(c)
	var x := _high[mini(i + 1, _high.size() - 1)] - _high[maxi(i - 1, 0)]
	var y := _high[mini(i + map.w, _high.size() - 1)] - _high[maxi(i - map.w, 0)]
	return Vector3(-x / cos(Stage.PITCH), CELL * 2.0, -y / cos(Stage.PITCH) * sin(Stage.PITCH)).normalized()

# --- meshes --------------------------------------------------------------------------------------------------------
func _bin(kind: String, p: Vector2) -> Dictionary:
	var key := [kind, Vector2i((p / (CELL * PIECE)).floor())]
	if not _bits.has(key):
		_bits[key] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "t": PackedFloat32Array(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	return _bits[key]

func _make() -> Node3D:
	for k in _lines.size(): _wall(_lines[k])
	if chasm: _isles()
	else: _tops()
	var root := Node3D.new()
	root.name = "Terrain"
	var art := fd.art as int
	var soft := map.image()
	soft.resize(map.w / 5, map.h / 5, Image.INTERPOLATE_TRILINEAR)
	soft.resize(map.w * 2, map.h * 2, Image.INTERPOLATE_CUBIC)
	var near := ImageTexture.create_from_image(soft)
	var sharp := map.image()
	sharp.resize(map.w * 4, map.h * 4, Image.INTERPOLATE_CUBIC)
	var span := Vector2(map.w, map.h) * CELL
	var mist: Color = (fd.accent as Color).lerp(Color(0.35, 0.4, 0.6), 0.55) * (fd.get("mist", 0.05) as float)
	var mats := {}
	_ground = _mat("ground", GROUND, {"a": _pic("ground_%d_a" % art), "an": _bump("ground_%d_a" % art, 5.0), "b": _pic("ground_%d_b" % art), "bn": _bump("ground_%d_b" % art, 5.0),
		"near": near, "edge": ImageTexture.create_from_image(sharp), "span": span, "deep": sin(Stage.PITCH), "tile": fd.get("tile", 620.0), "tile_b": fd.get("tile_b", 330.0),
		"wet": fd.get("wet", 0.5), "much": fd.get("much", 0.4), "glow": fd.get("floor_glow", 0.35), "bright": fd.get("floor_bright", 0.95), "seep": Color(fd.accent, fd.get("seep", 0.0))})
	var pics := pictures(fd)
	var face: String = pics[3][0]
	mats["wall"] = _mat("front", FRONT, {"a": _pic(face), "an": _bump(face, 6.0), "glow": fd.get("wall_glow", 1.1 if Dressing.GLOWS.has(art) else 0.0), "wet": fd.get("wet", 0.5), "bright": fd.get("wall_bright", 1.3), "mist": mist * 2.0 if chasm else Color.BLACK})
	if not chasm:
		var over: String = pics[4][0]
		mats["top"] = _mat("top", TOP, {"a": _pic(over), "an": _bump(over, 6.0), "near": near, "span": span, "deep": sin(Stage.PITCH), "bright": fd.get("top_bright", 1.2), "crag": 0.0 if built else 1.0, "mist": mist})
	mats["floor"] = _ground
	for key in _bits:
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh(_bits[key], key[0] == "wall")
		mi.material_override = mats[key[0]]
		mi.layers = LAYER
		root.add_child(mi)
	if chasm:
		root.add_child(_sheet(span, -DEEP, _mat("abyss", ABYSS, {"a": WeaponArt.world("abyss_%d" % art)}), 2400.0))
	else:
		root.add_child(_sheet(span, 0.0, _ground, -CELL))       # the outermost cells are rock, and rock is drawn from their middle on
	return root

func _pic(what: String) -> Texture2D:
	return WeaponArt.world(what)

static func _bump(what: String, deep: float) -> Texture2D:
	return WeaponArt.bump(what, deep)

static func _mat(kind: String, code: String, with: Dictionary) -> ShaderMaterial:
	if not _shaders.has(kind):
		_shaders[kind] = Shader.new()
		(_shaders[kind] as Shader).code = code
	var m := ShaderMaterial.new()
	m.shader = _shaders[kind]
	for k in with: m.set_shader_parameter(k, with[k])
	return m

func _sheet(span: Vector2, up: float, mat: Material, more: float) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2((span.x + more * 2.0) * Stage.U, (span.y + more * 2.0) * Stage.U / sin(Stage.PITCH))
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Stage.at(span * 0.5, up)
	return mi

static func _mesh(b: Dictionary, whole: bool) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = b.v
	a[Mesh.ARRAY_NORMAL] = b.n
	a[Mesh.ARRAY_COLOR] = b.c
	a[Mesh.ARRAY_INDEX] = b.i
	if whole:
		a[Mesh.ARRAY_TANGENT] = b.t
		a[Mesh.ARRAY_TEX_UV] = b.uv
		a[Mesh.ARRAY_TEX_UV2] = b.uv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## How far into the rock and how high each step of the wall is at a point of a line.
func _step(line: Dictionary, i: int, r: int) -> Vector2:
	if chasm:
		var c: Array = CLIFF[r]
		var rough: float = 0.0 if built or r < 3 else _wob.get_noise_3d((line.at as PackedVector2Array)[i].x * 1.6, (line.at as PackedVector2Array)[i].y * 1.6, (c[1] as float) * 1.1) * 26.0
		return Vector2(c[0] + rough, c[1])
	var h: float = line.h[i]
	var s: Array = (BUILT if built else ROCK)[r]
	var low := clampf(h / 46.0, 0.3, 1.0)       # a kerb is as narrow as it is low
	var out: float = s[0] * low
	if not built and r > 0: out += _wob.get_noise_3d((line.at as PackedVector2Array)[i].x * 2.2, (line.at as PackedVector2Array)[i].y * 2.2, r * 31.0) * 9.0 * low
	return Vector2(clampf(out, -OFF, 12.0), h * (s[1] as float))

func _wall(line: Dictionary) -> void:
	var at: PackedVector2Array = line.at
	var nn: PackedVector2Array = line.n
	var n := at.size()
	if not chasm:
		var hs := PackedFloat32Array()
		hs.resize(n)
		for i in n: hs[i] = minf(_tall(at[i] + nn[i] * 11.0), _tall(at[i] + nn[i] * 24.0) + 26.0)
		for go in [1, -1]:        # it never rises faster along its line than a cut wall may: no spikes
			var j := 0
			for i in n * 2:
				var k := posmod(j + go, n)
				hs[k] = minf(hs[k], hs[j] + at[j].distance_to(at[k]) * (3.0 if built else 0.55))
				j = k
		if not built:
			var soft := hs.duplicate()
			for i in n:
				var sum := 0.0
				for d in range(-4, 5): sum += hs[posmod(i + d, n)]
				soft[i] = sum / 9.0
			hs = soft
		for i in n: hs[i] = maxf(hs[i], 13.0 if built else 9.0 + 6.0 * absf(_wob.get_noise_2dv(at[i] * 3.0)))
		line["h"] = hs
	var steps := (CLIFF if chasm else (BUILT if built else ROCK)).size()
	var long := PackedFloat32Array()       # how far along the line, as it is on the ground
	long.resize(n + 1)
	for i in n:
		var d := at[(i + 1) % n] - at[i]
		long[i + 1] = long[i] + Vector2(d.x, d.y / sin(Stage.PITCH)).length()
	var full := WALL / cos(Stage.PITCH)
	var tex := _pic("face_%d" % fd.art)
	var wide := full * tex.get_width() / tex.get_height() if tex != null and not chasm else fd.get("cliff", 430.0) as float
	wide = long[n] / maxf(roundf(long[n] / wide), 1.0)      # it meets itself without a seam
	var P := func(i: int, r: int) -> Vector3:
		var s := _step(line, i, r)
		return Stage.at(at[i] + nn[i] * s.x, s.y)
	var grid: Array[PackedVector3Array] = []
	for r in steps:
		var row := PackedVector3Array()
		row.resize(n)
		for i in n: row[i] = P.call(i, r)
		grid.append(row)
	line["crown"] = grid[steps - 1]
	var from := 0
	while from < n:
		var to := mini(from + 40, n)
		var b := _bin("wall", at[from])
		var base := (b.v as PackedVector3Array).size()
		for i in range(from, to + 1):
			var k := i % n
			for r in steps:
				var here := grid[r][k]
				var along := (grid[r][(k + 1) % n] - grid[r][(k - 1 + n) % n]).normalized()
				var up := (grid[mini(r + 1, steps - 1)][k] - grid[maxi(r - 1, 0)][k]).normalized()
				var s := _step(line, k, r)
				var out := up.cross(along).normalized() * (-1.0 if chasm else 1.0)
				if out.dot(Vector3(-nn[k].x, 0.35, -nn[k].y)) < 0.0: out = -out
				b.v.append(here)
				b.n.append(out)
				b.t.append_array([-along.x, -along.y, -along.z, 1.0])
				b.uv.append(Vector2(-long[i] / wide, (-s.y / cos(Stage.PITCH)) / wide if tex == null or chasm else 1.0 - s.y / (WALL * 1.02)))
				b.uv2.append(Vector2(long[i], maxf(-s.y, 0.0)))
				var lift := s.y / WALL
				b.c.append(Color(lerpf(0.42, 1.0, smoothstep(0.0, 0.3, lift)) if not chasm else 1.0, 0, 0))
		for i in to - from:
			for r in steps - 1:
				var q := base + i * steps + r
				b.i.append_array([q, q + 1, q + steps, q + 1, q + steps + 1, q + steps])
		from = to

## A fan over the corners given: [where, colour] each, in order.
func _fan(kind: String, pts: PackedVector3Array, rims: PackedFloat32Array, mid: Vector2, mid_up: float, leans: PackedVector3Array = PackedVector3Array()) -> void:
	var b := _bin(kind, mid)
	var base := (b.v as PackedVector3Array).size()
	var c := Stage.at(mid, mid_up)
	b.v.append(c)
	var lean := Vector3.ZERO
	for l in leans: lean += l
	b.n.append(lean.normalized() if not leans.is_empty() else Vector3.UP)
	b.c.append(Color(0, 0, 0))
	var n := pts.size()
	for i in n:
		b.v.append(pts[i])
		b.c.append(Color(rims[i], 0, 0))
		b.i.append_array([base, base + 1 + i, base + 1 + (i + 1) % n])
		b.n.append(leans[i] if not leans.is_empty() else Vector3.UP)

## The rock's top: every dual cell that has rock in it, from the crown of its wall inward.
func _tops() -> void:
	var g := map.grid
	var w := map.w
	for y in map.h - 1:
		for x in w - 1:
			var i := y * w + x
			var c := [g[i], g[i + 1], g[i + w + 1], g[i + w]]
			if c[0] + c[1] + c[2] + c[3] == 4: continue
			var cs := _corners(x, y)
			var pts := PackedVector3Array()
			var rims := PackedFloat32Array()
			var leans := PackedVector3Array()
			var sum := Vector2.ZERO
			for k in 4:
				if c[k] == 0:
					var p := map.pos_of(cs[k])
					pts.append(Stage.at(p, _high[map._i(cs[k])]))
					rims.append(0.0)
					leans.append(_lean(cs[k]))
					sum += p
					if c[(k + 1) % 4] == 1:       # the line cuts across to where rock begins again
						var cut: Array = _cut[_edge(x, y, k)]
						var crown: PackedVector3Array = _lines[cut[0]].crown
						for j in range(cut[1], cut[2] + 1):
							pts.append(crown[j % crown.size()])
							rims.append(1.0)
							var out: Vector2 = -(_lines[cut[0]].n as PackedVector2Array)[j % crown.size()]
							leans.append(Vector3(out.x, 1.6, out.y).normalized())
			var rocks: int = 4 - c[0] - c[1] - c[2] - c[3]
			var mid: Vector2 = sum / rocks
			var up := _tall(mid)
			if map.at(map.cell_of(mid)) == 1:       # two rocks corner to corner: the pass between them is no pit
				for k in 4: if c[k] == 0: up = maxf(up, _high[map._i(cs[k])] * 0.7)
			_fan("top", pts, rims, mid, up, leans)

## The islands' ground, for there is none in between.
func _isles() -> void:
	var g := map.grid
	var w := map.w
	for y in map.h - 1:
		for x in w - 1:
			var i := y * w + x
			var c := [g[i], g[i + 1], g[i + w + 1], g[i + w]]
			var n: int = c[0] + c[1] + c[2] + c[3]
			if n == 0: continue
			var cs := _corners(x, y)
			if n == 4:
				var all := PackedVector3Array()
				for k in 4: all.append(Stage.at(map.pos_of(cs[k])))
				_fan("floor", all, PackedFloat32Array([0, 0, 0, 0]), map.pos_of(cs[0]) + Vector2(CELL, CELL) * 0.5, 0.0)
				continue
			for k in 4:
				if c[k] == 0 and c[(k + 1) % 4] == 1:
					var pts := PackedVector3Array()
					var sum := Vector2.ZERO
					var j := (k + 1) % 4
					var many := 0
					while c[j] == 1:
						pts.append(Stage.at(map.pos_of(cs[j])))
						sum += map.pos_of(cs[j])
						many += 1
						j = (j + 1) % 4
						if many == 3: break
					var cut: Array = _cut[_edge(x, y, k)]
					var at: PackedVector2Array = _lines[cut[0]].at
					for q in range(cut[2], cut[1] - 1, -1): pts.append(Stage.at(at[q % at.size()]))
					var rims := PackedFloat32Array()
					rims.resize(pts.size())
					_fan("floor", pts, rims, sum / many, 0.0)
