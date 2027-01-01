class_name Dressing
extends RefCounted
## What stands and lies in a rift: things in order along the back walls (lights either side of a statue), litter where a wall ends, the great
## round floor piece, light falling in, mist that crawls. It draws its own random numbers, so more or less of it never changes a fight.
## A thing against a back wall stands in the 3D world, a painting cut out and set upright, lit and throwing its shadow, for nobody can get behind
## it; the others stay on the canvas, sorted among the living.

const LIGHTS: Array = ["brazier", "candelabra"]
const SMALL: Array = ["pot", "crystal", "root", "rune"]
const HANGS: Array = ["banner"]
const GLOWS: Dictionary = {0: 460.0, 1: 330.0, 4: 460.0, 6: 520.0, 11: 380.0, 12: 330.0, 13: 420.0, 16: 420.0, 21: 460.0}   ## a light on the walls every so many px: a torch in its iron, crystals (12), the houses' windows (13)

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
	ALBEDO = c.rgb * 1.35; ROUGHNESS = 0.7; SPECULAR = 0.4; NORMAL_MAP = texture(an, UV).rgb; NORMAL_MAP_DEPTH = 1.2;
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
## A pool of something bad: it fills its ellipse to the bank, which is where it begins to hurt (Room.burns). The far bank is seen, for it lies deeper than the floor.
## kind 0 molten, 1 a liquid, 2 split plates with light in them (ice, charged stone), 3 a hole into nothing, 4 sand that sinks
const POOL := "shader_type spatial;\nrender_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_never;" + Terrain.NOISE + """
uniform sampler2D noise_ : filter_linear_mipmap, repeat_enable;
uniform vec4 rim : source_color;
uniform vec2 half_;
uniform int kind = 0;
varying vec2 q;
void vertex() { q = VERTEX.xz * 100.0; }
vec3 cells(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); float a = 9.0; float b = 9.0; vec2 id = i;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); vec2 o = vec2(hash(i + g), hash(i + g + 19.7));
		float d = length(g + 0.5 + 0.4 * sin(TIME * (kind == 0 ? 0.25 : 0.0) + 6.28 * o) - f); if (d < a) { b = a; a = d; id = i + g; } else if (d < b) b = d; }
	return vec3(a, b - a, hash(id + 3.1)); }
void fragment() {
	vec2 o = q / half_; float r = pow(pow(abs(o.x), 2.6) + pow(abs(o.y), 2.6), 1.0 / 2.6); float n = texture(noise_, q / 260.0).r - 0.5;
	float e = (1.0 - r) * min(half_.x, half_.y) + n * 22.0; if (e < -4.0) discard;
	vec2 up = q + vec2(0.0, -26.0); vec2 o2 = up / half_; float r2 = pow(pow(abs(o2.x), 2.6) + pow(abs(o2.y), 2.6), 1.0 / 2.6); float e2 = (1.0 - r2) * min(half_.x, half_.y) + n * 22.0;       // the surface lies lower: its far shore is hidden by the bank
	float wall = smoothstep(4.0, -2.0, e2); vec2 w = vec2(noise(q / 60.0 + TIME * 0.3), noise(q / 60.0 - TIME * 0.27 + 9.0)) - 0.5; vec3 c; vec3 shine; float rough = 0.3; vec3 nn = vec3(0.0, 1.0, 0.0);
	float shore = smoothstep(34.0, 0.0, min(e, e2));
	if (kind == 0) { vec3 k = cells((q + w * 24.0 + vec2(TIME * 6.0, 0.0)) / 46.0); float heat = smoothstep(0.2, 0.0, k.y) * (0.5 + 0.5 * noise(q / 80.0 + TIME * 0.12)) + shore * 0.3; c = vec3(0.05, 0.03, 0.028) * (0.5 + k.z); shine = rim.rgb * vec3(1.0, 0.6, 0.35) * heat * 0.95 + vec3(1.0, 0.7, 0.3) * pow(clamp(heat, 0.0, 1.0), 5.0) * 0.6; rough = 0.8; }
	else if (kind == 1) { vec2 u = q / 54.0 + w * 1.4; float a = noise(u + TIME * 0.16) * 0.6 + noise(u * 2.3 - TIME * 0.21) * 0.4; float b = noise(u + vec2(0.0, 0.22) + TIME * 0.16) * 0.6 + noise(u * 2.3 + vec2(0.0, 0.5) - TIME * 0.21) * 0.4; c = rim.rgb * mix(0.012, 0.05, a); shine = rim.rgb * (0.02 * a + 0.07 * smoothstep(0.04, 0.2, a - b) + pow(shore, 3.0) * 0.3); nn = normalize(vec3(w.x * 0.5, 1.0, (a - b) * 1.6)); rough = 0.1;
		vec2 p = q / 34.0; vec2 cell = floor(p); float t = fract(TIME * 0.35 + hash(cell)); float d = length(fract(p) - 0.3 - 0.4 * vec2(hash(cell + 2.0), hash(cell + 4.0))); float bub = smoothstep(0.05, 0.0, abs(d - 0.22 * t)) * (1.0 - t) * step(0.72, hash(cell + 7.0)); shine += rim.rgb * bub * 0.6; }
	else if (kind == 2) { vec3 k = cells((q + (texture(noise_, q / 300.0).rg - 0.5) * 30.0) / 58.0); vec3 k2 = cells((q + 40.0) / 23.0); float crack = smoothstep(0.07, 0.0, k.y); c = rim.rgb * mix(0.08, 0.26, k.z) + 0.02; float arc = smoothstep(0.75, 1.0, noise(q / 30.0 + vec2(TIME * 2.3, -TIME * 1.9))) * crack; shine = rim.rgb * (crack * 0.55 + smoothstep(0.05, 0.0, k2.y) * 0.05 + 0.02 + pow(shore, 2.0) * 0.18) + arc * 0.8; rough = 0.08; nn = normalize(vec3((k.z - 0.5) * 0.3, 1.0, (fract(k.z * 7.0) - 0.5) * 0.3)); }
	else if (kind == 3) { float a = atan(o.y, o.x); float rr = length(o); float sw = noise(vec2(a * 2.2 + 3.0 * rr - TIME * 0.7, rr * 5.0 + TIME * 0.9)) ; float sw2 = noise(vec2(cos(a - TIME * 0.5 + rr * 4.0), sin(a - TIME * 0.5 + rr * 4.0)) * (2.0 + rr * 5.0)); float arm = smoothstep(0.5, 0.85, sw2) * smoothstep(0.05, 0.6, rr); c = vec3(0.004); shine = rim.rgb * (arm * 0.4 + pow(shore, 2.0) * 0.7 + pow(rr, 3.0) * 0.15 * sw) + vec3(1.0) * step(0.93, hash(floor(q / 13.0))) * smoothstep(0.16, 0.0, length(fract(q / 13.0) - 0.5)) * (0.5 + 0.4 * sin(TIME * 3.0 + floor(q.x / 13.0) * 7.0)) * (1.0 - rr); rough = 1.0; }
	else { float rr = length(o); float ring = sin((rr * 34.0 + TIME * 1.6 + n * 5.0)); c = rim.rgb * mix(0.2, 0.42, 0.5 + 0.5 * ring) * mix(0.35, 1.0, smoothstep(0.0, 0.6, rr)); shine = vec3(0.0); rough = 1.0; nn = normalize(vec3(o.x * ring * 0.6, 1.0, o.y * ring * 0.6)); }
	vec3 stone = vec3(0.07, 0.062, 0.06) * (0.6 + texture(noise_, vec2(q.x / 90.0, q.y / 20.0)).r); float lip = smoothstep(5.0, -3.0, e);
	ALBEDO = mix(mix(c, stone, wall), stone * 0.7, lip); EMISSION = mix(shine, rim.rgb * 0.2 * smoothstep(-26.0, 0.0, e2), wall) * (1.0 - lip); ROUGHNESS = mix(rough, 0.95, max(wall, lip)); SPECULAR = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(nn, vec3(0.0, 0.5, 0.8), wall), 0.0)).xyz); ALPHA = smoothstep(-4.0, -1.0, e);
}
"""
const POOLS: Dictionary = {0: 0, 1: 0, 3: 2, 4: 3, 7: 2, 10: 4}      ## art -> kind; all others are liquids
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
var fire: Color                 ## what its flames burn with (FloorsData "fire"; else its own colour)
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
	d.fire = Color(r.fd.get("fire", r.fd.accent)).lerp(Color(1.0, 0.66, 0.34), 0.35)
	d.rng.seed = hash([r.def.get("seed", 1), "look"])
	r.dressing = d
	d._used.append(r.shrine_at)
	for t in r.things: d._used.append(t.pos as Vector2)
	d._pillars()
	d._along_back_walls()
	d._along_sides()
	d._scatter()
	d._by_monuments()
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
	elif kind in Room.LIT: stage.torch(p + Vector2(0, 8), h * 0.95, fire.lerp(Color(1.0, 0.75, 0.5), 0.4), 330.0, 2.0 if kind != "crystal" else 1.2)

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
	_fire(stage, p + Vector2(0, 7), 80.0, Vector2(30, 42), fire)

func _flame(p: Vector2, h: float) -> void:
	flame(stage, p, h, fire, 0.62 if art == 13 else 1.2)      # out of a barrel only its tip shows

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
			while x < map.w and map.at(Vector2i(x, y)) == 1 and not map.marked.has(Vector2i(x, y - 1)) and map.at(Vector2i(x, y - 1)) == 0 and map.at(Vector2i(x, y - 2)) == 0 and (not fd.has("kit") or not neat or map.at(Vector2i(x, y - 3)) == 0): x += 1
			if x - from >= 2: _run(Vector2(from, y) * RiftMap.CELL, (x - from) * RiftMap.CELL, neat)
			x += 1

## One straight piece of back wall, `long` px from `a` (where its foot begins).
func _run(a: Vector2, long: float, neat: bool) -> void:
	if fd.get("chasm", false): return       # there is no wall: only an edge
	var glow: float = GLOWS.get(art, 0.0)
	if glow > 0.0:
		var many := maxi(roundi(long / glow), 1) if not (neat and fd.has("kit")) else Terrain.bays(long) + 1
		for i in many:
			var p := a + Vector2(long * (i + 0.5) / many, 12.0)
			if neat and fd.has("kit"):       # on the pilasters between the bays, every other one
				if i % 2 == (many / 2) % 2 and many > 2: continue
				p = a + Vector2(clampf(long * i / (many - 1), 16.0, long - 16.0), 26.0)
			if art == 12: _stand("crystal", p + Vector2(0, 6), rng.randf_range(0.6, 0.9), true)
			else:
				_note(p, func() -> void:
					stage.torch(p + Vector2(0, 6), 66.0, fire.lerp(Color(1.0, 0.75, 0.45), 0.5), 250.0, 1.7).light_specular = 0.1
					if art != 13 and DisplayServer.get_name() != "headless": _sconce(p))
	if neat:      # by the same measure to either side of the middle
		var n := Terrain.bays(long)
		var gap := long / n
		var mid := n / 2
		var great := _pick(["statue", "rune", "column"])
		var fire := _pick(LIGHTS)
		var third := _pick(HANGS + ["column"])
		for i in n:
			var off := absi(i - mid)
			var kind: String = great if off == 0 and n > 1 else (fire if off % 2 == 1 or n == 1 else third)
			if fd.has("kit"): kind = "" if off == 0 and n > 1 and fd.kit.has("great") else (great if off % 2 == 1 and rng.randf() < 0.6 else (fire if rng.randf() < 0.5 else ""))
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

## A light over every monument: fire over one, over the next what falls through the roof.
func _by_monuments() -> void:
	var cool := Stage.calm(Color(fd.get("sky", "8fa6d8")), 0.4)
	for i in map.marks().size():
		var box := map.world_rect(map._marks[i].box)
		_note(box.get_center(), func() -> void:
			var l := stage.torch(box.get_center() + Vector2(-20, box.size.y * 0.45), 120.0, fire.lerp(Color(1.0, 0.75, 0.5), 0.4) if i % 2 == 0 else cool.lerp(Color.WHITE, 0.3), 330.0, 2.6)
			l.light_specular = 0.15)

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
			if map.marked.has(c + Vector2i.LEFT) or map.marked.has(c + Vector2i.RIGHT): continue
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
			if rng.randf() > (0.36 if walls > 0 else 0.085): continue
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
float hash(vec2 p) { vec3 v = fract(vec3(p.xyx) * 0.1031); v += dot(v, v.yzx + 33.33); return fract((v.x + v.y) * v.z); }
uniform sampler2D a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D an : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float bright = 1.0;
uniform float size = 300.0;
uniform float worn = 0.2;
uniform float tile = 430.0;
uniform vec4 inlay : source_color;
uniform vec4 hot : source_color;
uniform int style = 0;
varying vec2 q;
void vertex() { q = VERTEX.xz * 100.0; }
float line(float d, float w) { return smoothstep(w, w * 0.4, abs(d)); }
vec2 cells(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); float m1 = 9.0; float m2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); float d = length(g + vec2(hash(i + g), hash(i + g + 19.7)) - f); if (d < m1) { m2 = m1; m1 = d; } else if (d < m2) m2 = d; }
	return vec2(m1, m2 - m1); }
float star(vec2 p, float n, float turn) { float s = 6.2831853 / n; float w = atan(p.y, p.x) + turn; return cos(floor(0.5 + w / s) * s - w) * length(p); }
float glyphs(float w, float r, float at, float high, float many) { vec2 g = vec2(w * many, (r - at) / high); if (abs(g.y) > 0.5) return 0.0; vec2 id = vec2(floor(g.x), 3.0); vec2 f = vec2(fract(g.x) * 5.0, (g.y + 0.5) * 6.0); if (f.x < 1.0 || f.x > 4.0) return 0.0;
	vec2 k = floor(f); return step(0.46, hash(id * 13.0 + k + 1.7)) * max(step(0.3, fract(f.x)), step(0.3, fract(f.y))); }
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
	vec2 p = q / size; float R = r / size; vec3 shine = vec3(0.0); float rough = 0.8; float gone = 1.0; float fine = texture(noise, q / 60.0).r;
	if (style == 1) {       // a grating over the melt
		vec2 g = 0.5 - abs(fract(p * 8.0) - 0.5); float in_grate = smoothstep(0.665, 0.655, R); float hole = in_grate * smoothstep(0.13, 0.19, min(g.x, g.y)); float bar = in_grate * (1.0 - hole);
		vec2 k = cells(q / 70.0 + texture(noise, q / 300.0 + TIME * 0.02).r * 2.0); shine = hot.rgb * hole * (0.03 + 0.42 * smoothstep(0.2, 0.0, k.y) + 0.1 * texture(noise, q / 210.0 - TIME * 0.03).r) * smoothstep(0.7, 0.2, R * 0.8);
		float rim = smoothstep(0.65, 0.66, R) * smoothstep(0.76, 0.75, R); float bolt = smoothstep(0.02, 0.012, length(vec2((fract(ang * 28.0) - 0.5) * R * 6.283 / 28.0, R - 0.705)));
		c = mix(c, vec3(0.045, 0.04, 0.038) * (0.6 + fine) + hot.rgb * bar * 0.03, max(bar, rim)); c = mix(c, vec3(0.11, 0.09, 0.08), bolt); c *= 1.0 - hole * 0.95; band *= 1.0 - max(in_grate, rim); rough = mix(rough, 0.45, max(bar, rim)); if (R < 0.76) gone = 0.0;
	} else if (style == 2) {       // broken open by heat from below
		vec2 k = cells((q + (texture(noise, q / 170.0).rg - 0.5) * 60.0) / 105.0); float wide = 0.13 * smoothstep(0.95, 0.1, R); float crack = smoothstep(wide, wide * 0.25, k.y) * smoothstep(0.95, 0.6, R); c *= 1.0 - crack * 0.9; c *= mix(0.45, 1.0, smoothstep(0.05, 0.5, R));
		shine = hot.rgb * (crack * (0.7 + 0.3 * sin(TIME * 1.1 + q.x * 0.02)) * 1.1 + smoothstep(wide * 2.6, 0.0, k.y) * 0.1 * smoothstep(0.9, 0.4, R)) + hot.rgb * glyphs(ang, R, 0.8, 0.07, 40.0) * 0.5;
	} else if (style == 3) {       // an eight-pointed star let into the slabs
		float s1 = max(abs(p.x), abs(p.y)); float s2 = max(abs(p.x + p.y), abs(p.x - p.y)) * 0.7071; float in_star = step(min(s1, s2), 0.46); float inner = step(max(s1, s2), 0.46); c = mix(c, c * mix(vec3(0.5), hot.rgb, 0.45) * 1.1, in_star * (1.0 - inner)); c = mix(c, c * 0.55, inner * step(0.2, R));
		band = max(band, max(line(s1 - 0.46, 0.008), line(s2 - 0.46, 0.008)) * step(R, 0.67)); band = max(band, line(R - 0.2, 0.008)); band = max(band, glyphs(ang, R, 0.78, 0.06, 44.0)); rough = 0.45;
	} else if (style == 4) {       // frozen over, and clear a long way down
		float ice = smoothstep(0.86, 0.8, R + (texture(noise, q / 200.0).r - 0.5) * 0.16); vec2 k = cells((q + (texture(noise, q / 240.0).rg - 0.5) * 90.0) / 130.0); float crack = smoothstep(0.035, 0.0, k.y); float deep_ = texture(noise, (q + vec2(0.0, 18.0)) / 420.0).r; vec3 blue = mix(vec3(0.006, 0.022, 0.05), vec3(0.022, 0.062, 0.11), smoothstep(0.35, 0.95, deep_)); blue = mix(blue, vec3(0.3, 0.42, 0.55), crack * 0.6 + smoothstep(0.2, 0.0, k.y) * 0.05);
		c = mix(c, blue, ice); shine = hot.rgb * ice * (0.05 * deep_ + crack * 0.08); rough = mix(0.8, 0.07, ice); band *= 1.0 - ice; n = mix(n, vec3(0.0, 0.0, 1.0), ice * 0.9); if (R < 0.8) gone = 0.0;
	} else if (style == 5) {       // the sun, half under the sand
		float ray = abs(fract(ang * 16.0) - 0.5) * 2.0; float sun = step(R, 0.3 + 0.42 * ray * step(0.32, R)) ; float wave_ = step(R, 0.3 + 0.24 * abs(fract(ang * 16.0 + 0.5) - 0.5) * 2.0); c = mix(c, c * vec3(1.35, 0.85, 0.5), sun); c = mix(c, c * vec3(0.6, 0.5, 0.55), wave_ * step(0.32, R)); band = max(band, max(line(R - 0.31, 0.012), line(R - (0.3 + 0.42 * ray), 0.012) * step(0.32, R))); band = max(band, line(R - 0.82, 0.008));
	} else if (style == 6) {       // a rose of stone and glass
		float k12 = (fract(ang * 12.0) - 0.5) * 6.283 / 12.0; float out_ = length(vec2(k12 * R, R - 0.6)) ; float k6 = (fract(ang * 6.0 + 0.5) - 0.5) * 6.283 / 6.0; float in_ = length(vec2(k6 * R, (R - 0.3) * 0.8)); float leaf = step(out_, 0.13); float leaf2 = step(in_, 0.115); float heart = step(R, 0.12);
		vec3 red = vec3(0.15, 0.012, 0.014); vec3 ivory = vec3(0.17, 0.14, 0.1); vec3 night = vec3(0.016, 0.02, 0.055); float t2 = hash(vec2(floor(ang * 12.0), 2.0)); c = mix(c, mix(red, night, step(0.5, fract(floor(ang * 12.0) * 0.5))) * (0.7 + 0.6 * fine), leaf); c = mix(c, ivory * (0.6 + 0.5 * fine), leaf2); c = mix(c, red * (0.7 + 0.6 * fine), heart); vec2 t = cells(q / 13.0); float grout = smoothstep(0.05, 0.16, t.y); c *= mix(1.0, mix(0.3, 0.75 + 0.6 * hash(floor(q / 13.0)), grout), max(max(leaf, leaf2), heart)); band = max(max(line(out_ - 0.13, 0.012), line(in_ - 0.115, 0.012)), max(line(R - 0.12, 0.012), max(line(R - 0.76, 0.009), line(R - 0.44, 0.006)))); rough = 0.35;
	} else if (style == 7) {       // a circle someone drew, and it has not gone out
		float beat = 0.75 + 0.25 * sin(TIME * 0.8); float g = glyphs(ang + TIME * 0.002, R, 0.74, 0.08, 34.0) + line(R - 0.8, 0.007) + line(R - 0.68, 0.007) + line(R - 0.24, 0.006); float tri = max(line(star(p, 3.0, 0.52) - 0.34, 0.007), line(star(p, 3.0, 3.66) - 0.34, 0.007)) * step(R, 0.68); g = max(g, tri); g *= smoothstep(0.3, 0.5, texture(noise, q / 180.0 + 0.7).r + 0.1); shine = hot.rgb * g * beat * 0.5; c = mix(c, c * 0.4, clamp(g, 0.0, 1.0)); band = 0.0;
	} else if (style == 8) {       // sunk, and full of still water
		float in_ = smoothstep(0.6, 0.59, R); float step_ = line(R - 0.62, 0.03); vec2 wv = vec2(texture(noise, q / 260.0 + TIME * 0.012).r, texture(noise, q / 260.0 - TIME * 0.01 + 0.4).r) - 0.5; c = mix(c * (1.0 + step_ * 0.35), hot.rgb * vec3(0.5, 0.75, 0.8) * 0.02 * (0.4 + fine), in_); shine = hot.rgb * vec3(0.5, 0.75, 0.8) * in_ * (0.006 + 0.05 * smoothstep(0.0, 0.35, wv.x + wv.y) + 0.12 * smoothstep(0.54, 0.6, R)); rough = mix(0.8, 0.06, in_); n = mix(n, vec3(wv, 1.0), in_); band *= 1.0 - in_; if (R < 0.6) gone = 0.0;
	} else if (style == 9) {       // muscle, drawn together round a mouth
		float fold = sin(R * 58.0 + texture(noise, vec2(ang * 3.0, R)).r * 9.0); float ray = sin(ang * 6.283 * 26.0 + sin(R * 9.0) * 2.0); c = vec3(0.12, 0.026, 0.025) * (0.55 + 0.25 * fold + 0.2 * ray) * mix(0.15, 1.1, smoothstep(0.1, 0.5, R)) * (0.7 + 0.5 * fine); n = vec3(ray * 0.35, fold * 0.45, 0.8); rough = 0.22; band = 0.0; float vein = smoothstep(0.04, 0.0, cells(q / 88.0).y); shine = hot.rgb * vein * 0.16 * (0.6 + 0.4 * sin(TIME * 1.9 - R * 9.0)); if (R < 0.9) gone = 0.0;
	} else if (style == 10) {       // two garlands wound through one another
		float w1 = 0.62 + 0.1 * sin(ang * 6.283 * 9.0); float w2 = 0.62 - 0.1 * sin(ang * 6.283 * 9.0); float over = step(0.0, sin(ang * 6.283 * 9.0 + 1.57)); float k1 = smoothstep(0.045, 0.036, abs(R - w1)); float k2 = smoothstep(0.045, 0.036, abs(R - w2)); vec3 moss = vec3(0.045, 0.075, 0.022) * (0.5 + fine); c = mix(c * 0.8, moss * mix(1.0, 0.6, abs(R - w1) / 0.045), k1); c = mix(c, moss * 1.15 * mix(1.0, 0.6, abs(R - w2) / 0.045), k2 * max(over, 1.0 - k1)); band = 0.0; shine = hot.rgb * smoothstep(0.62, 0.75, texture(noise, q / 34.0).r) * max(k1, k2) * 0.2;
	} else if (style == 11) {       // inlaid wood: the hours, and a needle for each wind
		float dark_ = step(0.5, fract(R * 5.0)); c = c * mix(vec3(1.25, 1.1, 0.9), vec3(0.5, 0.42, 0.4), dark_); float s16 = star(p, 16.0, 0.0); float pts = (1.0 - abs(fract(ang * 8.0) - 0.5) * 2.0); float needle = step(R, 0.16 + 0.44 * pow(1.0 - pts, 3.0)); c = mix(c, vec3(0.17, 0.11, 0.045) * (0.6 + 0.5 * fine), needle); band = max(line(R - (0.16 + 0.44 * pow(1.0 - pts, 3.0)), 0.009), max(line(R - 0.7, 0.007), max(line(R - 0.8, 0.007), glyphs(ang, R, 0.75, 0.06, 48.0)))); rough = 0.4;
	} else if (style == 12) {       // the drain of a street, and what stands in it
		float g = step(0.4, fract(p.x * 13.0)); float in_ = smoothstep(0.235, 0.225, R); shine = hot.rgb * in_ * g * (0.05 + 0.25 * texture(noise, q / 90.0 + TIME * 0.05).r); c = mix(c, vec3(0.1, 0.1, 0.095) * (0.6 + fine), max(in_ * (1.0 - g), line(R - 0.25, 0.022))); c *= 1.0 - in_ * g * 0.9; float gutter = line(fract(ang * 4.0) - 0.5, 0.02 / max(R, 0.1)) * step(0.27, R); c *= 1.0 - gutter * 0.6; band = 0.0; if (R < 0.27) gone = 0.0;
	}
	ALBEDO = mix(c * bright, inlay.rgb * 0.5, band); METALLIC = band * 0.8; ROUGHNESS = mix(rough, 0.42, band); SPECULAR = 0.35; EMISSION = shine;
	ALPHA = mix(1.0, there * mix(1.0, 0.25, smoothstep(0.62, 0.78, dirt)), gone);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x, 1.0, -n.y)), 0.0)).xyz);
}
"""
const STYLE: Dictionary = {0: 2, 1: 1, 2: 10, 3: 3, 4: 3, 6: 8, 7: 4, 10: 5, 11: 6, 12: 7, 13: 12, 14: 7, 15: 9, 16: 11, 17: 8, 18: 10, 19: 2, 20: 3, 21: 7, 22: 1}      ## art -> what the hall's floor shows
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
		"hot": Color(fd.get("glass", fd.accent)), "style": STYLE.get(art, 0), "worn": fd.get("worn", 0.18 if RiftMap.BUILT.has(map.layout) else 0.42), "tile": fd.get("cliff", 430.0), "inlay": (fd.accent as Color).lerp(Color(0.8, 0.6, 0.35), 0.7)})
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
		"col": Stage.calm(ac.lerp(Color(0.5, 0.55, 0.7), 0.6)) * 0.55, "much": (fd.get("fog", 0.17) as float) * 0.75})))
	var cool := Stage.calm(Color(fd.get("sky", ac.lerp(Color(0.6, 0.72, 1.0), 0.7))), 0.65)
	for c in map.spots(rng, 13.0, 5):       # here and there light falls in, hardly seen
		var p := map.pos_of(c)
		if p.distance_to(room.shrine_at) < 300.0: continue
		var q := QuadMesh.new()
		q.size = Vector2(230.0, 470.0) * Stage.U
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mat("shaft", SHAFT, {"noise": Spells.noise(), "col": Color(cool.r, cool.g, cool.b, 0.045)})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.basis = Basis.from_euler(Vector3(-Stage.PITCH, 0, 0)) * Basis(Vector3(0, 0, 1), -0.42)
		mi.position = Stage.at(p + Vector2(-88, -196), 0.0) + Vector3(0, 2.2, 0)
		stage.add_child(mi)
		stage.torch(p, 150.0, cool, 300.0, 0.9).light_specular = 0.2

## A pool that hurts, laid into the floor.
static func pool(s: Stage, r: Rect2, at_art: int, rim: Color) -> void:
	var half := Vector2(r.size.x, r.size.y / sin(Stage.PITCH)) * 0.5
	s.add_child(_sheet(r.get_center(), r.size + Vector2(24, 24), 0.7, mat("pool", POOL, {"noise_": Spells.noise(), "rim": rim, "half_": half, "kind": POOLS.get(at_art, 1)})))
	s.torch(r.get_center(), 26.0, rim, r.size.x * 1.2, 1.2).light_specular = 0.0
	if DisplayServer.get_name() == "headless": return
	var rng := RandomNumberGenerator.new()      # stones round its bank, laid or tumbled
	rng.seed = hash(r)
	var many := int((half.x + half.y) * 2.0 / 24.0)
	for kind in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Terrain._stone("r%d" % (kind * 3 + 1))
		mm.instance_count = many
		for i in many:
			var a := TAU * (i * 3 + kind + rng.randf_range(-0.4, 0.4)) / (many * 3)
			var o := Vector2(cos(a), sin(a))
			o /= pow(pow(absf(o.x), 2.6) + pow(absf(o.y), 2.6), 1.0 / 2.6)
			var big := rng.randf_range(13.0, 30.0)
			var p := r.get_center() + Vector2(o.x, o.y * sin(Stage.PITCH)) * (half + Vector2(6, 6))
			mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, 0)) * Basis.from_scale(Vector3(big, big * 0.7, big) * Stage.U), Stage.at(p, -big * 0.16)))
			mm.set_instance_color(i, Color.WHITE * rng.randf_range(0.6, 1.0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var face := "face_%d" % at_art if at_art != 16 else "roof_16"
		mi.material_override = Terrain._mat("rocks", Terrain.ROCKS, {"a": WeaponArt.world(face), "an": WeaponArt.bump(face, 6.0), "tile": 430.0, "col": Color.WHITE * 1.1})
		mi.layers = Terrain.LAYER
		s.add_child(mi)
