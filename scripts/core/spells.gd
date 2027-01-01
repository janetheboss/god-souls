class_name Spells
extends Node3D
## Magic with a body: blades that sweep round him, shock waves, rubble that flies and falls, cracks that glow and cool, bolts,
## falling rocks. All of it stands in the Stage's own 3D world, lit by it and lighting it. What lies on the floor is drawn with the
## floor; the rest (render layer 2) is seen by a second eye in the same place and laid over the fighters.
## Fx calls this for every slash, ring, burst and beam of the game; without a stage (tests, no screen) Fx draws as it did.

const U := Stage.U
const OVER := 2                   ## the render layer of what is seen over the fighters
const MOST := 90                  ## pieces alive; past it the small ones are left out

static var now: Spells            ## the one of the room he is in

var stage: Stage
var _eye: Camera3D
var _vp: SubViewport
var _live: Array = []             ## [node, age, life, step(node, k)]
var _follow: Array = []           ## [2D node, 3D node, px above the floor, turn(node3d, node2d, delta)]
var _pools: Dictionary = {}
static var _mats: Dictionary = {}
static var _meshes: Dictionary = {}

static func open(s: Stage) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var n := Spells.new()
	n.stage = s
	s.add_child(n)
	now = n

static func ready() -> bool:
	return is_instance_valid(now) and now.is_inside_tree()

func _ready() -> void:
	stage.cam.cull_mask &= ~OVER
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.world_3d = get_viewport().find_world_3d()
	Looks.fit(_vp, Viewport.MSAA_2X)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_eye = Camera3D.new()
	_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	_eye.near = 0.1
	_eye.far = 120.0
	_eye.cull_mask = OVER
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # it is laid over the other camera at each picture
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.95)
	env.ambient_light_energy = 0.38
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.4
	_eye.environment = env
	_vp.add_child(_eye)
	for i in TALLY_MOST:      # so many numbers lie ready: to make them at the first great blow of a floor stopped the game
		var hub := _bearer()
		for k in 5:
			var letter := MeshInstance3D.new()
			letter.layers = OVER
			letter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hub.add_child(letter)
		hub.visible = false
		_blank.append(hub)
		_words -= 1
	for ch in "0123456789.KM": _letter(ch, true)
	for kind: String in READY:      # and so many clouds and blots: the first pack that fell on a floor stopped the game for a tenth of a second
		_pools[kind] = []
		for i in READY[kind]:
			var g := _cloud(kind)
			g.emitting = false
			g.set_meta("till", 0)
			add_child(g)
			_pools[kind].append(g)
	for i in SPLATS:
		var m := MeshInstance3D.new()
		m.mesh = mesh("disc")
		m.material_override = _mat("splat", false)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_splats.append([m, 1.0])
	var key := DirectionalLight3D.new()   # stones and ice in the air have a side in the light and one in the dark
	key.rotation = Vector3(deg_to_rad(-40.0), deg_to_rad(-48.0), 0)
	key.light_color = Color(1.0, 0.96, 0.9)
	key.light_energy = 1.25
	key.light_cull_mask = OVER
	key.layers = OVER                     # an eye sees by the lights of its own layer only
	add_child(key)
	var cl := CanvasLayer.new()
	cl.layer = 1
	add_child(cl)
	var tr := TextureRect.new()
	tr.texture = _vp.get_texture()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	tr.material = cm
	cl.add_child(tr)
	if not _warm: _warm_up()

func _exit_tree() -> void:
	for e in _live: e[3] = Callable()
	if now == self:
		now = null

func _process(delta: float) -> void:
	var sz := Vector2i(get_viewport().get_visible_rect().size)
	var px := DisplayServer.window_get_size()
	sz = Vector2i(Vector2(sz) * clampf(float(px.y) / maxf(sz.y, 1.0), 1.0, 1.5))
	if _vp.size != sz:
		_vp.size = sz
	_eye.global_transform = stage.cam.global_transform
	_eye.size = stage.cam.size
	_clock += delta
	for i in range(_live.size() - 1, -1, -1):
		var e: Array = _live[i]
		e[1] += delta
		var k: float = (e[1] as float) / (e[2] as float)
		if k >= 1.0 or not is_instance_valid(e[0]):
			if e.size() > 4:      # a number: the next one is written on it
				(e[0] as Node3D).visible = false
				_blank.append(e[0])
				e[3] = Callable()      # (what moves it knows it, and it would be kept for ever)
				_words -= 1
			elif is_instance_valid(e[0]): (e[0] as Node).queue_free()
			_live.remove_at(i)
		else:
			(e[3] as Callable).call(e[0], k)
	for key in _warns.keys():      # nobody asks for it any more
		if Engine.get_process_frames() - (_warns[key][1] as int) > 1:
			(_warns[key][0] as Node).queue_free()
			_warns.erase(key)
	for s in _splats:
		if not (s[0] as Node3D).visible: continue
		s[1] += delta / 9.0
		_k(s[0], minf(s[1], 1.0))
		if s[1] >= 1.0: (s[0] as Node3D).visible = false
	for i in range(_follow.size() - 1, -1, -1):
		var f: Array = _follow[i]
		if not is_instance_valid(f[0]) or not (f[0] as Node).is_inside_tree() or not is_instance_valid(f[1]):
			if is_instance_valid(f[1]): (f[1] as Node).queue_free()
			_follow.remove_at(i)
		else:
			if f[4]:
				f[4] = false
				(f[1] as Node3D).visible = true
			var up: float = (f[2] as Callable).call(f[0]) if f[2] is Callable else f[2]
			(f[1] as Node3D).position = Stage.at(Stage.where(f[0] as Node2D), up)
			if f[3] != null:
				voice = f[5]
				theirs = f[6]
				(f[3] as Callable).call(f[1], f[0], delta)
				voice = 1.0
				theirs = false

# --- making things -------------------------------------------------------------------------------------------------
const NOISE := "uniform sampler2D noise : repeat_enable, filter_linear_mipmap;\n"
const HEAD := "shader_type spatial;\nrender_mode %s, unshaded, depth_draw_never, shadows_disabled;\n" + NOISE + "instance uniform vec4 col : source_color = vec4(1.0);\ninstance uniform float k = 0.0;\ninstance uniform float a1 = 0.0;\ninstance uniform float a2 = 1.0;\ninstance uniform float voice = 1.0;\nfloat lit(vec3 n) { return clamp(dot(n, vec3(-0.45, 0.78, 0.43)) * 0.6 + 0.4, 0.0, 1.0); }\n"
const CODES: Dictionary = {
	# (col's alpha: 1 a broad blade, towards 0 a thin one)
	# a blade's wake: a curved body, thick in the middle and sharp at its rim, streaked and torn behind the head that runs round it.
	# a1: how wide (radians), a2: which way
	"slash": ["blend_mix, cull_back", """varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	float a = atan(p.y, p.x) * a2; float w = max(a1, 0.1); float t = (a + w * 0.5) / w; if (t < 0.0 || t > 1.0) discard;
	float h = (1.0 - pow(1.0 - k, 2.6)) * 1.35; float behind = h - t; if (behind < 0.0) discard;
	float n = texture(noise, vec2(UV.x * 1.5, t * w * 0.10 - k * 0.12)).r; float n2 = texture(noise, vec2(UV.x * 3.7 + 0.4, t * w * 0.21 - k * 0.3)).r;
	float streak = smoothstep(0.32, 0.72, n * 0.6 + n2 * 0.45); float tail = exp(-behind * 1.7) * pow(1.0 - k, 0.4); float edge = smoothstep(0.80, 0.97, UV.x);
	float ends = smoothstep(0.0, 0.1, t) * smoothstep(0.0, 0.05, 1.0 - t) * smoothstep(0.0, 0.03, behind);
	float dens = tail * (smoothstep(mix(0.72, 0.05, col.a), mix(0.9, 0.6, col.a), UV.x) * (0.18 + 0.95 * streak) + edge * 0.7);
	vec3 N = normalize(NORMAL); float d = lit(N); float spec = pow(max(dot(reflect(-vec3(-0.45, 0.78, 0.43), N), normalize(VIEW)), 0.0), 18.0);
	float grey = smoothstep(0.35, 0.1, max(col.r, max(col.g, col.b)) - min(col.r, min(col.g, col.b))); vec3 c = mix(col.rgb, vec3(0.30, 0.38, 0.52), grey * 0.85);   // steel: blue in the shade, white at the rim
	float body = pow(d, 2.2) * (0.25 + 0.9 * streak * n2 * 1.6); ALBEDO = c * mix(0.05, 1.25, body) + mix(c, col.rgb, 0.5) * edge * edge * 0.9 + vec3(1.0) * (edge * exp(-behind * 6.0) * 0.7 + spec * 0.3 * streak);
	ALPHA = clamp(smoothstep(0.12, 0.44, dens) * ends * 0.92, 0.0, 1.0);
}"""],
	# a shock running over the floor: its light
	"ring": ["blend_add", """varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	float r = length(p); if (r > 1.0) discard; float R = (1.0 - pow(1.0 - k, 2.4)) * 0.94; float a = atan(p.y, p.x);
	float n = texture(noise, vec2(a * 0.48, r * 0.6 - k * 0.4)).r;
	float band = exp(-pow((r - R) / (0.03 + 0.04 * k), 2.0)); float in_ = smoothstep(R - 0.5, R, r) * step(r, R);
	float thin = exp(-pow((r - R) / 0.011, 2.0)); ALBEDO = mix(col.rgb * (0.6 + n), vec3(1.0), thin * 0.4); ALPHA = clamp((thin * (0.12 + 0.75 * smoothstep(0.35, 0.8, n)) + band * (0.12 + 0.6 * n) + in_ * 0.12 * n * n) * pow(1.0 - k, 1.3), 0.0, 1.0);
}"""],
	# and its body: a wave with a steep front, breaking up as it runs. UV.x round it, UV.y from its back over the crest to its front
	"swell": ["blend_mix", """void vertex() { float n = textureLod(noise, vec2(UV.x * 3.0, k * 0.4), 0.0).r; VERTEX.y *= 0.35 + 1.5 * n; VERTEX.xz *= 0.96 + 0.09 * n; }
void fragment() {
	float n = texture(noise, vec2(UV.x * 3.0, UV.y * 0.35 - k * 0.5)).r; float n2 = texture(noise, vec2(UV.x * 9.0, UV.y * 0.6 - k)).r;
	vec3 N = normalize(NORMAL); if (!FRONT_FACING) N = -N; float crest = smoothstep(0.35, 0.62, UV.y) * smoothstep(0.95, 0.7, UV.y);
	ALBEDO = col.rgb * mix(0.12, 1.1, lit(N) * (0.4 + 0.8 * n)) + (col.rgb * 0.9 + vec3(0.35)) * crest * n2 * (1.0 - k);
	ALPHA = clamp(smoothstep(0.25 + 0.6 * k, 0.55 + 0.6 * k, n * 0.7 + n2 * 0.35 + crest * 0.3) * smoothstep(0.0, 0.3, UV.y) * smoothstep(0.0, 0.2, k) * pow(1.0 - k, 0.6), 0.0, 1.0);
}"""],
	# a point of force driven forward: lit like a thing, streaked along its length, open at the back. UV.y 1 is the point
	"lance": ["blend_mix, cull_back", """void fragment() {
	float n = texture(noise, vec2(UV.x * 2.0, UV.y * 0.35 + k * 1.2)).r; float n2 = texture(noise, vec2(UV.x * 6.0, UV.y * 0.7 + k * 2.0)).r; float grey = smoothstep(0.35, 0.1, max(col.r, max(col.g, col.b)) - min(col.r, min(col.g, col.b)));
	vec3 c = mix(col.rgb, vec3(0.30, 0.38, 0.52), grey * 0.8); float d = lit(normalize(NORMAL)); float head = smoothstep(0.55, 0.95, UV.y);
	ALBEDO = c * mix(0.15, 1.2, d * (0.4 + n)) + mix(c, vec3(1.0), 0.6) * head * d * 0.9; ALPHA = clamp(smoothstep(0.3 + 0.4 * k, 0.62 + 0.4 * k, n * 0.6 + n2 * 0.4 + head * 0.5) * smoothstep(0.0, 0.5, UV.y) * pow(1.0 - k, 0.4), 0.0, 1.0);
}"""],
	# spilled blood on the floor: a torn wet blot with drops thrown out of it, drying. k: how old it is, a1: a seed
	"splat": ["blend_mix", """varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	float r = length(p); if (r > 1.0) discard; float a = atan(p.y, p.x); float n = texture(noise, p * 0.45 + a1).r; float ray = texture(noise, vec2(a * 0.95 + a1, a1)).r;
	float grown = 1.0 - pow(1.0 - min(k * 30.0, 1.0), 3.0); float d = r / max(grown, 0.05); float edge = 0.55 + (ray - 0.5) * 1.3 + (n - 0.5) * 0.6;
	vec2 g = p * 5.0 + a1; vec2 c = floor(g); vec2 f = fract(g) - 0.5; float h = fract(sin(dot(c, vec2(12.99, 78.23))) * 43758.5); float bead = step(0.72, h) * smoothstep(0.32 * h, 0.2 * h, length(f)) * step(r, 0.92);
	float body = smoothstep(edge + 0.05, edge - 0.05, d); float m = max(body, bead * grown); if (m < 0.02) discard;
	float wet = pow(1.0 - k, 3.0); float rim = body * smoothstep(edge - 0.16, edge - 0.02, d); float sheen = pow(texture(noise, p * 1.6 + a1 + 0.3).r, 5.0) * wet;
	ALBEDO = mix(col.rgb * 0.22, col.rgb * 0.75, wet) * (0.7 + 0.5 * n) * (1.0 - 0.35 * rim) + vec3(0.9, 0.45, 0.4) * sheen * 0.8; ALPHA = m * 0.92 * smoothstep(1.0, 0.75, k);
}"""],
	# a band cut with marks, a light running round it. UV.x round it, UV.y over it. a1: how much of the round there is, a2: how bright
	"hoop": ["blend_mix", """void fragment() {
	float t = UV.x; if (t > a1) discard; float n = texture(noise, vec2(t * 5.0 - TIME * 0.25, UV.y * 0.5)).r;
	vec3 N = normalize(NORMAL); if (!FRONT_FACING) N = -N; float top = smoothstep(0.3, 0.42, UV.y) * smoothstep(0.7, 0.58, UV.y);
	float cut = smoothstep(0.36, 0.42, abs(fract(t * 30.0) - 0.5)) * top; float ends = a1 > 0.995 ? 1.0 : smoothstep(0.0, 0.25, t) * smoothstep(a1, a1 - 0.02, t);
	float run = pow(fract(t / max(a1, 0.01) - TIME * 0.45), 10.0);
	ALBEDO = mix(vec3(0.05), col.rgb * 0.22, 0.7) * (0.25 + 1.1 * pow(lit(N), 1.6)) * (0.6 + 0.8 * n) + col.rgb * a2 * (cut * (0.45 + 1.1 * n) + run * top * 1.3) + vec3(0.6) * a2 * run * cut;   // dark metal, its cuts alight ALPHA = clamp(ends * 0.95, 0.0, 1.0);
}"""],
	# a sphere of force round someone: glass at its heart, light at its rim. a2: how strong
	"shell": ["blend_mix, cull_back", """varying vec3 o;
void vertex() { o = VERTEX; }
void fragment() {
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0); float n = texture(noise, vec2(atan(o.z, o.x) * 0.318, o.y * 0.6 - TIME * 0.12)).r; float rim = pow(1.0 - f, 2.2);
	float vein = smoothstep(0.045, 0.0, abs(n - 0.5)); float d = lit(normalize(NORMAL));
	ALBEDO = col.rgb * (0.45 + 0.9 * d) + vec3(1.0) * (rim * rim * 0.7 + vein * 0.2 + pow(d, 12.0) * 0.5); ALPHA = clamp((rim * 0.85 + 0.03 + vein * 0.14 + pow(d, 12.0) * 0.4) * a2, 0.0, 0.95);
}"""],
	# a dead thing's robe: lit cloth above, frayed to nothing below. UV.y 0 at the hem, 1 at the crown
	"ghost": ["blend_mix, cull_back", """void vertex() { float n = textureLod(noise, vec2(UV.x + TIME * 0.1, UV.y - TIME * 0.35), 0.0).r - 0.5; VERTEX.xz += n * 0.7 * (1.0 - UV.y); }
void fragment() {
	float n = texture(noise, vec2(UV.x * 2.0, UV.y * 0.7 + TIME * 0.3)).r; float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = col.rgb * mix(0.18, 1.1, lit(normalize(NORMAL)) * (0.5 + n)) + col.rgb * pow(1.0 - f, 2.0) * 0.8; ALPHA = clamp(smoothstep(0.35, 0.65, n + UV.y * 1.1 - 0.25) * 0.88, 0.0, 1.0);
}"""],
	# a band winding up round someone: bright where it passes before him, dark behind. UV.x up along it, UV.y across
	"ribbon": ["blend_mix", """void fragment() {
	float n = texture(noise, vec2(UV.x * 1.6 - k * 1.8, UV.y * 0.4 + a1)).r; float across = sin(UV.y * 3.14159); float run = smoothstep(k * 2.6 - 1.4, k * 2.6 - 0.7, UV.x) * smoothstep(k * 2.6 + 0.05, k * 2.6 - 0.25, UV.x);
	float face = dot(normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0), normalize(VIEW)) * (FRONT_FACING ? 1.0 : -1.0); float front = smoothstep(-0.3, 0.4, face);
	ALBEDO = col.rgb * mix(0.22, 1.3, front) * (0.5 + n) + vec3(1.0) * pow(across, 5.0) * 0.5 * front;
	ALPHA = clamp(smoothstep(0.1, 0.6, across * (0.5 + n)) * run * mix(0.5, 1.0, front) * smoothstep(0.05, 0.45, abs(face)) * smoothstep(1.0, 0.7, UV.x), 0.0, 1.0);
}"""],
	# a whirlwind's skin: streaks of sand racing round it and up. k: how much of it there is, a1: a seed
	"funnel": ["blend_mix", """void fragment() {
	float n = texture(noise, vec2(UV.x * 2.0 + TIME * 1.5 + UV.y * 0.9 + a1, UV.y * 0.8 - TIME * 0.35)).r; float n2 = texture(noise, vec2(UV.x * 4.0 + TIME * 2.6 + UV.y * 1.8, UV.y * 2.6 + a1)).r;
	float face = abs(dot(normalize(NORMAL), normalize(VIEW))); float s = n * 0.6 + n2 * 0.5;
	ALBEDO = col.rgb * mix(0.35, 1.7, smoothstep(0.35, 0.8, s)) * mix(1.15, 0.75, UV.y);
	ALPHA = clamp(smoothstep(0.34, 0.62, s) * smoothstep(1.0, 0.72, UV.y) * smoothstep(0.0, 0.05, UV.y) * mix(1.0, 0.72, face) * k, 0.0, 1.0);
}"""],
	# light standing in the air, facing the eye: a bright heart, threads racing up it, wide and soft at its foot. a1: a seed
	"column": ["blend_add", """void fragment() {
	float up = 1.0 - UV.y; float x = abs(UV.x - 0.5) * 2.0; float on = smoothstep(0.0, 0.1, k); float off = pow(1.0 - k, 1.5); float thin = mix(1.0, 0.25, smoothstep(0.15, 1.0, k));
	float n = texture(noise, vec2(UV.x * 1.3 + a1, up * 0.55 - TIME * 1.1)).r; float n2 = texture(noise, vec2(UV.x * 4.2 + a1 * 3.0, up * 0.35 - TIME * 1.9)).r;
	float w = thin * (0.34 + 0.5 * exp(-up * 9.0)) * (0.85 + 0.35 * n); float heart = exp(-pow(x / (w * 0.32), 2.0)); float air = exp(-pow(x / w, 2.0)); float thread = smoothstep(0.55, 0.8, n2) * air;
	float tall = pow(1.0 - up, 0.8) * smoothstep(0.0, 0.12, up); float foot = exp(-pow((up - 0.05) * 16.0, 2.0)) * exp(-x * x * 9.0);
	ALBEDO = mix(col.rgb * (0.8 + 0.6 * n), mix(col.rgb, vec3(1.0), 0.85) * 1.2, clamp(heart * 0.85 + foot * 0.6, 0.0, 1.0)); ALPHA = clamp((heart * 0.75 + air * 0.28 + thread * 0.6) * tall + foot * 0.7, 0.0, 1.0) * on * off;
}"""],
	# where a blow lands: rays of uneven length round a white point, gone at once. a1: a seed
	"star": ["blend_add", """void fragment() {
	vec2 q = (UV - 0.5) * 2.0; float r = length(q); if (r > 1.0) discard; float a = atan(q.y, q.x) + a1 * 6.283; float ray = 0.0;
	for (int i = 0; i < 7; i++) { float t = float(i) * 0.8976 + sin(float(i) * 12.99 + a1 * 40.0) * 0.32; float long_ = 0.35 + 0.65 * fract(sin(float(i) * 78.2 + a1 * 91.0) * 437.5); float d = abs(mod(a - t + 3.14159, 6.28319) - 3.14159); ray += exp(-pow(d * r * 26.0 / (1.0 - 0.5 * r / long_ + 0.01), 2.0)) * smoothstep(long_ * (0.4 + k * 0.8), 0.0, r); }
	float core = exp(-r * r * mix(34.0, 90.0, k)); float air = exp(-r * r * 7.0) * 0.35;
	ALBEDO = mix(col.rgb, vec3(1.0), clamp(core + ray * 0.45, 0.0, 1.0)) * 1.2; ALPHA = clamp(core + ray * 0.9 + air, 0.0, 1.0) * pow(1.0 - k, 1.2);
}"""],
	# broken ground: the cracks glow and cool. a1: a seed
	"crack": ["blend_mix", """varying vec2 p;
vec2 h2(vec2 q) { q = vec2(dot(q, vec2(127.1, 311.7)), dot(q, vec2(269.5, 183.3))); return fract(sin(q) * 43758.5453); }
void vertex() { p = VERTEX.xz; }
void fragment() {
	float r = length(p); if (r > 1.0) discard; vec2 q = p * 3.4 + a1; q += (texture(noise, p * 0.4 + a1).rg - 0.5) * 1.1;
	vec2 g = floor(q); vec2 f = fract(q); float d1 = 8.0; float d2 = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); float d = length(o + h2(g + o) - f); if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; } }
	float e = d2 - d1; float reach = 1.0 - smoothstep(0.35, 1.0, r + (texture(noise, p * 0.7).r - 0.5) * 0.5);
	float open = smoothstep(0.0, 0.05, k); float thin = clamp(1.1 - r, 0.05, 1.0) * (0.45 + 0.9 * texture(noise, p * 1.7 + a1).r); float line = (1.0 - smoothstep(0.02 * thin, 0.115 * thin, e)) * reach; float core = (1.0 - smoothstep(0.0, 0.05 * thin, e)) * reach;
	float hot = pow(1.0 - k, 2.2); float burnt = (1.0 - smoothstep(0.0, 0.75, r)) * 0.45;
	ALBEDO = mix(vec3(0.015), col.rgb * 2.6 + vec3(0.5) * hot, core * hot); ALPHA = clamp((line * 0.9 + burnt) * open * (1.0 - smoothstep(0.7, 1.0, k)), 0.0, 1.0);
}"""],
	# dust or light thrown up where a shock passes: a skirt that flares, folds and tears. a1: a seed, a2: how dense
	"wall": ["blend_mix", """void vertex() {
	float up = 1.0 - UV.y; float n = textureLod(noise, vec2(UV.x * 2.0 + a1, up * 0.3 - k * 0.5), 0.0).r;
	VERTEX.xz *= 0.82 + up * (0.18 + 0.30 * k) + (n - 0.45) * 0.55 * (0.35 + up); VERTEX.y += (n - 0.5) * 0.5 * up;
}
void fragment() {
	float up = 1.0 - UV.y; float n = texture(noise, vec2(UV.x * 4.0 + a1, UV.y * 0.6 + k * 0.7)).r; float n2 = texture(noise, vec2(UV.x * 11.0 + 0.3, UV.y * 1.4 + k * 1.3)).r;
	vec3 N = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); float m = n * 0.65 + n2 * 0.45;
	ALBEDO = col.rgb * mix(0.35, 1.45, lit(N)) * (0.55 + 0.7 * n2); ALPHA = clamp(smoothstep(0.42 + 0.25 * up + 0.3 * k, 0.66 + 0.25 * up + 0.3 * k, m) * smoothstep(0.0, 0.12, up) * smoothstep(1.0, 0.55, up) * pow(1.0 - k, 0.7) * a2 * 0.7, 0.0, 0.8);
}"""],
	# a bolt or a ray along its tube. a1: 1 lightning, 0 a steady beam
	"beam": ["blend_add", """void vertex() { if (a1 > 0.5) { float n = textureLod(noise, vec2(UV.y * 0.8 + k * 3.0, 0.3), 0.0).r - 0.5; float m = textureLod(noise, vec2(UV.y * 2.3 - k * 2.0, 0.7), 0.0).r - 0.5; float e = smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.88, UV.y); VERTEX.xz += vec2(n + m * 0.5, m - n * 0.4) * a2 * e; } }
void fragment() {
	float f = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6); float n = texture(noise, vec2(UV.x, UV.y * 1.5 - k * 2.5)).r;
	float air = abs(a1 - 0.6) < 0.1 ? 1.0 : 0.0; float still = a1 < 0.3 ? 1.0 : 0.0; float ray = still * step(0.1, a1); float ends = mix(mix(1.0, smoothstep(0.0, 0.06, UV.y) * smoothstep(1.0, 0.94, UV.y), still), smoothstep(0.0, 0.35, UV.y), ray); f = mix(f, pow(f, 3.0), ray);
	ALBEDO = mix(col.rgb * (0.7 + 0.9 * n), vec3(1.5), smoothstep(0.72, 0.99, f) * (0.35 + n) * (1.0 - air)); ALPHA = clamp(mix(f, f * f * 0.55, air) * (0.35 + 1.0 * n) * ends * pow(1.0 - k, 0.9), 0.0, 1.0);
}"""],
	# burning or shining matter: a ball whose heart boils. a2 0: only the glow round something solid
	"ball": ["blend_add", """varying vec3 o;
void vertex() { o = VERTEX; float n = textureLod(noise, VERTEX.xy * 0.5 + TIME * 0.6, 0.0).r; VERTEX += NORMAL * (n - 0.4) * 0.35 * a1; }
void fragment() {
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0); float n = texture(noise, o.xy * 0.7 + vec2(TIME * 0.7, -TIME)).r;
	ALBEDO = mix(col.rgb * (0.4 + 1.3 * n), vec3(1.5, 1.4, 1.3), pow(f, 5.0) * (0.2 + n) * a2); ALPHA = clamp(mix(pow(f * (1.0 - f) * 4.0, 2.2) * 0.38, pow(f, 1.8), a2) * (0.25 + 1.2 * n) * (1.0 - k), 0.0, 1.0);
}"""],
	# a standing shaft of light: soft at its sides and its foot, thinning as it rises. a2: how strong
	"shaft": ["blend_add", """void fragment() {
	float f = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2); float n = texture(noise, vec2(UV.x * 2.0, UV.y * 1.3 + TIME * 0.12)).r; float up = 1.0 - UV.y;
	ALBEDO = col.rgb * (0.6 + 0.8 * n); ALPHA = clamp(f * smoothstep(0.0, 0.07, up) * pow(1.0 - up, 1.2) * (0.35 + 0.9 * n) * a2, 0.0, 1.0);
}"""],
	# what a flying thing leaves behind it: bright at the head (UV.y 0), gone at the end
	"tail": ["blend_add", """void fragment() {
	float f = abs(dot(normalize(NORMAL), normalize(VIEW))); float n = texture(noise, vec2(UV.x * 0.7, UV.y * 0.9 - TIME * 2.2)).r; float n2 = texture(noise, vec2(UV.x * 1.4 + 0.3, UV.y * 2.2 - TIME * 3.7)).r; float l = 1.0 - UV.y; float nose = smoothstep(0.0, 0.1, UV.y);
	float thread = pow(f, 14.0) * pow(l, 1.1); float air = pow(f, 1.6) * pow(l, 1.9) * smoothstep(0.25 + 0.3 * UV.y, 0.75, n * 0.6 + n2 * 0.5 + l * 0.25);
	ALBEDO = mix(col.rgb * (0.7 + 0.8 * n2), mix(col.rgb, vec3(1.0), 0.8) * 1.25, clamp(thread * 1.3 + pow(l, 9.0) * f, 0.0, 1.0)); ALPHA = clamp(thread * 0.95 + air * 0.75, 0.0, 1.0) * nose;
}"""],
	# a wall of light or wind that travels: a crescent standing up, its crest torn. UV.x along it, UV.y up
	"crest": ["blend_add", """void fragment() {
	float n = texture(noise, vec2(UV.x * 1.4 + a1, UV.y * 0.7 + TIME * 1.6)).r; float n2 = texture(noise, vec2(UV.x * 4.0, UV.y * 1.5 + TIME * 2.6)).r; float up = 1.0 - UV.y;
	float side = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x); float top = smoothstep(0.95 * side, 0.25 * side, up + (n - 0.5) * 0.7);
	float foot = exp(-up * 7.0); ALBEDO = col.rgb * (0.35 + 1.5 * n2) + vec3(1.0) * (foot * 0.35 + pow(n2, 3.0) * 0.5); ALPHA = clamp(side * top * (0.25 + 0.9 * n * n2 + foot * 0.6), 0.0, 1.0) * (1.0 - k);
}"""],
	# a sign written on the floor in light: two rings with letters between them, two triangles turning against them. a1: a seed, a2: how fast
	"glyph": ["blend_add", """varying vec2 p;
void vertex() { p = VERTEX.xz; }
float ln(float d, float w) { return smoothstep(w, w * 0.25, abs(d)); }
void fragment() {
	float r = length(p); if (r > 1.0) discard; float a0 = atan(p.y, p.x); float a = a0 + TIME * a2; float on = smoothstep(0.0, 0.14, k); float off = 1.0 - smoothstep(0.55, 1.0, k);
	float g = ln(r - 0.95, 0.012) + 0.6 * ln(r - 0.925, 0.006) + ln(r - 0.74, 0.009) + ln(r - 0.40, 0.009) + 0.7 * ln(r - 0.43, 0.005);
	float cell = a * 3.819719; float u = fract(cell) - 0.5; float v = (r - 0.845) / 0.085; float h = fract(sin(mod(floor(cell), 24.0) * 91.7 + a1 * 13.0) * 437.5); float h2 = fract(h * 7.13);
	float s = ln(u + 0.12, 0.055) * step(0.25, h) + ln(u * 0.8 + v * 0.28 * (h2 > 0.5 ? 1.0 : -1.0) - 0.04, 0.055) + ln(v - (h2 - 0.5) * 1.2, 0.13) * step(abs(u), 0.25) * step(h, 0.7);
	g += clamp(s, 0.0, 1.0) * step(abs(v), 0.9);
	float b = a0 - TIME * a2 * 0.7; for (int i = 0; i < 2; i++) { float m = mod(b + float(i) * 3.14159, 2.0944) - 1.0472; g += ln(cos(m) * r - 0.37, 0.008) * step(r, 0.75) + 0.5 * ln(cos(m) * r - 0.345, 0.004) * step(r, 0.72); }
	float n = texture(noise, p * 0.8 + TIME * 0.1).r; float n2 = texture(noise, vec2(a0 * 0.6 - TIME * 0.05, r * 1.4 - TIME * 0.22)).r;       // light rises in it, and gathers along its rim
	float halo = exp(-r * r * 2.6) * 0.12 + smoothstep(0.38, 0.95, n2) * 0.15 * smoothstep(0.98, 0.6, r) + exp(-pow((r - 0.95) * 11.0, 2.0)) * 0.25;
	vec3 deep = pow(col.rgb, vec3(1.7)); ALBEDO = deep * (0.9 + 0.9 * n) + mix(deep, vec3(1.0), 0.35) * clamp(g, 0.0, 1.0) * (0.5 + n); ALPHA = clamp((g * (0.6 + 0.6 * n) + halo) * on * off, 0.0, 1.0);
}"""],
	# a ray that burns on and on along its tube: a1 1: the white thread of it, 0: the light wound round that. a2: how long it is
	"ray": ["blend_add", """void fragment() {
	float f = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5); float along = UV.y * a2; float n = texture(noise, vec2(UV.x * 2.0, along * 0.35 + TIME * 3.4)).r;
	float coil = pow(0.5 + 0.5 * sin(UV.x * 12.566 + along * 4.0 + TIME * 24.0), 5.0); float near = (0.5 - UV.y) * 2.0 * a2; float ends = mix(smoothstep(0.1, 2.2, near), smoothstep(0.0, 0.12, near), a1) * smoothstep(0.0, 0.03, UV.y);      // a tube's side runs from 0 at its far end to 0.5
	ALBEDO = mix(col.rgb * (0.8 + 1.0 * n), vec3(1.25, 1.1, 1.4), a1 * smoothstep(0.45, 0.95, f)); ALPHA = clamp(mix((f * 0.22 + coil * 0.55) * (0.35 + n), f * (0.7 + 0.5 * n), a1) * ends * (1.0 - k), 0.0, 1.0);
}"""],
	# a film of gas (tools/fluid.py): it burns in its colour, cools, and is smoke. k: its age, a1: 1 fire, 0 only smoke or something wet
	"film": ["blend_premul_alpha", """uniform sampler2D film : filter_linear;
void fragment() {
	float AGE = k; vec4 TONE = col; float hot = a1;
	float i_ = clamp(AGE, 0.0, 0.999) * 63.0; vec2 q = clamp(UV, 0.004, 0.996); float a_ = floor(i_); float b_ = min(a_ + 1.0, 63.0);
	vec4 c = mix(textureLod(film, (vec2(mod(a_, 8.0), floor(a_ / 8.0)) + q) / 8.0, 0.0), textureLod(film, (vec2(mod(b_, 8.0), floor(b_ / 8.0)) + q) / 8.0, 0.0), fract(i_));
	float h = c.r * hot; float soft_ = c.a * c.a * (1.4 - 0.4 * c.a); float cover = soft_ * TONE.a * mix(1.0, 0.62 - 0.3 * AGE, hot); vec3 t = TONE.rgb;
	float warm = smoothstep(0.1, 0.45, t.r - t.b); vec3 glow = pow(t, vec3(mix(1.5, 1.0, warm))) * h * h * 1.05 + mix(mix(t, vec3(1.0), 0.35), mix(t, vec3(1.0, 0.8, 0.45), 0.3), warm) * smoothstep(0.45, 1.0, h) * 0.75 + mix(mix(t, vec3(1.0), 0.75), vec3(1.0, 0.9, 0.7), warm) * smoothstep(0.88, 1.0, h) * 0.34;      // fire is yellow at its heart, everything else a paler kind of itself
	vec3 body = mix(t * 1.5, mix(t * 0.22, vec3(0.16, 0.145, 0.14), warm), hot) * (0.12 + 1.05 * c.g * c.g);
	ALBEDO = body * cover * mix(1.0, 1.0 - 0.75 * smoothstep(0.2, 0.8, h), hot) + glow * c.a * max(TONE.a, 0.55) * hot; ALPHA = cover * mix(1.0, 0.75, hot * smoothstep(0.3, 0.9, h));
}"""],
	# danger, burnt into the floor: the ground within goes dark, embers run out from its middle until they reach the rim, and then it falls.
	# k: how far they are; a1: what shape (0 round, 1 a fan of a2 radians either side, 2 a lane, 3 a ring as wide as a2); size: px either way
	"warn": ["blend_premul_alpha", """instance uniform vec2 size = vec2(100.0);
varying vec2 q;
void vertex() { q = VERTEX.xz * size; }
void fragment() {
	float d; float run; float turn_ = atan(q.y, q.x); vec2 o = q;
	if (a1 < 0.5) { d = size.x - 8.0 - length(q); run = length(q) / (size.x - 8.0); }
	else if (a1 < 1.5) { float r = length(q); d = min(size.x - 8.0 - r, r * sin(clamp(a2 - abs(turn_), -1.5, 1.5))); if (abs(turn_) > a2 + 1.5) d = -9.0; run = r / (size.x - 8.0); }
	else if (a1 < 2.5) { o.x += size.x - 8.0; d = min(min(o.x, (size.x - 8.0) * 2.0 - o.x), size.y - 8.0 - abs(q.y)); run = o.x / ((size.x - 8.0) * 2.0); }
	else { float r = length(q); d = a2 * 0.5 - abs(r - (size.x - 8.0 - a2 * 0.5)); run = 0.5; }
	if (d < -7.0) discard;
	float n = texture(noise, q / 260.0 + vec2(0.0, TIME * 0.03)).r; float n2 = texture(noise, q / 90.0 - vec2(TIME * 0.05, 0.0)).r; float in_ = smoothstep(-1.0, 1.5, d);
	float full = smoothstep(run - 0.05, run + 0.02, k * 1.05); float front = exp(-pow((run - k) * 11.0, 2.0)) * step(0.02, k);
	float vein = smoothstep(0.045, 0.0, abs(n - 0.5)) * 0.9 + smoothstep(0.03, 0.0, abs(n2 - 0.52)) * 0.4;
	float rim = exp(-pow(d - 2.0, 2.0) / 3.2) * (0.85 + 0.3 * n2) + exp(-max(d, 0.0) / 9.0) * 0.32 * in_ + exp(-max(-d, 0.0) / 3.0) * (1.0 - in_) * 0.35;
	float beat = 0.88 + 0.12 * sin(TIME * (9.0 + 16.0 * k));
	vec3 hot = mix(col.rgb, vec3(1.0, 0.72, 0.4), 0.45);
	vec3 shine = col.rgb * rim * (0.75 + 0.75 * k) * beat + in_ * (col.rgb * full * (0.1 + 0.16 * k + vein * (0.35 + 0.75 * k)) + hot * front * (0.12 + 0.5 * n + vein * 0.6));
	float dark = in_ * (0.2 + 0.24 * full); ALBEDO = shine * col.a; ALPHA = dark * col.a;
}"""],
	# a disc turning into itself. a1: which way
	"swirl": ["blend_mix", """varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	float r = length(p); if (r > 1.0) discard; float a = atan(p.y, p.x) + (1.0 - r) * 5.0 + TIME * 3.5;
	float n = textureLod(noise, vec2(a * 0.318, r * 0.7 + TIME * 0.25), 0.0).r; float n2 = textureLod(noise, vec2(a * 0.6366, r * 1.6 + TIME * 0.5), 0.0).r;
	float arm = smoothstep(0.4, 0.8, n * 0.6 + n2 * 0.5); float hole = 1.0 - smoothstep(0.12, 0.34, r); float edge = smoothstep(1.0, 0.7, r);
	float gate = smoothstep(0.0, 0.12, k) * smoothstep(1.0, 0.88, k);
	ALBEDO = mix(col.rgb * (0.5 + 2.2 * arm * n2) + vec3(1.0) * pow(arm, 4.0) * 0.4, vec3(0.0), hole); ALPHA = clamp((arm * 0.85 + 0.25) * edge + hole, 0.0, 1.0) * gate;
}"""],
}

## The same film for every grain of a cloud. INSTANCE_CUSTOM: x how it is turned, y how old it is
const GRAIN := """shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D film : filter_linear;
uniform float hot = 1.0;
varying vec4 told;
void vertex() {
	told = vec4(COLOR.rgb, COLOR.a); float s = sin(INSTANCE_CUSTOM.x); float c = cos(INSTANCE_CUSTOM.x); mat4 m = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	m = m * mat4(vec4(c, -s, 0.0, 0.0), vec4(s, c, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0)); float z = length(MODEL_MATRIX[0].xyz); VERTEX *= z; UV2 = vec2(INSTANCE_CUSTOM.y, 0.0); MODELVIEW_MATRIX = VIEW_MATRIX * m;
}
void fragment() {
	float AGE = mix(0.16 + 0.84 * UV2.x, UV2.x, hot); vec4 TONE = told; TONE.a *= mix(smoothstep(0.0, 0.22, UV2.x), 1.0, hot);      // smoke comes out of nowhere, not as a round dot
	float i_ = clamp(AGE, 0.0, 0.999) * 63.0; vec2 q = clamp(UV, 0.004, 0.996); float a_ = floor(i_); float b_ = min(a_ + 1.0, 63.0);
	vec4 c = mix(textureLod(film, (vec2(mod(a_, 8.0), floor(a_ / 8.0)) + q) / 8.0, 0.0), textureLod(film, (vec2(mod(b_, 8.0), floor(b_ / 8.0)) + q) / 8.0, 0.0), fract(i_));
	float h = c.r * hot; float soft_ = c.a * c.a * (1.4 - 0.4 * c.a); float cover = soft_ * TONE.a * mix(1.0, 0.62 - 0.3 * AGE, hot); vec3 t = TONE.rgb;
	float warm = smoothstep(0.1, 0.45, t.r - t.b); vec3 glow = pow(t, vec3(mix(1.5, 1.0, warm))) * h * h * 1.05 + mix(mix(t, vec3(1.0), 0.35), mix(t, vec3(1.0, 0.8, 0.45), 0.3), warm) * smoothstep(0.45, 1.0, h) * 0.75 + mix(mix(t, vec3(1.0), 0.75), vec3(1.0, 0.9, 0.7), warm) * smoothstep(0.88, 1.0, h) * 0.34;      // fire is yellow at its heart, everything else a paler kind of itself
	vec3 body = mix(t * 1.5, mix(t * 0.22, vec3(0.16, 0.145, 0.14), warm), hot) * (0.12 + 1.05 * c.g * c.g);
	ALBEDO = body * cover * mix(1.0, 1.0 - 0.75 * smoothstep(0.2, 0.8, h), hot) + glow * c.a * max(TONE.a, 0.55) * hot; ALPHA = cover * mix(1.0, 0.75, hot * smoothstep(0.3, 0.9, h));
}"""
const FILMS: Dictionary = {"fire": ["flame", 1.0], "breath": ["blast", 1.0], "smoke": ["smoke", 0.0]}
## Every picture a spell may be made of, for WeaponArt.fetch: read in the middle of a fight each held the game up for a twentieth of a second.
static func pictures() -> Array:
	return (["blast", "flame", "nova", "smoke", "splash", "wisp"].map(func(f: String) -> String: return "res://art/fx/film_%s.png" % f) + ["res://art/fx/real/slash_w_1.png", "res://art/fx/real/rune.png",
		"res://art/world/face_0.jpg", "res://art/world/face_14.jpg", "res://art/world/face_14_n.jpg"]).map(func(p: String) -> Array: return [p, 0.0])

static func film(what: String) -> Texture2D:
	return WeaponArt._load("res://art/fx/film_%s.png" % what)

static func _grain(kind: String) -> ShaderMaterial:
	if not _mats.has("grain " + kind):
		if not _shaders.has("grain"):
			_shaders["grain"] = Shader.new()
			_shaders["grain"].code = GRAIN
		var m := ShaderMaterial.new()
		m.shader = _shaders["grain"]
		m.set_shader_parameter("film", film(FILMS[kind][0]))
		m.set_shader_parameter("hot", FILMS[kind][1])
		_mats["grain " + kind] = m
	return _mats["grain " + kind]

static var _shaders: Dictionary = {}
## How loud what is being made just now may be. Whoever casts the same again and again, or is somebody else's hero, is heard more softly: the light, the smoke and the sparks of
## it grow faint, the thing itself (hammer, arrow, ball) stays. Set by whoever makes something (SkillRunner.loud, Projectile, SkillField), and given back afterwards.
static var voice: float = 1.0
static var theirs: bool = false        ## another player's
static func say(v: float, other: bool = false) -> Array:
	var was := [voice, theirs]
	voice = v
	theirs = other
	return was
static func unsay(was: Array) -> void:
	voice = was[0]
	theirs = was[1]

## Makes one piece as faint as that.
static func dim(n: GeometryInstance3D) -> void:
	if voice > 0.99: return
	if n.material_override is ShaderMaterial: n.set_instance_shader_parameter("voice", voice)
	if theirs: n.transparency = 0.55

static func _mat(kind: String, over: bool = true) -> ShaderMaterial:
	var key := kind if over else kind + " below"
	if not _mats.has(key):
		var what := kind.get_slice(":", 0)      # "film:splash": the same with another film
		if not _shaders.has(what):
			_shaders[what] = Shader.new()
			var code: Array = CODES.get(what, EliteFx.CODES.get(what))
			var end := "\nALPHA *= voice;" + (" ALBEDO *= voice;" if "premul" in code[0] else "") + " }"
			_shaders[what].code = HEAD % ((code[0] as String) + ("" if "cull" in code[0] else ", cull_disabled")) + (code[1] as String).strip_edges().trim_suffix("}") + end
		var m := ShaderMaterial.new()
		m.shader = _shaders[what]
		m.set_shader_parameter("noise", noise())
		if kind.begins_with("film"): m.set_shader_parameter("film", film(kind.substr(5) if ":" in kind else "blast"))
		m.render_priority = 0 if over else 1
		_mats[key] = m
	return _mats[key]

const SHAPES: Array[String] = ["ball", "tail", "rod", "chunk", "hoop", "crest", "ribbon", "lance", "funnel", "wing", "hood", "tube"]
static var _warm: bool = false
## Whatever is made at its first use stops the game right there: the first blow of all took a fifth of a second. So everything a fight will ask for is made
## and drawn once while the lobby opens, too small to be seen: each effect in both shapes meshes come in, over the fighters and on the floor.
func _warm_up() -> void:
	_warm = true
	var tiny := func(n: Node3D, _age: float) -> void: n.scale = Vector3.ONE * 0.0001
	var all: Array = []
	for kind in CODES.keys() + EliteFx.CODES.keys() + ["film:nova", "film:wisp", "film:splash", "film:flame"]: for m in ["disc", "wake"]: for over in [true, false]: all.append([mesh(m), _mat(kind, over), over])
	for m in SHAPES: all.append([mesh(m), _stuff(Color.WHITE, 0.0), true])
	all.append([mesh("rock"), _rock(), true])
	for lit in [true, false]: for id in ["shield", "hammer", "sword"]:
		var w := weapon(id as String, 1.0)
		gild(w, Color.WHITE, 2.4, lit)
		for n in w.get_children(): all.append([(n as MeshInstance3D).mesh, (n as MeshInstance3D).material_override, true])
		w.free()
	for glow in [0.0, 1.0]: for over in [true, false]: for m in ["rock", "spike", "star", "block"]: all.append([mesh(m), _stuff(Color.WHITE, glow), over])
	for m in ["rock", "spike"]: for over in [true, false]: all.append([mesh(m), BearFx.stone(), over])
	for c in [SkillsData.FIRE, SkillsData.FROST, SkillsData.THUNDER, SkillsData.ARCANE]: for m in [ChainFx.link(), ChainFx.blade()]: all.append([m, ChainFx.iron(c), true])
	all.append([ChainFx.blade(), ChainFx.wake(SkillsData.FIRE), true])
	for q in Auras.tree(): for over in [true, false]: all.append([q[0], q[1], over])
	for ch in "0123456789+-%!": all.append([_letter(ch)[0], _ink(Color.WHITE), true])
	for q in all: _put(q[0], q[1], Vector2.ZERO, 0.0, 0.3, tiny, Color.WHITE, q[2])
	for kind in ["spark", "smoke", "fire", "breath", "blood"]:
		var g := _cloud(kind)
		add_child(g)
		g.restart()
		_live.append([g, 0.0, 0.3, tiny])
	for e in _live: (e[0] as Node3D).position = _eye.global_position - _eye.global_basis.z * 60.0      # before his eyes, or it would not be drawn

static var _noise: ImageTexture
static func noise() -> ImageTexture:
	if _noise == null:
		var f := FastNoiseLite.new()
		f.frequency = 0.022
		f.fractal_octaves = 4
		var im := f.get_seamless_image(256, 256, false, false, 0.2)
		im.convert(Image.FORMAT_RGB8)
		im.generate_mipmaps()
		_noise = ImageTexture.create_from_image(im)
	return _noise

static var _soft: GradientTexture2D
static func soft() -> GradientTexture2D:
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(0.5, 0.0)
		_soft.width = 64
		_soft.height = 64
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		_soft.gradient = g
	return _soft

static func mesh(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var m: Mesh
	match kind:
		"disc":
			var p := PlaneMesh.new()
			p.size = Vector2(2, 2)
			m = p
		"tube":
			var c := CylinderMesh.new()
			c.top_radius = 1.0; c.bottom_radius = 1.0; c.height = 1.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 72; c.rings = 4
			m = c
		"rod":      # a tube along its length with enough rings to bend
			var c := CylinderMesh.new()
			c.top_radius = 1.0; c.bottom_radius = 1.0; c.height = 1.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 10; c.rings = 28
			m = c
		"ball":
			var s := SphereMesh.new()
			s.radius = 1.0; s.height = 2.0; s.radial_segments = 44; s.rings = 24
			m = s
		"rock", "chunk":
			m = _rough(18 if kind == "rock" else 7, 0.42)
		"spike":
			m = _spike()
		"crest":
			m = _crest()
		"wing":
			m = _wing()
		"wake":     # a cupped blade of force: over its top from the inside to the rim, and back under
			var pr := PackedVector2Array()
			for j in 7: pr.append(Vector2(0.38 + 0.62 * j / 6.0, 0.62 * pow(j / 6.0, 2.0)))
			for j in range(5, -1, -1): pr.append(pr[j] - Vector2(0, 0.2 * pow(sin(PI * j / 6.0), 0.8)))
			m = _turned(pr, 80, true)
		"lance":    # a long leaf of force, its point at UV.y 1
			m = _turned(PackedVector2Array([Vector2(0.02, -0.5), Vector2(0.28, -0.25), Vector2(0.62, 0.05), Vector2(0.95, 0.24), Vector2(1.0, 0.31), Vector2(0.62, 0.41), Vector2(0.0, 0.5)]), 20)
		"swell":
			m = _turned(PackedVector2Array([Vector2(0.74, 0), Vector2(0.82, 0.22), Vector2(0.89, 0.62), Vector2(0.94, 1.0), Vector2(0.98, 0.72), Vector2(1.0, 0)]), 80)
		"ribbon":
			m = _ribbon()
		"funnel":   # its foot at 0, its rim at 1
			m = _turned(PackedVector2Array([Vector2(0.17, 0), Vector2(0.2, 0.15), Vector2(0.28, 0.35), Vector2(0.42, 0.55), Vector2(0.62, 0.74), Vector2(0.86, 0.9), Vector2(1.0, 1.0)]), 40)
		"hoop":
			m = _turned(PackedVector2Array([Vector2(0.9, 0), Vector2(0.925, 0.85), Vector2(0.95, 1.0), Vector2(0.99, 1.0), Vector2(1.015, 0.85), Vector2(1.04, 0)]), 72)
		"block":
			m = BoxMesh.new()
		"star":
			var pts := PackedVector2Array()
			for i in 10: pts.append(Vector2.from_angle(i * TAU / 10.0) * (0.062 if i % 2 == 0 else 0.027))
			m = HazardBody._slab(pts, 0.022)
		"hood":
			m = _turned(PackedVector2Array([Vector2(0.42, 0), Vector2(0.4, 0.2), Vector2(0.34, 0.42), Vector2(0.42, 0.56), Vector2(0.26, 0.66), Vector2(0.3, 0.8), Vector2(0.2, 0.95), Vector2(0.0, 1.0)]), 16)
		"tail":     # a cone lying back along -x, one long
			var c := CylinderMesh.new()
			c.top_radius = 1.0; c.bottom_radius = 0.15; c.height = 1.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 12; c.rings = 1
			m = c
	_meshes[kind] = m
	return m

## A broken stone: a ball with its points pushed about and its faces flat.
static func _rough(seg: int, by: float) -> ArrayMesh:
	var s := SphereMesh.new()
	s.radius = 1.0; s.height = 2.0; s.radial_segments = seg; s.rings = maxi(seg / 2, 3)
	var a := s.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var f := FastNoiseLite.new()
	f.frequency = 0.9
	f.seed = seg
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
		var p := v[i]
		st.add_vertex(p * (1.0 + by * f.get_noise_3dv(p.snappedf(0.001) * 1.3)))
	st.generate_normals()
	return st.commit()

## Ice, bone or stone out of the floor: a crooked four-sided point, one tall, standing on its base.
static func _spike() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var f := FastNoiseLite.new()
	f.frequency = 0.55
	for i in 11:      # a horn: ridged, bent toward its point, dark where it leaves the floor
		var u := i / 10.0
		var bend := 0.3 * u * u
		for j in 10:
			var a := TAU * j / 9.0
			var w := 0.2 * pow(1.0 - u, 0.75) * (1.0 + 0.3 * f.get_noise_3d(cos(a) * 2.0, u * 9.0, sin(a) * 2.0) + 0.07 * sin(u * 42.0 + sin(a)))
			st.set_color(Color.WHITE * lerpf(0.22, 1.15, pow(u, 0.7)) * (0.86 + 0.3 * f.get_noise_3d(cos(a) * 4.0, u * 22.0, sin(a) * 4.0)))
			st.add_vertex(Vector3(cos(a) * w + bend, -0.1 + 1.1 * u, sin(a) * w))
	for i in 10:
		for j in 9:
			var q := i * 10 + j
			for v in [q, q + 1, q + 10, q + 1, q + 11, q + 10]: st.add_index(v)
	st.generate_normals()
	return st.commit()

## An arc of wall bowed toward +x, two wide and one high.
static func _crest() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pt := func(i: int, j: int) -> void:
		var u := i / 24.0
		var a := lerpf(-1.25, 1.25, u)
		st.set_uv(Vector2(u, 1.0 - j))
		st.set_normal(Vector3(cos(a), 0, sin(a)))
		st.add_vertex(Vector3(cos(a) * 0.8 - 0.55 - j * 0.12, j, sin(a) / sin(1.25)))
	for i in 24:
		for q in [[i, 0], [i, 1], [i + 1, 1], [i, 0], [i + 1, 1], [i + 1, 0]]: pt.call(q[0], q[1])
	return st.commit()

## A profile (how far out, how high) turned round the upright. fold: UV.x is how far out along it, else UV is (round, along).
static func _turned(pr: PackedVector2Array, seg: int, fold: bool = false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in seg + 1:
		var a := TAU * i / seg
		for j in pr.size():
			var u := j / (pr.size() - 1.0)
			st.set_uv(Vector2(1.0 - absf(u * 2.0 - 1.0), i / float(seg)) if fold else Vector2(i / float(seg), u))
			st.add_vertex(Vector3(cos(a) * pr[j].x, pr[j].y, sin(a) * pr[j].x))
	for i in seg:
		for j in pr.size() - 1:
			var q := i * pr.size() + j
			for v in [q, q + 1, q + pr.size(), q + 1, q + pr.size() + 1, q + pr.size()]: st.add_index(v)
	st.generate_normals()
	return st.commit()

## Three bands winding up a tube, one wide and one high.
## A raven's right wing, spread: from the shoulder up along the arm, and back over the tips of its feathers.
static func _wing() -> ArrayMesh:
	var rim := PackedVector2Array([Vector2(0, 0), Vector2(0.14, 0.34), Vector2(0.4, 0.66), Vector2(0.78, 0.86), Vector2(1.22, 0.9), Vector2(1.0, 0.7), Vector2(1.27, 0.58), Vector2(0.99, 0.5), Vector2(1.2, 0.28), Vector2(0.92, 0.3), Vector2(1.05, 0.02), Vector2(0.78, 0.12), Vector2(0.82, -0.18),
		Vector2(0.6, -0.02), Vector2(0.56, -0.34), Vector2(0.4, -0.12), Vector2(0.32, -0.42), Vector2(0.2, -0.16), Vector2(0.1, -0.36)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, 1))
	for i in Geometry2D.triangulate_polygon(rim): st.add_vertex(Vector3(rim[i].x, rim[i].y, -0.12 * rim[i].x * rim[i].x))      # a little hollow
	return st.commit()

static func _ribbon() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 3:
		for i in 48:
			for q in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				var u: float = (i + q[0]) / 48.0
				var a := TAU * (b / 3.0 + u * 1.1)
				var out := 0.75 + 0.5 * u
				st.set_uv(Vector2(u, q[1]))
				st.set_normal(Vector3(cos(a), 0, sin(a)))
				st.add_vertex(Vector3(cos(a) * out, u - 0.5 + (q[1] - 0.5) * 0.10 * (1.0 - 0.6 * u), sin(a) * out))
	return st.commit()

static func _stuff(col: Color, glow: float, rough: float = 0.8, metal: float = 0.0) -> StandardMaterial3D:
	var key := "s%s%.1f%.1f%.1f" % [col.to_html(), glow, rough, metal]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		m.metallic = metal
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true   # white where a shape has none
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = glow
		_mats[key] = m
	return _mats[key]

## One piece: a mesh with a shader (kind) or a plain material, at p `up` px high, living `life` s; step(node, k 0-1) moves it.
func _put(m: Mesh, mat: Material, p: Vector2, up: float, life: float, step: Callable, col: Color = Color.WHITE, over: bool = true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.layers = OVER if over else 1
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = Stage.at(p, up)
	if mat is ShaderMaterial:
		n.set_instance_shader_parameter("col", col)
	dim(n)
	add_child(n)
	step.call(n, 0.0)
	_live.append([n, 0.0, maxf(life, 0.02), step])
	return n

static func _k(n: MeshInstance3D, k: float) -> void:
	n.set_instance_shader_parameter("k", k)

## px along the floor -> the 3D size that covers them (deep: up the screen).
static func flat(r: float) -> Vector3:
	return Vector3(r * U, 1.0, r * U / sin(Stage.PITCH))

static func high(px: float) -> float:
	return px * U / cos(Stage.PITCH)

static func turn(d: Vector2) -> float:
	return -atan2(d.y / sin(Stage.PITCH), d.x)

# --- the pieces ----------------------------------------------------------------------------------------------------
## A blade swept round p. side: which way it goes; lean: how far its plane is tipped (radians); mid: where along it the middle lies.
func slash(p: Vector2, d: Vector2, r: float, arc_deg: float, col: Color, dur: float, side: float = 1.0, lean: float = 0.0, up: float = 30.0, mid: float = 0.0) -> void:
	var wide := deg_to_rad(minf(arc_deg * 1.15, 359.0))
	var bits := [r > 60.0]
	var n := _put(mesh("wake"), _mat("slash"), p, up, dur * 1.6, func(m: MeshInstance3D, k: float) -> void:
		_k(m, k)
		if bits[0] and k > 0.1:   # its rim throws sparks ahead of it
			bits[0] = false
			var at := d.rotated(side * wide * 0.12)
			sparks(p + at * r * 0.92, up + 12.0, 7, 60.0, col.lightened(0.35), at.orthogonal() * side, 0.28), col)
	n.set_instance_shader_parameter("a1", wide)
	n.set_instance_shader_parameter("a2", side)
	n.basis = Basis.from_scale(flat(r) * Vector3(1, minf(r, 90.0) * U * (1.0 if r < 110.0 else 0.6), 1)) * Basis(Vector3.UP, turn(d)) * Basis(Vector3.RIGHT, lean if r < 110.0 else lean * 0.4)      # a long arm swings flatter: stood up, its end would be a wall * Basis(Vector3.UP, mid)

func ring(p: Vector2, r: float, col: Color, dur: float) -> void:
	if _live.size() - _words > MOST: return
	var n := _put(mesh("disc"), _mat("ring", false), p, 1.2, dur * 1.5, _k, col, false)
	n.scale = flat(r * 1.06)
	if r >= 34.0: _nova(p, 2.0, r, col, dur * 1.7, false)

## Gas thrown outward over the floor (film "nova", seen from above), and once more a little higher, so that it has a body.
func _nova(p: Vector2, up: float, r: float, col: Color, sec: float, over: bool, hot: float = 0.8) -> void:
	if hot > 0.0 and col.s < 0.4: col = Color.from_hsv(col.h if col.s > 0.03 else 0.58, maxf(col.s * 1.3, 0.38), col.v * 0.36, col.a)      # white gas is seen through as well
	var n := _put(mesh("disc"), _mat("film:nova", over), p, up, sec, _k, Color(col.r, col.g, col.b, col.a * (0.3 if hot > 0.0 else 0.62)), over)      # light, not paint: the floor is seen through it
	n.scale = flat(r * 1.14)
	n.rotation.y = randf() * TAU if absf(sin(Stage.PITCH) - 1.0) < 0.01 else PI * float(randi() % 2)
	n.set_instance_shader_parameter("a1", hot)

func cracks(p: Vector2, r: float, col: Color, sec: float = 2.4) -> void:
	if _live.size() - _words > MOST: return
	var n := _put(mesh("disc"), _mat("crack", false), p, 0.6, sec, _k, col, false)
	n.set_instance_shader_parameter("a1", randf() * 60.0)
	n.scale = flat(r)
	n.rotation.y = randf() * TAU

func wall(p: Vector2, r: float, h: float, col: Color, dur: float, thick: float = 1.0) -> void:
	if _live.size() - _words > MOST: return
	var dust := col.s < 0.42 and col.v < 0.75
	if dust:      # what the shock tears off the floor: clouds of it, all round
		smoke(p, 6.0, int(9 * thick) + 5, r, Color(col.r, col.g, col.b, 0.34 * thick), dur * 1.5)
		_nova(p, h * 0.25, r * 0.97, Color(col.r, col.g, col.b, 0.5 * thick), dur * 1.5, true, 0.0)
		return
	_nova(p, h * 0.3, r * 0.98, Color(col.r, col.g, col.b, 0.5 * minf(thick, 1.0)), dur * 1.4, true, 0.5)      # (he stands in it: he shall be seen)
	smoke(p, h * 0.3, 7, r * 0.9, Color(col.r * 0.4, col.g * 0.4, col.b * 0.4, 0.22 * thick), dur * 1.6)
	sparks(p, h * 0.4, int(8 + r * 0.05), r * 1.1, col.lightened(0.25), Vector2.ZERO, dur)

## From a to b (px, with heights): a ray, or lightning when jag > 0 (px it strays).
func bolt(a: Vector2, ha: float, b: Vector2, hb: float, w: float, col: Color, dur: float) -> void:
	beam(a, ha, b, hb, w, col, dur, 46.0)
	for i in 2:
		beam(a + Vector2(randf_range(-30, 30), 0), ha, b + Vector2(randf_range(-26, 26), randf_range(-14, 14)), hb, w * 0.35, col, dur * 0.8, 95.0)
	star(b, hb, w * 4.5, col, 0.18)

func beam(a: Vector2, ha: float, b: Vector2, hb: float, w: float, col: Color, dur: float, jag: float = 0.0, ray := false) -> void:
	var from := Stage.at(a, ha)
	var to := Stage.at(b, hb)
	var l := from.distance_to(to)
	if l < 0.02: return
	if jag > 0.0: col = col.lerp(Color(0.62, 0.82, 1.0), 0.55)
	for halo in ([0.55, 2.3] if jag > 0.0 else [1.0]):   # lightning: the hot thread, and the air burning round it
		var n := _put(mesh("rod"), _mat("beam"), a, ha, dur, func(m: MeshInstance3D, k: float) -> void:
			_k(m, floorf(k * 6.0) / 6.0 if jag > 0.0 else k), col)
		n.set_instance_shader_parameter("a1", (0.2 if ray else 0.0) if jag <= 0.0 else (1.0 if halo < 1.0 else 0.6))
		n.set_instance_shader_parameter("a2", jag / maxf(w * halo, 1.0) * 2.0)
		span(n, a, ha, b, hb, w * halo)

## Lays a tube (one long, along its y) from a to b, w px thick.
static func span(n: MeshInstance3D, a: Vector2, ha: float, b: Vector2, hb: float, w: float) -> void:
	var from := Stage.at(a, ha)
	var to := Stage.at(b, hb)
	var l := maxf(from.distance_to(to), 0.01)
	var y := (to - from) / l
	var x := y.cross(Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	n.transform = Transform3D(Basis(x * w * U * 0.5, y * l, x.cross(y) * w * U * 0.5), (from + to) * 0.5)

## A point driven forward: a leaf of force runs out along d with a band of air wound round it, and closes behind.
func thrust(p: Vector2, d: Vector2, l: float, w: float, col: Color, dur: float, up: float = 12.0) -> void:
	var from := Stage.at(p, up)
	var y := from.direction_to(Stage.at(p + d * l, up))
	var x := y.cross(Vector3.UP).normalized()
	var all := from.distance_to(Stage.at(p + d * l, up))
	for kind in ["lance", "ribbon"]:
		_put(mesh(kind), _mat(kind), p, up, dur * 1.3, func(m: MeshInstance3D, k: float) -> void:
			_k(m, k)
			var head := all * (1.0 - pow(1.0 - minf(k * 2.4, 1.0), 2.0))
			var back := all * 0.75 * smoothstep(0.2, 1.0, k)
			var long := maxf(head - back, 0.01)
			var thin := w * U * (0.26 if kind == "lance" else 0.42) * (1.0 - k * 0.4)
			m.basis = Basis(x * thin, y * long, x.cross(y) * thin) * Basis(Vector3.UP, k * 9.0)
			m.position = from + y * (head + back) * 0.5, col)
	sparks(p + d * l * 0.9, up, 9, 60.0, col, d, 0.28)

## A glowing ball that swells and goes out.
func flash(p: Vector2, up: float, r: float, col: Color, dur: float) -> void:
	_put(mesh("ball"), _mat("ball"), p, up, dur, func(m: MeshInstance3D, k: float) -> void:
		_k(m, k)
		m.scale = Vector3.ONE * r * U * (0.45 + 0.75 * (1.0 - pow(1.0 - k, 3.0))), col).set_instance_shader_parameter("a1", 1.0)

## One film of gas, facing the eye: r px from its middle to its edge.
func _billow(kind: String, p: Vector2, up: float, r: float, col: Color, sec: float, hot: float = 1.0, turned: float = 0.0, late: float = 0.0) -> void:
	var eye := stage.cam.global_basis if stage.cam.is_inside_tree() else Basis.from_euler(Vector3(-Stage.PITCH, 0, 0))
	var way := 1.0 if randf() < 0.5 else -1.0
	var n := _put(_sheet(), _mat(kind), p, up, sec, func(m: MeshInstance3D, k: float) -> void:
		var q := clampf((k - late) / (1.0 - late), 0.0, 1.0)
		m.visible = k >= late
		_k(m, q)
		m.position = Stage.at(p, up + r * 0.3 * q), col)
	n.basis = eye * Basis(Vector3(0, 0, 1), turned) * Basis.from_scale(Vector3(way * r * U * 2.0, r * U * 2.0, 1.0))
	n.set_instance_shader_parameter("a1", hot)

## A shaft of light on p, w px wide and h px high.
func column(p: Vector2, w: float, h: float, col: Color, sec: float) -> void:
	var n := _put(_sheet(), _mat("column", false), p + Vector2(0, -8), h * 0.5 - 16.0, sec, _k, col, false)      # behind whoever stands in it
	n.scale = Vector3(w * U, high(h), 1.0)

## Threads of light that wind out of one place: what is neither fire nor smoke.
func wisp(p: Vector2, up: float, r: float, col: Color, sec: float) -> void:
	_billow("film:wisp", p, up, r, Color(col.r, col.g, col.b, 0.9), sec, 1.0, randf() * TAU)

## A spell leaves his hand: a point of light there, its element curling round it, and a breath of it over the floor. much: 1 a small one, 2 a great one.
func cast(p: Vector2, d: Vector2, up: float, col: Color, el: String, much: float = 1.0) -> void:
	if _live.size() - _words > MOST: return
	var at := p + d * 26.0
	star(at, up, 34.0 * much, col, 0.16)
	if el == "fire": _billow("film:flame", at, up, 24.0 * much, Color(col, 0.8), 0.32)
	elif el == "frost" and col.b > col.r: smoke(at, up, 3, 26.0 * much, Color(0.8, 0.93, 1.0, 0.3), 0.5)
	else: wisp(at, up, 40.0 * much, col, 0.42)
	sparks(at, up, int(5 * much), 60.0 * much, col.lightened(0.3), d, 0.3)
	stage.spark(p, col, 190.0 * much, 1.6 * much, 0.28)
	if much > 1.5: _nova(p, 2.0, 92.0, Color(col, 0.6), 0.6, false)

## Somebody was here a moment ago: shadow torn off, left behind along the way from a to b.
func wake(a: Vector2, b: Vector2, col: Color) -> void:
	for i in 5:
		var p := a.lerp(b, i / 5.0)
		smoke(p, 26.0, 3, 34.0, Color(0.05, 0.03, 0.06, 0.6), 0.55 + 0.07 * i)
		wisp(p, 40.0, 40.0, col, 0.3 + 0.07 * i)
	smoke(a, 6.0, 7, 60.0, Color(0.5, 0.45, 0.4, 0.4), 0.7)

## Someone goes from a to b too quickly to be seen: the air he tore, thick where he left and gone a moment later, and the dust he kicked up.
func dart(a: Vector2, b: Vector2, col: Color) -> void:
	var l := a.distance_to(b)
	if l < 12.0: return
	var d := (b - a) / l
	for i in 3:      # not one line: three torn strips, each at its own height
		var off := d.orthogonal() * (i - 1) * 9.0
		thrust(a + off, d, l, 30.0 - 6.0 * absi(i - 1), Color(col.lightened(0.25 * (1 - absi(i - 1))), 0.5), 0.13 + 0.03 * i, 26.0 + 17.0 * i)
	smoke(a, 4.0, 4, 30.0, Color(0.5, 0.46, 0.4, 0.34), 0.5)

## Where a blow lands.
func star(p: Vector2, up: float, r: float, col: Color, sec: float) -> void:
	if _live.size() - _words > MOST: return
	var n := _put(_sheet(), _mat("star"), p, up, sec, _k, col)
	n.basis = (stage.cam.global_basis if stage.cam.is_inside_tree() else Basis.from_euler(Vector3(-Stage.PITCH, 0, 0))) * Basis.from_scale(Vector3(r * U * 2.0, r * U * 2.0, 1.0))
	n.set_instance_shader_parameter("a1", randf())

static func _sheet() -> Mesh:
	if not _meshes.has("sheet"): _meshes["sheet"] = QuadMesh.new()
	return _meshes["sheet"]

## Something goes up in fire: a ball of it that rolls and turns to smoke, embers thrown high, the floor scorched and still glowing.
func explode(p: Vector2, r: float, col: Color, much: float = 1.0) -> void:
	if _live.size() - _words > MOST: return
	flash(p, 20.0, r * 0.34, col.lerp(Color.WHITE, 0.25), 0.08)
	_billow("film", p + Vector2(0, -r * 0.12), 20.0 + r * 0.18, r * 1.15, Color(col.r, col.g, col.b, 0.85), 0.62 + r * 0.0012, 1.0, randf_range(-0.5, 0.5))
	if voice > 0.7: _billow("film", p, 16.0 + r * 0.3, r * 0.85, Color(col.r, col.g, col.b, 1.0), 0.5 + r * 0.001, 1.0, randf() * TAU, 0.05)
	for i in (4 if r > 60.0 else 1) if voice > 0.7 else 0:
		var a := TAU * i / 4.0 + randf()
		_billow("film", p + Vector2(cos(a), sin(a) * 0.7) * r * 0.5, 14.0, r * randf_range(0.5, 0.75), Color(col.r, col.g, col.b, 0.9), 0.62, 1.0, randf() * TAU, randf_range(0.04, 0.2))
	for i in 3 if r > 60.0 and voice > 0.7 else 0: _billow("film:flame", p + Vector2(r * (i - 1) * 0.42, r * 0.1), 20.0, r * 0.5, Color(col.r, col.g, col.b, 0.9), 0.7 + 0.1 * i, 1.0, 0.0, 0.1 + 0.08 * i)      # and burns on for a moment
	sparks(p, 16.0, int((14 + r * 0.12) * much), r * 1.5, col.lerp(Color(1.0, 0.85, 0.6), 0.4), Vector2.ZERO, 0.65)
	cracks(p, r * 0.95, col, 2.6)
	stage.spark(p, col, r * 3.2, clampf(r / 24.0, 2.5, 8.0), 0.5)

var _warns: Dictionary = {}       ## [whose, which of his] -> [its mesh, the picture it was last asked for in]
## Danger drawn on the floor, for as long as somebody asks for it with every picture. shape: 0 round (a: px), 1 a fan (a: px, b: radians to either side of d),
## 2 a lane from p along d (a: px long, b: px wide), 3 a ring (a: px, b: how broad). k: 0-1, how near it is.
func warn(whose: Object, which: int, shape: int, p: Vector2, d: Vector2, a: float, b: float, k: float, col: Color) -> void:
	var key := [whose.get_instance_id(), which]
	if not _warns.has(key):
		var m := MeshInstance3D.new()
		m.mesh = mesh("disc")
		m.material_override = _mat("warn", false)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_warns[key] = [m, 0]
	var n: MeshInstance3D = _warns[key][0]
	_warns[key][1] = Engine.get_process_frames()
	var size := Vector2(a + 8.0, a + 8.0) if shape != 2 else Vector2(a * 0.5 + 8.0, b * 0.5 + 8.0)
	n.visible = true
	n.basis = Basis.from_scale(Vector3(1.0, 1.0, 1.0 / sin(Stage.PITCH))) * Basis(Vector3.UP, -d.angle()) * Basis.from_scale(Vector3(size.x * U, 1.0, size.y * U))
	n.position = Stage.at(p + (d * a * 0.5 if shape == 2 else Vector2.ZERO), 0.9 + 0.01 * (which % 40))
	n.set_instance_shader_parameter("size", size)
	n.set_instance_shader_parameter("a1", float(shape))
	n.set_instance_shader_parameter("a2", b)
	n.set_instance_shader_parameter("col", col)
	_k(n, k)

## Points thrust up out of the floor and sinking again, n of them within r.
func spikes(p: Vector2, r: float, n: int, h: float, col: Color, glow: float, sec: float = 0.8) -> void:
	for i in n:
		var off := Vector2.from_angle(TAU * i / n + randf() * 0.8) * r * sqrt(randf_range(0.05, 1.0)) * Vector2(1, 0.8)
		var tall := high(h * randf_range(0.6, 1.15))
		var late := randf() * 0.12
		var m := _put(mesh("spike"), _stuff(col, glow, 0.35), p + off, 0.0, sec, func(q: MeshInstance3D, k: float) -> void:
			var g := clampf((k - late) * 9.0, 0.0, 1.0) * (1.0 - smoothstep(0.65, 1.0, k))
			q.scale = Vector3(tall * 0.3, maxf(tall * g, 0.001), tall * 0.3))
		m.rotation = Vector3(randf_range(-0.35, 0.35), randf() * TAU, randf_range(-0.35, 0.35))

## Stones thrown up that fall again and roll to a stop.
func rubble(p: Vector2, n: int, r: float, size: float = 5.0, col: Color = Color(0.32, 0.28, 0.25), glow: float = 0.0) -> void:
	if _live.size() - _words > MOST: n = n / 3
	for i in n:
		var a := randf() * TAU
		var far := r * randf_range(0.35, 1.1)
		var peak := randf_range(35.0, 110.0) * clampf(r / 90.0, 0.6, 1.6)
		var s := size * randf_range(0.4, 1.2) * U
		var spin := Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		_put(mesh("chunk"), _stuff(col, glow), p, 0.0, randf_range(0.8, 1.25), func(m: MeshInstance3D, k: float) -> void:
			var u := minf(k / 0.62, 1.0)
			var up := 4.0 * peak * u * (1.0 - u) if k < 0.62 else 7.0 * absf(sin((k - 0.62) * 16.0)) * (1.0 - k)
			m.position = Stage.at(p + Vector2.from_angle(a) * far * (1.0 - pow(1.0 - minf(k * 1.25, 1.0), 1.6)) * Vector2(1, 0.8), up + 2.0)
			m.rotation = spin * minf(k, 0.75)
			m.scale = Vector3.ONE * s * (1.0 - smoothstep(0.85, 1.0, k)))

## Bright bits flying out of a hit. d: which way most of them go (zero: all ways).
func sparks(p: Vector2, up: float, n: int, r: float, col: Color, d: Vector2 = Vector2.ZERO, sec: float = 0.45) -> void:
	_emit("spark", p, up, n, r, col, d, sec)

func smoke(p: Vector2, up: float, n: int, r: float, col: Color, sec: float = 1.0) -> void:
	_emit("smoke", p, up, maxi(n * 2 / 3, 2), r, Color(col.r, col.g, col.b, minf(col.a * 0.85, 0.42)), Vector2.ZERO, sec * 1.3)

const READY: Dictionary = {"blood": 14, "spark": 16, "smoke": 10, "fire": 6}
const SPLATS := 40
var _splats: Array = []           ## [node, age]: the oldest makes room for the newest
var _next_splat: int = 0

## Blood thrown out of a wound: wet drops that fly along d (zero: all ways) and fall, and the blot they leave.
func blood(p: Vector2, up: float, d: Vector2, n: int, wide: float) -> void:
	_emit("blood", p, up, n, 95.0, Color(0.2, 0.004, 0.008), d if wide < 3.0 else Vector2.ZERO, 0.5)
	if _live.size() - _words < MOST: _billow("film:splash", p + (d * 16.0 if wide < 3.0 else Vector2.ZERO), up, 26.0 + n * 2.4, Color(0.3, 0.008, 0.014, 0.95), 0.42, 0.0, d.angle() * 0.3 if wide < 3.0 else randf() * TAU)
	var big := clampf(15.0 + n * 2.2, 22.0, 60.0) * randf_range(0.8, 1.2)
	_next_splat = (_next_splat + 1) % SPLATS
	var m: MeshInstance3D = _splats[_next_splat][0]
	_splats[_next_splat][1] = 0.0
	m.visible = true
	m.position = Stage.at(p + (d * randf_range(20.0, 60.0) if wide < 3.0 else Vector2(randf_range(-8, 8), randf_range(-6, 6))), 0.35 + 0.01 * (_next_splat % 20))
	m.rotation.y = randf() * TAU
	m.scale = flat(big) * Vector3(1, 1, 0.75)
	m.set_instance_shader_parameter("col", Color(0.36, 0.008, 0.015))
	m.set_instance_shader_parameter("a1", randf() * 9.0)
	_k(m, 0.0)

func fire(p: Vector2, up: float, n: int, r: float, col: Color, sec: float = 0.7) -> void:
	_emit("fire", p, up, maxi(n * 2 / 3, 3), r, col, Vector2.ZERO, sec * 1.25)      # (each lick is drawn whole now: fewer say more)

## A cloud of particles from a pool, so a crowded fight makes no new ones.
func _emit(kind: String, p: Vector2, up: float, n: int, r: float, col: Color, d: Vector2, sec: float) -> void:
	if voice < 0.99:
		if voice < 0.65 and kind != "blood" and randf() > voice * 1.45: return
		n = ceili(n * voice)
		col.a *= lerpf(0.5, 1.0, voice)
	if not _pools.has(kind): _pools[kind] = []
	var pool: Array = _pools[kind]
	var g: GPUParticles3D = null
	for q in pool:
		if (q.get_meta("till") as int) < Time.get_ticks_msec():
			g = q
			break
	if g == null:
		if pool.size() >= 22:
			return
		g = _cloud(kind)
		add_child(g)
		pool.append(g)
	var pm: ParticleProcessMaterial = g.process_material
	var v := r * U / maxf(sec, 0.1)
	pm.color = col
	pm.direction = Vector3(d.x, 0.5 if d != Vector2.ZERO else 1.0, d.y / sin(Stage.PITCH)).normalized() if d != Vector2.ZERO else Vector3.UP
	pm.spread = 38.0 if d != Vector2.ZERO else (90.0 if kind == "spark" else 70.0)
	if kind == "smoke": pm.spread = 88.0
	if kind == "breath":
		pm.spread = 19.0
		pm.direction = Vector3(d.x, 0.06, d.y / sin(Stage.PITCH)).normalized()
	match kind:
		"blood": pm.initial_velocity_min = v * 0.5; pm.initial_velocity_max = v * 1.9; pm.spread = 34.0 if d != Vector2.ZERO else 65.0
		"breath": pm.initial_velocity_min = v * 0.9; pm.initial_velocity_max = v * 2.3; pm.emission_sphere_radius = 0.1; pm.scale_min = r * U * 0.09; pm.scale_max = r * U * 0.24
		"spark": pm.initial_velocity_min = v * 0.7; pm.initial_velocity_max = v * 2.4
		"smoke": pm.initial_velocity_min = v * 0.3; pm.initial_velocity_max = v * 0.9; pm.emission_ring_radius = r * U * 0.85; pm.emission_ring_inner_radius = r * U * 0.4; pm.scale_min = r * U * 0.4; pm.scale_max = r * U * 0.95      # it rolls outward along the floor: whoever stands in the middle is seen
		"fire": pm.initial_velocity_min = v * 0.1; pm.initial_velocity_max = v * 0.6; pm.emission_sphere_radius = r * U * 0.5; pm.scale_min = r * U * 0.6; pm.scale_max = r * U * 1.35
	g.position = Stage.at(p, up)
	g.amount_ratio = clampf(n / float(g.amount), 0.05, 1.0)
	g.lifetime = sec
	g.set_meta("till", Time.get_ticks_msec() + int(sec * 1100.0) + 60)
	g.restart()

static var _dusts: Dictionary = {}      ## kind -> [what each grain is, how it fades]: made once, for all clouds of that kind
func _cloud(kind: String) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = 32
	g.one_shot = true
	g.explosiveness = 0.95 if kind != "fire" and kind != "breath" else 0.7
	g.layers = OVER
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_aabb = AABB(Vector3(-6, -3, -6), Vector3(12, 9, 12))
	g.local_coords = false
	var pm := ParticleProcessMaterial.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = soft()
	var quad := QuadMesh.new()
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	pm.color_ramp = ft
	if kind == "spark":
		quad.size = Vector2(0.022, 0.12)
		g.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(1.25, 1.25, 1.25)
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.1
		pm.gravity = Vector3(0, -7.0, 0)
		pm.damping_min = 1.0
		pm.damping_max = 3.0
		pm.scale_min = 0.5
		pm.scale_max = 1.3
	else:
		quad.size = Vector2(1, 1)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.angle_max = 360.0
		pm.gravity = Vector3(0, 0.7 if kind == "smoke" else 1.2, 0)
		if kind == "smoke":
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
			pm.emission_ring_axis = Vector3.UP
			pm.emission_ring_height = 0.05
		if kind == "fire":       # it burns upward
			pm.angle_min = -24.0
			pm.angle_max = 24.0
		pm.damping_min = 0.6
		pm.damping_max = 1.4
		m.albedo_texture = _puff()
		if FILMS.has(kind): fade.set_color(1, Color.WHITE)      # the film knows how it ends
	if kind != "blood": quad.material = m if not FILMS.has(kind) else _grain(kind)      # (blood has its own: this one would be compiled and thrown away each time)
	if _dusts.has(kind):
		quad = _dusts[kind][0]
		pm.color_ramp = _dusts[kind][1]
	g.draw_pass_1 = quad
	if kind == "blood":      # drops with a body, drawn out along their way
		if not _meshes.has("drop"):      # one for all of them: each with its own took a hundredth of a second to make
			var drop := SphereMesh.new()
			drop.radius = 0.012
			drop.height = 0.075
			drop.radial_segments = 8
			drop.rings = 5
			var wet := StandardMaterial3D.new()
			wet.vertex_color_use_as_albedo = true
			wet.roughness = 0.35
			wet.metallic_specular = 0.4
			drop.material = wet
			_meshes["drop"] = drop
		g.draw_pass_1 = _meshes["drop"]
		g.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
		var hold := Gradient.new()
		hold.set_color(0, Color.WHITE)
		hold.set_color(1, Color.WHITE)
		ft.gradient = hold
		pm.angle_max = 0.0
		pm.gravity = Vector3(0, -9.5, 0)
		pm.damping_min = 0.0
		pm.damping_max = 0.6
		pm.emission_sphere_radius = 0.08
		pm.scale_min = 0.35
		pm.scale_max = 1.5
	elif not _dusts.has(kind): _dusts[kind] = [quad, ft]
	g.process_material = pm
	return g

static var _puffs: ImageTexture
## A soft torn cloud.
static func _puff() -> ImageTexture:
	if _puffs == null:
		var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		var nz := noise().get_image()
		for y in 64:
			for x in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
				var v := nz.get_pixel(x * 2, y * 2).r
				im.set_pixel(x, y, Color(0.6 + 0.5 * v, 0.6 + 0.5 * v, 0.6 + 0.5 * v, clampf((1.0 - d) * 1.5 * smoothstep(0.25, 0.7, v + (1.0 - d) * 0.35), 0.0, 1.0)))
		im.generate_mipmaps()
		_puffs = ImageTexture.create_from_image(im)
	return _puffs

## A 3D thing that goes where a 2D one goes. up: px above the floor, a number or func(node2d). move: func(node3d, node2d, delta).
func ride(who: Node2D, thing: Node3D, up: Variant, move: Variant = null) -> Node3D:
	for m in thing.find_children("*", "GeometryInstance3D", true, false) + ([thing] if thing is GeometryInstance3D else []):
		(m as GeometryInstance3D).layers = OVER
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dim(m)
	add_child(thing)
	thing.visible = false      # until it has been put where it belongs
	_follow.append([who, thing, up, move, true, voice, theirs])
	thing.position = Stage.at(who.global_position, up.call(who) if up is Callable else up)
	return thing

# --- whole blows ---------------------------------------------------------------------------------------------------
static var _letters: Dictionary = {}   ## a letter -> [its solid mesh, how wide it is]
static var _face: Font
static var _figures: SystemFont        ## for numbers: Cinzel's 8 crosses itself and cannot be made solid (test_menus)
static var _inks: Dictionary = {}      ## a colour -> [face, edge]
var _words: int = 0
var _blank: Array[MeshInstance3D] = []      ## numbers that are gone, to be written anew: making them cost a millisecond each, and a blow can bring twenty

## number: with its K and M in the same hand as its figures.
## The face numbers in the air are cut from.
static func figures() -> Font:
	if _figures == null:
		_figures = SystemFont.new()
		_figures.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman", "serif"])
		_figures.font_weight = 800
	return _figures

static func _letter(ch: String, number: bool = false) -> Array:
	var key := ch + ("#" if number else "")
	if not _letters.has(key):
		if _face == null: _face = UiTheme.display()
		var face: Font = figures() if number or ch in "0123456789" else _face
		var m := TextMesh.new()
		m.text = ch
		m.font = face
		m.font_size = 48
		m.pixel_size = 1.0 / 48.0      # one unit is the font's own size
		m.depth = 0.34
		m.curve_step = 1.5
		_letters[key] = [m, face.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x / 48.0]
	return _letters[key]

static func _ink(c: Color) -> StandardMaterial3D:
	var key := c.to_html(false)
	if not _inks.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(c.r * 0.86, c.g * 0.8, c.b * 0.76)   # its sides fall into shade, its face stays bright
		m.roughness = 0.3
		m.metallic = 0.25
		m.metallic_specular = 0.8
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.22
		var edge := StandardMaterial3D.new()     # a dark rim: it must be read on any floor
		edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		edge.albedo_color = Color(0.03, 0.02, 0.02)
		edge.cull_mode = BaseMaterial3D.CULL_FRONT
		edge.grow = true
		edge.grow_amount = 0.075
		m.next_pass = edge
		_inks[key] = m
	return _inks[key]

## An empty bearer of letters, and s written on one.
func _bearer() -> MeshInstance3D:
	var hub: MeshInstance3D = _blank.pop_back() if not _blank.is_empty() else MeshInstance3D.new()      # no mesh of its own: it carries the letters
	if hub.get_parent() == null: add_child(hub)
	hub.visible = true
	_words += 1
	return hub

func _write(hub: MeshInstance3D, s: String, c: Color) -> void:
	var number := s != "" and s[0] in "0123456789"
	var x := 0.0
	for ch in s: x -= (_letter(ch, number)[1] as float) * 0.5
	var used := 0
	for ch in s:
		var l := _letter(ch, number)
		if ch != " ":
			if used == hub.get_child_count():
				var made := MeshInstance3D.new()
				made.layers = OVER
				made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				hub.add_child(made)
			var n: MeshInstance3D = hub.get_child(used)
			n.mesh = l[0]
			n.material_override = _ink(c)
			n.position.x = x + (l[1] as float) * 0.5
			n.visible = true
			used += 1
		x += l[1] as float
	for i in range(used, hub.get_child_count()): (hub.get_child(i) as Node3D).visible = false

## A word in solid letters: thrown up, turning to face us. big: it slams in and hangs.
func word(p: Vector2, s: String, c: Color, big: bool = false) -> void:
	if _words > (70 if big else 45):
		return
	var hub := _bearer()
	_write(hub, s, c)
	var size := (26.0 if big else 19.0) * U * (1.0 + (Looks.text - 1.0) * 0.7)
	var side := randf_range(-1.0, 1.0)
	var eye := stage.cam.global_basis
	var step := func(m: MeshInstance3D, k: float) -> void:
		var pop := 1.0 + 1.1 * pow(maxf(1.0 - k * 7.0, 0.0), 2.0) if big else minf(k * 9.0, 1.0) * (1.0 + 0.35 * sin(minf(k * 5.0, 1.0) * PI))
		var gone := smoothstep(0.78, 1.0, k)
		var at := p + Vector2(side * 26.0 * k, -(44.0 * sin(minf(k * 1.25, 1.0) * PI * 0.62) if not big else 26.0 * (1.0 - pow(1.0 - k, 3.0))))
		m.position = Stage.at(at, 0.0) + eye.z * 25.0      # nearer than anything else: nothing hides it
		m.basis = eye * Basis.from_euler(Vector3(-0.38 + 0.12 * k, 0.6 * side * (1.0 - k * 0.6), -0.07 * side)) * Basis.from_scale(Vector3.ONE * size * pop * (1.0 - gone))
	step.call(hub, 0.0)
	_live.append([hub, 0.0, 1.0 if big else 0.8, step, true])

const TALLY_SIZE: Array[float] = [13.0, 17.0, 23.0, 27.0]      ## px high, by rank
const TALLY_MOST := 18      ## numbers at once; past that only the weighty ones are written
var _tallies: Dictionary = {}      ## whom -> [its place in _live, the sum, rank, when it was last struck, when first, colour, where]
var _clock: float = 0.0
## Fx.hurt: the number over a foe's head.
func tally(t: Node2D, much: float, c: Color, rank: int) -> void:
	var up: Variant = t.get("body_ry")
	var over := WeaponController.center_of(t) - Vector2(0, (up as float if up != null else 24.0) + 16.0)
	var id := t.get_instance_id()
	var n: Array = _tallies.get(id, [])
	if not n.is_empty() and (n[0][1] as float) < (n[0][2] as float) and _clock - (n[3] as float) < (0.6 if rank == 0 else 0.35) and _clock - (n[4] as float) < 1.3:
		n[1] = (n[1] as float) + much
		n[3] = _clock
		n[6] = over
		if rank > int(n[2]):
			n[2] = rank
			n[5] = c
		n[0][1] = minf(n[0][1] as float, 0.03)      # it lives on from here, with a small jolt
		return _write(n[0][0], Fx.short(n[1]), n[5])
	for k in _tallies.keys(): if (_tallies[k][0][1] as float) >= (_tallies[k][0][2] as float): _tallies.erase(k)
	if _tallies.size() >= TALLY_MOST + 4 * rank: return
	n = [[], much, rank, _clock, _clock, c, over]
	var hub := _bearer()
	_write(hub, Fx.short(much), c)
	var side := randf_range(-1.0, 1.0)
	var eye := stage.cam.global_basis
	var step := func(m: MeshInstance3D, k: float) -> void:
		var big: float = TALLY_SIZE[n[2]] * U * (1.0 + (0.5 if int(n[2]) > 1 else 0.28) * pow(maxf(1.0 - k * 6.0, 0.0), 2.0)) * (1.0 - smoothstep(0.75, 1.0, k))
		m.position = Stage.at((n[6] as Vector2) + Vector2(side * 10.0, -24.0 * k), 0.0) + eye.z * 25.0      # nearer than anything else: nothing hides it
		m.basis = eye * Basis.from_euler(Vector3(-0.25, 0.22 * side, 0.0)) * Basis.from_scale(Vector3.ONE * big)
	step.call(hub, 0.0)
	n[0] = [hub, 0.0, 0.85, step, true]
	_live.append(n[0])
	_tallies[id] = n

## Something heavy comes down here.
func impact(p: Vector2, r: float, col: Color, small: bool = false, el: String = "") -> void:
	if el == "arcane":
		glyph(p, r, col, 0.75 if small else 1.1)
		ring(p, r, col, 0.3)
		flash(p, 24.0, r * 0.34, col, 0.22)
		sparks(p, 20.0, 14 if small else 28, r * 1.2, col.lightened(0.35), Vector2.ZERO, 0.5)
		if not small: stage.spark(p, col, r * 3.0, clampf(r / 28.0, 2.0, 6.0), 0.45)
		return
	if el == "frost" and col.b > col.r:      # (stone counts as frost too) ice stands up out of the floor in a ring, and mist rolls off it: no dust, no stones
		ring(p, r, col, 0.34)
		flash(p, 14.0, r * 0.22, col, 0.14)
		for i in clampi(int(r / 11.0), 6, 26):
			var at := p + Vector2.from_angle(TAU * i / clampi(int(r / 11.0), 6, 26) + randf() * 0.2) * r * (0.55 + 0.42 * (i % 2))
			spikes(at, 7.0, 1, randf_range(34.0, 58.0), col.lerp(Color(0.6, 0.75, 0.95), 0.5), 0.05, 0.75)
		smoke(p, 8.0, 6 if small else 10, r * 0.9, Color(0.78, 0.92, 1.0, 0.1), 0.8)
		sparks(p, 14.0, 12 if small else 26, r * 1.1, Color(0.85, 0.95, 1.0), Vector2.ZERO, 0.5)
		if not small: cracks(p, r, col, 1.8)
		stage.spark(p, col, r * 3.0, clampf(r / 40.0, 1.5, 5.0), 0.35)
		return
	if el == "storm" and col in [SkillsData.THUNDER, SkillsData.STORM]:      # (so does holy light) it jumps along the floor to the rim
		ring(p, r, col, 0.3)
		flash(p, 20.0, r * 0.28, col.lightened(0.3), 0.14)
		for i in 5 if small else 9: beam(p, 10.0, p + Vector2.from_angle(TAU * i / (5.0 if small else 9.0) + randf() * 0.5) * r, 3.0, 6.0, col, 0.26, 30.0)
		sparks(p, 14.0, 14 if small else 30, r * 1.2, col.lightened(0.4), Vector2.ZERO, 0.45)
		if not small: cracks(p, r * 0.9, col, 1.6)
		stage.spark(p, col, r * 3.4, clampf(r / 28.0, 2.0, 7.0), 0.3)
		return
	if el == "fire":
		ring(p, r, col, 0.3)
		explode(p, r, col, 1.0 if not small else 0.6)
		if small: return
		rubble(p, 8 + int(r / 18.0), r, 5.0, Color(0.16, 0.12, 0.1), 0.0)
		fire(p, 10.0, 12, r * 0.7, col, 0.9)
		smoke(p, 20.0, 6, r * 0.8, Color(0.12, 0.11, 0.11, 0.35), 1.3)
		return
	ring(p, r, col, 0.34)
	flash(p, 14.0, r * 0.3, col, 0.16)
	sparks(p, 12.0, 12 if small else 26, r * 1.2, col.lightened(0.3))
	if small:
		return
	cracks(p, r * 1.05, col)
	wall(p, r, 34.0 + r * 0.18, Color(0.42, 0.37, 0.33).lerp(col, 0.2), 0.6)
	rubble(p, 10 + int(r / 14.0), r)
	smoke(p, 8.0, 10, r * 0.9, Color(0.42, 0.38, 0.34, 0.22), 0.9)
	stage.spark(p, col, r * 3.2, clampf(r / 28.0, 2.0, 7.0), 0.45)

## A burning stone (or a sun, or a great arrow) falls on p in `sec` seconds.
func fall(p: Vector2, r: float, col: Color, sec: float, from: Vector2 = Vector2(170, -60), high_up: float = 620.0, el: String = "") -> void:
	if el == "arcane": glyph(p, r, col, sec * 1.6)      # its sign stands where it will come down
	var trail := [0.0]
	if not _mats.has("coal"):
		_mats["coal"] = _rock().duplicate()
		_mats["coal"].albedo_color = Color(0.5, 0.36, 0.3)
	var coal: StandardMaterial3D = _mats["coal"]
	var n := _put(mesh("rock"), coal, p, high_up, sec, func(m: MeshInstance3D, k: float) -> void:
		var q := k * k * 0.55 + k * 0.45
		m.position = Stage.at(p + from * (1.0 - q), high_up * (1.0 - q) + r * 0.3)
		m.rotation += Vector3(0.11, 0.07, 0.05)
		if k - (trail[0] as float) > 0.055:
			trail[0] = k
			if el == "arcane": sparks(p + from * (1.0 - q), high_up * (1.0 - q) + r * 0.45, 9, r * 0.9, col, Vector2.ZERO, 0.4)
			else: fire(p + from * (1.0 - q), high_up * (1.0 - q) + r * 0.45, 9, r * 0.75, col, 0.45)
			smoke(p + from * (1.0 - q), high_up * (1.0 - q) + r * 0.7, 5, r * 0.7, Color(0.16, 0.13, 0.12, 0.5), 0.9))
	n.scale = Vector3.ONE * r * U * 0.42
	var g := MeshInstance3D.new()
	g.mesh = mesh("ball")
	g.material_override = _mat("ball")
	g.layers = OVER
	g.scale = Vector3.ONE * 1.35
	g.set_instance_shader_parameter("col", col)
	g.set_instance_shader_parameter("a2", 0.0)      # it burns round the stone, it does not hide it
	g.set_instance_shader_parameter("a1", 1.0)
	n.add_child(g)

## The glow round a solid thing u (3D units) in size.
func _halo(u: float, col: Color) -> MeshInstance3D:
	var n := _piece(mesh("ball"), _mat("ball"), Vector3.ZERO, Vector3.ONE * u, Vector3.ZERO, col)
	n.set_instance_shader_parameter("a2", 0.0)
	return n

# --- things that fly, turn and stand -------------------------------------------------------------------------------
func _piece(m: Mesh, mat: Material, at: Vector3, sc: Vector3, rot: Vector3 = Vector3.ZERO, col: Color = Color.WHITE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.position = at
	n.rotation = rot
	n.scale = sc
	if mat is ShaderMaterial:
		n.set_instance_shader_parameter("col", col)
		n.set_instance_shader_parameter("a1", randf())
	dim(n)
	return n

## Bare steel and wood leave no light: such a shot burns at its edge like an ember.
static func _ember(col: Color) -> Color: return Color(1.0, 0.84, 0.6) if col.s < 0.18 else col

const LIE := Vector3(0, 0, PI * 0.5)   ## a tube's own up, laid back along -x

## What a shot looks like, by what it is: "arrow", "bullet", "spear" (bone, as wide as w), "crest" (a travelling wall), "fireball", "shard" (of ice), "bolt" (of lightning),
## "lance" (a great one), "letter" (of light, turning as it seeks), "palm" (a hand as wide as w), "orb".
func shot(who: Node2D, kind: String, d: Vector2, col: Color, w: float, up: Variant) -> Node3D:
	var n := Node3D.new()
	var u := U
	match kind:
		"arrow":
			n.add_child(_piece(mesh("rod"), _stuff(Color(0.35, 0.24, 0.16), 0.0), Vector3(-0.16, 0, 0), Vector3(0.016, 0.42, 0.016), LIE))
			n.add_child(_piece(mesh("spike"), _stuff(Color(0.8, 0.82, 0.88), 0.25, 0.3, 0.8), Vector3(0.04, 0, 0), Vector3(0.16, 0.17, 0.16), -LIE))
			n.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.5, 0, 0), Vector3(0.05, 1.05, 0.05), -LIE, _ember(col) * Color(0.8, 0.8, 0.8)))
		"knife":
			n.add_child(weapon("dagger", 0.62))
			(n.get_child(0) as Node3D).rotation = -LIE
			n.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.7, 0, 0), Vector3(0.085, 1.4, 0.085), -LIE, _ember(col)))
		"bullet":
			n.add_child(_piece(mesh("ball"), _mat("ball"), Vector3.ZERO, Vector3(0.11, 0.06, 0.06), Vector3.ZERO, col.lightened(0.4)))
			n.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.7, 0, 0), Vector3(0.07, 1.4, 0.07), -LIE, _ember(col)))
		"spear":
			n.add_child(weapon("spear", 1.5))
			(n.get_child(0) as Node3D).rotation = -LIE
			n.add_child(_piece(mesh("lance"), _mat("lance"), Vector3(-0.05, 0, 0), Vector3(w * u * 0.5, 1.9, w * u * 0.5), -LIE, Color(0.35, 0.95, 0.7) if col.s < 0.2 else col))
			n.add_child(_piece(mesh("ribbon"), _mat("ribbon"), Vector3(-0.3, 0, 0), Vector3(w * u * 0.45, 1.7, w * u * 0.45), LIE, Color(0.35, 0.95, 0.7) if col.s < 0.2 else col))
			(n.get_child(2) as MeshInstance3D).set_instance_shader_parameter("k", 0.42)
		"fireball":
			n.add_child(_piece(mesh("rock"), _stuff(Color(0.2, 0.05, 0.02), 0.0), Vector3.ZERO, Vector3.ONE * 0.13))
			n.add_child(_piece(mesh("ball"), _mat("ball"), Vector3.ZERO, Vector3.ONE * 0.3, Vector3.ZERO, col))
			n.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.55, 0, 0), Vector3(0.26, 1.25, 0.26), -LIE, col))
		"hammer":
			n.add_child(weapon("hammer", 0.8))
			gild(n.get_child(0) as Node3D, col, 2.4, true)
			(n.get_child(0) as Node3D).rotation = Vector3(0, 0, PI * 0.5)
			n.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.6, 0, 0), Vector3(0.16, 1.0, 0.16), -LIE, col))
		"shield":
			n.add_child(weapon("shield", 1.0))
			gild(n.get_child(0) as Node3D, col, 2.6)
			(n.get_child(0) as Node3D).rotation = Vector3(PI * 0.5 - 0.35, 0, 0)
			n.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.6, 0, 0), Vector3(0.2, 1.0, 0.2), -LIE, col))
		"shields":      # so many abreast
			for i in 4:
				var one := OathFx.arm(self, "shield", 1.15, col)
				one.position = Vector3(0, 0, (i - 1.5) * w * u * 0.27 / sin(Stage.PITCH))
				one.rotation.y = OathFx.front(d) - turn(d)
				n.add_child(one)
			n.add_child(_piece(mesh("crest"), _mat("crest"), Vector3(-0.2, 0, 0), Vector3(w * u * 0.5, high(38.0), w * u * 0.5 / sin(Stage.PITCH)), Vector3.ZERO, col))
		"rocket":
			var tin := _stuff(Color(0.3, 0.27, 0.28), 0.0, 0.35, 0.8)
			n.add_child(_piece(mesh("rod"), tin, Vector3.ZERO, Vector3(0.07, 0.34, 0.07), LIE))
			n.add_child(_piece(mesh("spike"), _stuff(col, 0.8, 0.3, 0.4), Vector3(0.22, 0, 0), Vector3(0.09, 0.16, 0.09), -LIE))
			for i in 3: n.add_child(_piece(mesh("block"), tin, Vector3(-0.16, 0, 0), Vector3(0.12, 0.2, 0.02), Vector3(TAU * i / 3.0, 0, 0)))
			n.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.6, 0, 0), Vector3(0.11, 0.9, 0.11), -LIE, SkillsData.FIRE))
		"grenade":
			n.add_child(_piece(mesh("ball"), _stuff(Color(0.14, 0.12, 0.13), 0.0, 0.35, 0.8), Vector3.ZERO, Vector3.ONE * 0.13))
			n.add_child(_piece(mesh("ball"), _stuff(col.lightened(0.3), 2.0), Vector3(0, 0.13, 0), Vector3.ONE * 0.045))
			n.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.35, 0.08, 0), Vector3(0.05, 0.6, 0.05), -LIE, col))
		"shard":
			n.add_child(_piece(mesh("spike"), _stuff(col.lerp(Color(0.75, 0.9, 1.0), 0.6), 0.35, 0.08, 0.1), Vector3(-0.05, 0, 0), Vector3(0.2, 0.7, 0.14), -LIE))
			n.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.6, 0, 0), Vector3(0.1, 1.1, 0.1), -LIE, col))
		"lance":
			var ice := _stuff(col.lerp(Color(0.75, 0.9, 1.0), 0.5), 0.4, 0.06, 0.1)
			n.add_child(_piece(mesh("spike"), ice, Vector3(0.15, 0, 0), Vector3(0.3, 1.15, 0.24), -LIE))
			for i in 4: n.add_child(_piece(mesh("spike"), ice, Vector3(-0.3 - 0.1 * i, 0.07 * (i % 2) - 0.03, 0.07 * (i - 1.5)), Vector3(0.12, 0.5, 0.1), -LIE + Vector3(0, 0.22 * (i - 1.5), 0.12)))
			n.add_child(_halo(0.24, Color(col, 0.5)))
			n.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.75, 0, 0), Vector3(0.14, 1.3, 0.14), -LIE, col))
		"bolt":
			n.add_child(_piece(mesh("ball"), _mat("ball"), Vector3.ZERO, Vector3(0.24, 0.1, 0.1), Vector3.ZERO, col))
			n.add_child(_piece(mesh("ball"), _stuff(col.lightened(0.7), 1.6), Vector3.ZERO, Vector3(0.12, 0.035, 0.035)))
			n.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.8, 0, 0), Vector3(0.12, 1.8, 0.12), -LIE, col))
		"fist":
			var h := hand(false, col)
			h.scale = Vector3.ONE * 0.5
			h.position.y = -0.2
			n.add_child(h)
			n.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.55, 0, 0), Vector3(0.16, 1.0, 0.16), -LIE, col))
		"teeth": pass      # it runs under the floor: what it throws up is all there is to see
		"fissure":
			n.add_child(_piece(mesh("crest"), _mat("crest"), Vector3.ZERO, Vector3(w * u * 0.4, high(26.0), w * u * 0.4 / sin(Stage.PITCH)), Vector3.ZERO, col))
		"palm":
			var h := hand(true, col)
			h.scale = Vector3.ONE * w * u * 0.95
			h.rotation = Vector3(0, 0, -0.22)
			n.add_child(h)
			n.add_child(_piece(mesh("lance"), _mat("lance"), Vector3(-0.5, high(34.0), 0), Vector3(w * u * 0.42, 1.5, w * u * 0.42), -LIE, col))
			n.add_child(_piece(mesh("crest"), _mat("crest"), Vector3(-0.1, 0, 0), Vector3(w * u * 0.5, high(40.0), w * u * 0.5 / sin(Stage.PITCH)), Vector3.ZERO, col))
		"letter":
			var rune := Node3D.new()      # a stave and two twigs, no two alike
			var light := _stuff(col.lightened(0.35), 1.5)
			rune.add_child(_piece(mesh("block"), light, Vector3.ZERO, Vector3(0.045, 0.52, 0.045)))
			for q in 2: rune.add_child(_piece(mesh("block"), light, Vector3(0.09, randf_range(-0.14, 0.2), 0), Vector3(0.042, 0.26, 0.042), Vector3(0, 0, [-0.9, 0.9, -1.4][randi() % 3])))
			n.add_child(rune)
			n.add_child(_halo(0.19, Color(col, 0.5)))
			n.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.42, 0, 0), Vector3(0.05, 0.85, 0.05), -LIE, col))
		"riff": OathFx.riff(self, n, w * u, col)
		"crest":
			for i in 3:
				n.add_child(_piece(mesh("crest"), _mat("crest"), Vector3(-0.22 * i, 0, 0), Vector3(w * u * 0.55, high(74.0 - 16.0 * i), w * u * 0.5 / sin(Stage.PITCH) * (1.0 - 0.12 * i)), Vector3.ZERO, col))
		_:
			n.add_child(_piece(mesh("ball"), _mat("ball"), Vector3.ZERO, Vector3.ONE * maxf(w * u * 1.5, 0.09), Vector3.ZERO, col))
			n.add_child(_piece(mesh("ball"), _stuff(col.lightened(0.7), 1.4), Vector3.ZERO, Vector3.ONE * maxf(w * u * 0.55, 0.035)))
			n.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.32, 0, 0), Vector3(maxf(w * u * 1.1, 0.07), 0.62, maxf(w * u * 1.1, 0.07)), -LIE, col))
	n.rotation.y = turn(d)
	var last := [0.0]
	var from := who.global_position
	var lead := 0.0
	if n.get_child_count() == 0: n.add_child(Node3D.new())
	var tail := n.get_child(-1) as Node3D
	var long := tail.scale.y
	var end := tail.position.x + long * 0.5
	if kind in ["arrow", "bullet", "knife"]:      # it leaves the string or the barrel, not his back, and its light grows out behind it
		if who is Projectile and (who as Projectile).lift > 0.0: lead = 0.3
		tail.scale.y = 0.01
	ride(who, n, up, func(t: Node3D, q: Node2D, delta: float) -> void:
		if kind in ["arrow", "bullet", "knife"] and tail.scale.y < long:
			var gone := Stage.where(q).distance_to(from) * u
			tail.scale.y = clampf(gone, 0.01, long)
			tail.position.x = end - tail.scale.y * 0.5
			if lead > 0.0:
				var now := lead * (1.0 - minf(gone / 1.5, 1.0))
				for c in t.get_children():
					if c != tail: (c as Node3D).position.x += now - last[0]
				tail.position.x += now
				last[0] = now
		if q is Projectile and ((q as Projectile).seek > 0.0 or kind == "knife"): t.rotation.y = turn((q as Projectile).vel)
		if kind == "letter": (t.get_child(0) as Node3D).rotation.y += delta * 9.0
		if kind == "riff": OathFx.riffing(t)
		if kind == "hammer": (t.get_child(0) as Node3D).rotate_z(-delta * 19.0)
		if kind == "shield": (t.get_child(0) as Node3D).rotate_object_local(Vector3(0, 0, 1), delta * 17.0)
		if kind == "spear": t.rotate_object_local(Vector3.RIGHT, delta * 11.0)
		elif kind in ["fireball", "bolt", "lance", "rocket"]:      # it burns, or crackles, all the way
			last[0] += delta
			if last[0] > 0.035:
				last[0] = 0.0
				var high_up: float = up.call(q) if up is Callable else up
				if kind == "rocket":
					fire(q.global_position, high_up, 2, 14.0, SkillsData.FIRE, 0.25)
					smoke(q.global_position, high_up, 1, 18.0, Color(0.3, 0.28, 0.28, 0.4), 0.6)
				elif kind == "fireball": fire(q.global_position, high_up, 3, 20.0 * t.scale.x, col, 0.35)
				elif kind == "lance":
					smoke(q.global_position, high_up, 2, 24.0 * t.scale.x, Color(0.75, 0.9, 1.0, 0.25), 0.7)
					sparks(q.global_position, high_up, 2, 30.0, Color(0.85, 0.95, 1.0), -d, 0.4)
				else: sparks(q.global_position, high_up, 2, 26.0, col, -d, 0.2)
		elif kind == "teeth":
			last[0] += delta
			if last[0] > 0.045:
				last[0] = 0.0
				BearFx.row(self, q.global_position, d, w)
		elif kind == "fissure":
			last[0] += delta
			if last[0] > 0.035:
				last[0] = 0.0
				cracks(q.global_position, w * 0.55, col, 2.0)
				spikes(q.global_position + d.orthogonal() * randf_range(-0.35, 0.35) * w, 12.0, 2, 70.0, Color(0.42, 0.37, 0.32), 0.0, 1.1)
				rubble(q.global_position, 3, w * 0.8, 6.0)
				smoke(q.global_position, 6.0, 2, w * 0.5, Color(0.45, 0.4, 0.34, 0.4), 0.8)
		elif kind in ["crest", "palm", "shields"]:
			last[0] += delta
			if last[0] > 0.05:   # it tears the floor as it goes
				last[0] = 0.0
				var side := d.orthogonal() * randf_range(-0.45, 0.45) * w
				rubble(q.global_position + side, 1, 34.0, 4.0)
				sparks(q.global_position + side, 6.0, 4, 50.0, col, d, 0.3))
	return n

## One of his own weapons (art/models/w_*.glb: grip at the origin, point along +z), laid along +y about its middle, `long` from end to end.
static var _arms: Dictionary = {}      ## a weapon -> [mesh, where it sits] of each of its parts, for one a unit long: a volley makes sixteen
func weapon(id: String, long: float) -> Node3D:
	if not _arms.has(id):
		var w: Node3D = Puppets._of_his("w_" + id).instantiate()
		var parts := w.find_children("*", "MeshInstance3D", true, false)
		var box := AABB()
		for m in parts: box = box.merge((m as MeshInstance3D).get_aabb())
		var lie := Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE / maxf(box.size.z, 0.01))
		_arms[id] = []
		for m in parts:
			var at: Transform3D = m.transform
			var up: Node = m.get_parent()
			while up != w:
				at = (up as Node3D).transform * at
				up = up.get_parent()
			_arms[id].append([m.mesh, Transform3D(lie, -(lie * box.get_center())) * at])
		w.free()
	var hub := Node3D.new()
	for q in _arms[id]:
		var n := MeshInstance3D.new()
		n.mesh = q[0]
		n.transform = (q[1] as Transform3D).scaled(Vector3.ONE * long)
		hub.add_child(n)
	return hub

## Blades (or whatever `make` gives) that circle someone, r px out.
func circle(who: Node2D, n: int, r: float, col: Color, speed: float, alive: Callable, arm_: String = "") -> void:
	var hub := Node3D.new()
	for i in n:
		var a := TAU * i / n
		var arm := Node3D.new()
		arm.position = Vector3(cos(a) * r * U, 0, sin(a) * r * U / sin(Stage.PITCH))
		arm.rotation.y = -a - PI * 0.5
		if arm_ != "":
			var w := weapon(arm_, 0.95)
			gild(w, col, 2.4)
			w.rotation = -LIE
			arm.add_child(w)
		else: arm.add_child(_piece(mesh("spike"), _stuff(col.lerp(Color(0.85, 0.87, 0.92), 0.6), 0.12, 0.25, 0.85), Vector3(-0.22, 0, 0), Vector3(0.3, 0.62, 0.12), -LIE))
		arm.add_child(_piece(mesh("tail"), _mat("tail"), Vector3(-0.6, 0, 0), Vector3(0.1, 1.0, 0.05), -LIE, col))
		hub.add_child(arm)
	ride(who, hub, 34.0, func(t: Node3D, _q: Node2D, delta: float) -> void:
		t.rotation.y -= speed * delta
		if not alive.call(): t.queue_free())

## A shield thrown from one to the next along `way`, and back to the hand it came from.
func toss(way: Array[Vector2], col: Color) -> void:
	way = way.duplicate()
	way.append(way[0])
	var hub := Node3D.new()
	var w := weapon("shield", 1.1)
	gild(w, col, 2.6)
	hub.add_child(w)
	hub.add_child(_halo(0.32, col))
	_show(hub, 0.11 * way.size(), func(n: Node3D, k: float) -> void:
		var q := k * (way.size() - 1)
		var i := mini(int(q), way.size() - 2)
		var at := way[i].lerp(way[i + 1], q - i)
		n.position = Stage.at(at + Vector2(0, 24), 40.0)
		n.rotation.z = -k * way.size() * 5.0
		sparks(at + Vector2(0, 24), 40.0, 2, 40.0, col, Vector2.ZERO, 0.4))

## Real stone (the walls' own photograph) on whatever shape.
static var _rocky: StandardMaterial3D
static func _rock() -> StandardMaterial3D:
	if _rocky == null:
		_rocky = StandardMaterial3D.new()
		_rocky.albedo_texture = WeaponArt._load("res://art/world/face_0.jpg")
		_rocky.albedo_color = Color(1.25, 1.2, 1.12)
		_rocky.uv1_triplanar = true
		_rocky.uv1_scale = Vector3.ONE * 0.7
		_rocky.roughness = 0.95
	return _rocky

## What wanders off by itself (SkillField "orb"), r px about: a "wind", a rolling "stone", a heart of "ice". d: its way.
func wander(who: Node2D, look: String, r: float, col: Color, d: Vector2) -> void:
	var n := Node3D.new()
	var up := 0.0
	match look:
		"wind":
			for i in 2:
				n.add_child(_piece(mesh("funnel"), _mat("funnel", false), Vector3.ZERO, Vector3(r * U * (0.85 - 0.25 * i), high(r * 1.7), r * U * (0.85 - 0.25 * i)), Vector3(0, i * 2.0, 0), col.lerp(Color(0.75, 0.72, 0.62), 0.45)))
				(n.get_child(i) as MeshInstance3D).set_instance_shader_parameter("k", 0.9)
		"sword":
			up = 30.0
			for i in 2:
				var w := weapon("sword", r * U * 1.9)
				gild(w, col, 2.2)
				w.rotation = Vector3(0, PI * i, PI * 0.5)
				w.position = Vector3(cos(PI * i), 0, sin(PI * i)) * r * U * 0.5
				n.add_child(w)
			n.add_child(_piece(mesh("wake"), _mat("slash"), Vector3.ZERO, flat(r), Vector3.ZERO, col))
			(n.get_child(2) as MeshInstance3D).set_instance_shader_parameter("a1", 6.2)
			(n.get_child(2) as MeshInstance3D).set_instance_shader_parameter("a2", -1.0)
			(n.get_child(2) as MeshInstance3D).set_instance_shader_parameter("k", 0.4)
		"heaven":      # a shaft of light out of the sky, wide and faint about, narrow and bright within; on the floor its rim
			var tall := high(1500.0)
			for w: Array in [[1.0, 0.2], [0.62, 0.3], [0.24, 1.3]]:
				var rod := _piece(mesh("rod"), _mat("shaft"), Vector3(0, tall * 0.5 - 0.1, 0), Vector3(r * U * w[0], tall, r * U * w[0]), Vector3.ZERO, col)
				rod.set_instance_shader_parameter("a2", w[1])
				n.add_child(rod)
			var rim := _piece(mesh("disc"), _mat("glyph", false), Vector3(0, 0.03, 0), flat(r), Vector3.ZERO, col)
			rim.set_instance_shader_parameter("k", 0.3)
			rim.set_instance_shader_parameter("a2", 0.8)
			n.add_child(rim)
		"stone":
			up = r * 0.62
			n.add_child(_piece(mesh("rock"), BearFx.stone(), Vector3.ZERO, Vector3.ONE * r * U * 0.66))
			if col.s > 0.6: n.add_child(_halo(r * U * 0.8, col))      # one that burns
		_:
			up = 44.0
			if look == "spark":
				n.add_child(_piece(mesh("ball"), _stuff(col.lightened(0.7), 2.2), Vector3.ZERO, Vector3.ONE * 0.13))
				n.add_child(_halo(0.5, col))
				n.add_child(_halo(0.26, Color.WHITE))
			elif look == "star":
				n.add_child(_piece(mesh("chunk"), _stuff(col.lightened(0.62), 2.2, 0.2), Vector3.ZERO, Vector3.ONE * 0.13))
				n.add_child(_halo(0.62, col))
				n.add_child(_halo(0.3, col.lightened(0.4)))
				for i in 2:
					var hoop := _piece(mesh("hoop"), _mat("hoop"), Vector3.ZERO, Vector3(0.44 - 0.12 * i, 0.07, 0.44 - 0.12 * i), Vector3(0.9 - 1.9 * i, 0, 0.5), col)
					hoop.set_instance_shader_parameter("a1", 1.0)
					hoop.set_instance_shader_parameter("a2", 2.2)
					n.add_child(hoop)
				var sign := _piece(mesh("disc"), _mat("glyph", false), Vector3(0, -high(up) + 0.03, 0), flat(r), Vector3.ZERO, col)      # how far it reaches
				sign.set_instance_shader_parameter("k", 0.3)
				sign.set_instance_shader_parameter("a2", 0.8)
				n.add_child(sign)
			elif look == "sun":
				n.add_child(_piece(mesh("rock"), _stuff(Color(0.25, 0.07, 0.02), 0.2), Vector3.ZERO, Vector3.ONE * r * U * 0.42))
				n.add_child(_halo(r * U * 0.8, col))
			else: n.add_child(_piece(mesh("rock"), _stuff(col.lerp(Color(0.6, 0.85, 1.0), 0.5), 0.5, 0.08, 0.1), Vector3.ZERO, Vector3(0.24, 0.3, 0.24)))
			var icy := not look in ["star", "spark", "sun"]
			if icy: n.add_child(_halo(0.62, col))
			for i in 6 if icy else 0:
				var a := TAU * i / 6.0
				n.add_child(_piece(mesh("spike"), _stuff(Color(0.7, 0.88, 1.0), 0.25, 0.08, 0.1), Vector3(cos(a), 0.0, sin(a)) * r * U * 0.55, Vector3(0.14, 0.55, 0.1), Vector3(PI * 0.5, 0, -a)))
	var last := [0.0]
	var f := who as SkillField
	var floor_ := n.get_child(-1) as MeshInstance3D if look in ["star", "heaven"] else null
	ride(who, n, up, func(t: Node3D, q: Node2D, delta: float) -> void:
		var k := clampf(f._t / 0.15, 0.01, 1.0) * clampf(((f.s.dur as float) + 0.2 - f._t) / 0.2, 0.01, 1.0)
		t.scale = Vector3.ONE * k
		if look == "star":
			for i in 2: (t.get_child(3 + i) as Node3D).rotate_object_local(Vector3.UP, delta * (5.0 - 11.0 * i))
			(t.get_child(0) as Node3D).rotate(Vector3(0.4, 1, 0.2).normalized(), delta * 4.0)
		elif look in ["stone", "sun"]: (t.get_child(0) as Node3D).rotate(Vector3(d.y, 0, -d.x).normalized(), delta * f.go.length() / maxf(r * 0.66, 1.0))
		elif look != "heaven": t.rotation.y -= delta * (9.0 if look == "wind" else 20.0 if look == "sword" else 7.0)
		last[0] -= delta
		if last[0] > 0.0 or f._t > (f.s.dur as float): return
		last[0] = 0.07
		var at := q.global_position + Vector2.from_angle(randf() * TAU) * r * 0.5 * Vector2(1, 0.7)
		if look == "heaven":
			if randf() < 0.18: cracks(q.global_position, r * 0.7, col, 1.0)      # (they add up: more would hide whom it burns)
			sparks(at, 12.0, 6, r, col.lightened(0.3), Vector2.ZERO, 0.5)
			return stage.spark(q.global_position, col, r * 3.0, 0.9, 0.14)
		if look == "star": sparks(q.global_position, 44.0, 3, 60.0, col.lightened(0.3), Vector2.ZERO, 0.35)
		elif look == "spark": for i in 3: puff("storm", q.global_position, 44.0, 46.0, col)
		elif look == "sun":
			fire(q.global_position, r * 0.5, 12, r * 0.6, col, 0.6)
			cracks(q.global_position, r * 0.7, col, 1.4)
		elif look == "sword": sparks(at, 28.0, 4, 60.0, col, Vector2.ZERO, 0.3)
		elif look == "wind":
			rubble(at, 1, r * 0.8, 4.0)
			smoke(at, 6.0, 2, r * 0.4, Color(0.45, 0.4, 0.33, 0.35), 0.7)
		elif look == "stone":
			rubble(q.global_position, 2, r * 0.9, 6.0)
			if col.s > 0.6:
				fire(q.global_position, r * 0.6, 9, r * 0.75, col, 0.55)
				cracks(q.global_position, r * 0.7, col, 1.5)
			smoke(q.global_position, 4.0, 2, r * 0.5, Color(0.4, 0.36, 0.32, 0.45), 0.8)
		else:
			spikes(at, 8.0, 1, 30.0, col.lerp(Color(0.6, 0.75, 0.95), 0.5), 0.05, 0.5)
			sparks(q.global_position, 44.0, 2, r, col, Vector2.ZERO, 0.3))
	if floor_ != null: floor_.layers = 1      # drawn with the floor, under who stands there

## He walks in the eye of it: a wide funnel of wind about him, thin where he stands, with gold and stones carried round in it.
func tornado(f: SkillField, r: float, col: Color) -> void:
	var n := Node3D.new()
	for i in 3:
		var wide: float = r * U * [1.0, 0.72, 0.5][i]
		n.add_child(_piece(mesh("funnel"), _mat("funnel", false), Vector3.ZERO, Vector3(wide, high(r * [0.6, 0.8, 1.0][i]), wide), Vector3(0, i * 2.1, 0), [Color(0.42, 0.41, 0.37), col.darkened(0.4), Color(0.48, 0.48, 0.45)][i]))      # (brighter than this it glares)
		(n.get_child(i) as MeshInstance3D).set_instance_shader_parameter("k", [0.42, 0.34, 0.26][i])
	var last := [0.0]
	ride(f, n, 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		t.scale = Vector3.ONE * clampf(f._t / 0.4, 0.01, 1.0) * clampf(((f.s.dur as float) + 0.35 - f._t) / 0.35, 0.01, 1.0)
		for i in 3: (t.get_child(i) as Node3D).rotation.y -= delta * [6.0, 8.5, 11.0][i]
		last[0] -= delta
		if last[0] > 0.0: return
		last[0] = 0.16
		var a := randf() * TAU
		var at := q.global_position + Vector2.from_angle(a) * r * 0.85 * Vector2(1, 0.72)
		smoke(at, 8.0, 1, r * 0.3, Color(0.5, 0.46, 0.38, 0.22), 0.5)
		sparks(at, randf_range(12.0, r * 0.6), 3, 80.0, col, Vector2.from_angle(a + PI * 0.5), 0.35)
		if randf() < 0.3: rubble(at, 1, 45.0, 3.0))

## Seven stars in a ring over his head: so many of them burn as many() says, the rest are dark stones.
func stars(who: Node2D, col: Color, many: Callable) -> Node3D:
	var hub := Node3D.new()
	for i in 7:
		var one := Node3D.new()
		one.position = Vector3(cos(TAU * i / 7.0) * 0.4, 0.06 * sin(i * 2.4), sin(TAU * i / 7.0) * 0.4)
		one.add_child(_piece(mesh("chunk"), _stuff(Color(0.3, 0.28, 0.36), 0.1, 0.4), Vector3.ZERO, Vector3.ONE * 0.035))
		one.add_child(_piece(mesh("chunk"), _stuff(col.lightened(0.5), 2.6, 0.2), Vector3.ZERO, Vector3.ONE * 0.05))
		one.add_child(_halo(0.1, col))
		hub.add_child(one)
	return _worn(who, hub, 104.0, func() -> bool: return many.call() > 0, func(_q: Node2D, delta: float) -> void:
		hub.rotation.y += delta * 1.1
		for i in 7:
			var lit: bool = i < (many.call() as int)
			for k in 2: (hub.get_child(i).get_child(k + 1) as Node3D).visible = lit)

## A thread of light from a star to whom it strikes.
func lash(from: Vector2, to: Vector2, col: Color) -> void:
	beam(from, 44.0, to, 24.0, 5.0, col, 0.2, 15.0)

## A swarm round someone: dark bodies with a glimmer of col.
func swarm(who: Node2D, n: int, r: float, col: Color, alive: Callable) -> void:
	var hub := Node3D.new()
	for i in n:
		hub.add_child(_piece(mesh("chunk"), _stuff(col.darkened(0.55), 0.35), Vector3.ZERO, Vector3(0.075, 0.03, 0.03)))
	var t0 := [randf() * 9.0]
	ride(who, hub, 30.0, func(t: Node3D, _q: Node2D, delta: float) -> void:
		t0[0] += delta
		var tt: float = t0[0]
		for i in t.get_child_count():
			var h := fposmod(i * 0.618, 1.0)
			var a := tt * (2.6 + 3.4 * h) * (1.0 if i % 2 == 0 else -1.0) + i * 2.4
			var rr := r * U * (0.35 + 0.65 * absf(sin(tt * (0.7 + h) + i)))
			var c := t.get_child(i) as Node3D
			c.position = Vector3(cos(a) * rr, 0.12 + 0.35 * h + 0.1 * sin(tt * 9.0 + i), sin(a) * rr * 1.2)
			c.rotation.y = -a + (PI * 0.5 if i % 2 == 0 else -PI * 0.5)
		if randf() < delta * 14.0: sparks(who.global_position, 34.0, 3, r * 0.8, col, Vector2.ZERO, 0.35)
		if not alive.call(): t.queue_free())

## A hole in the world, or a burning, freezing or rotting patch of floor. who: the field; left(): seconds it still has.
func patch(who: Node2D, r: float, col: Color, how: String, sec: float, el: String = "") -> void:
	if how == "holy": return OathFx.ground(self, who, r, col, sec)
	if how == "hole":
		var d := _put(mesh("disc"), _mat("swirl", false), who.global_position, 3.0, sec, _k, col, false)
		d.scale = flat(r * 1.15)
		var b := _put(mesh("ball"), _stuff(Color(0.01, 0.0, 0.02), 0.0), who.global_position, 46.0, sec, func(m: MeshInstance3D, k: float) -> void:
			m.scale = Vector3.ONE * r * U * 0.2 * smoothstep(0.0, 0.1, k) * (1.0 - smoothstep(0.92, 1.0, k)) * (1.0 + 0.06 * sin(k * 90.0)))
		b.add_child(_halo(1.7, col))
		(b.get_child(0) as MeshInstance3D).layers = OVER
	elif how == "circle":      # a great sign, letters of light standing round its rim
		var hub := Node3D.new()
		var d := _piece(mesh("disc"), _mat("glyph", false), Vector3.ZERO, flat(r), Vector3.ZERO, col)
		d.set_instance_shader_parameter("a2", 1.2)
		hub.add_child(d)
		var rim := Node3D.new()
		hub.add_child(rim)
		var light := _stuff(col.lightened(0.3), 1.6)
		for i in 9:
			var a := TAU * i / 9.0
			var rune := Node3D.new()
			rune.position = Vector3(cos(a) * r * U, 0.32, sin(a) * r * U)
			rune.rotation.y = -a
			rune.add_child(_piece(mesh("block"), light, Vector3.ZERO, Vector3(0.05, 0.42, 0.05)))
			for q in 2: rune.add_child(_piece(mesh("block"), light, Vector3(0, randf_range(-0.12, 0.15), 0.07), Vector3(0.045, 0.045, 0.2), Vector3([-0.8, 0.8, 0.0][randi() % 3], 0, 0)))
			rim.add_child(rune)
		var t0 := [0.0]
		ride(who, hub, 2.0, func(t: Node3D, _q: Node2D, delta: float) -> void:
			t0[0] += delta
			var on := smoothstep(0.0, 0.3, t0[0]) * (1.0 - smoothstep(sec - 0.3, sec, t0[0]))
			_k(d, 1.0 - 0.7 * on)
			rim.rotation.y -= delta * 0.5
			rim.scale = Vector3(1, maxf(on, 0.01), 1.0 / sin(Stage.PITCH))
			t.scale = Vector3.ONE * (0.7 + 0.3 * on))
		d.layers = 1
	elif how in ["hoop", "gale"]: pass      # only its rim burns, or blows
	else:
		cracks(who.global_position, r, col, sec + 0.6)
	var last := [0.0]
	ride(who, Node3D.new(), 0.0, func(_t: Node3D, q: Node2D, delta: float) -> void:
		last[0] -= delta
		if last[0] > 0.0: return
		last[0] = 0.09
		if how == "hoop":
			last[0] = 0.05
			for i in 5: fire(q.global_position + Vector2.from_angle(randf() * TAU) * r, 4.0, 5, 26.0, col, 0.55)
			if randf() < 0.3: stage.spark(q.global_position, col, r * 2.2, 2.0, 0.25)
			return
		var at := q.global_position + Vector2.from_angle(randf() * TAU) * r * sqrt(randf()) * Vector2(0.9, 0.7)
		if how == "circle": puff(el, at, 8.0, 30.0, col)
		else: _stir(q, at, r, col, how))

func _stir(q: Node2D, at: Vector2, r: float, col: Color, how: String) -> void:
	match how:
		"hole":
			var c := q.global_position
			var from := c + Vector2.from_angle(randf() * TAU) * r
			_put(mesh("chunk"), _stuff(Color(0.3, 0.27, 0.3), 0.0), from, 4.0, 0.5, func(m: MeshInstance3D, k: float) -> void:
				m.position = Stage.at(from.lerp(c, k * k), 4.0 + 42.0 * k)
				m.scale = Vector3.ONE * 0.05 * (1.0 - k))
			stage.spark(c, col, r * 2.0, 2.2, 0.2)
		"earth":
			rubble(at, 3, r * 0.4, 6.0)
			smoke(at, 5.0, 2, r * 0.35, Color(0.45, 0.4, 0.34, 0.4), 0.8)
			if randf() < 0.35: spikes(at, 10.0, 2, 40.0, Color(0.42, 0.37, 0.32), 0.0, 0.7)
		"spark":
			puff("storm", at, 30.0, 60.0, col)
			if randf() < 0.3: beam(at, 200.0, at, 0.0, 8.0, col, 0.16, 30.0)
		"gale":
			var a := q.global_position + Vector2.from_angle(randf() * TAU) * r * randf_range(0.6, 1.0)
			smoke(a, 20.0, 3, 50.0, Color(0.82, 0.93, 0.95, 0.3), 0.6)
			sparks(a, randf_range(12.0, 70.0), 4, 90.0, col, (a - q.global_position).orthogonal().normalized(), 0.45)
			rubble(a, 1, 50.0, 4.0)
		"ice":
			spikes(at, 8.0, 1, 34.0, col.lerp(Color(0.6, 0.75, 0.95), 0.5), 0.05, 0.6)
		"rot":
			smoke(at, 8.0, 4, r * 0.4, Color(col.r * 0.6, col.g * 0.6, col.b * 0.6, 0.35), 1.0)
		_:
			fire(at, 6.0, 5, r * 0.34, col, 0.6)
			if randf() < 0.3: stage.spark(at, col, r * 2.0, 2.0, 0.25)

# --- the monk: hands, heels, beads, a seat ------------------------------------------------------------------------
## A golden hand of a temple statue, a unit wide, its palm towards +x and turned a little to whoever looks (art/models/p_palm.glb), or a fist that
## flies along +x (p_fist.glb); lit from within in the spell's colour.
func hand(open_: bool, col: Color) -> Node3D:
	var hub := statue("palm" if open_ else "fist", 1.75 if open_ else 1.15)
	var m := hub.get_child(0) as Node3D
	if open_: m.rotation.y = 0.75
	else:      # knuckles first, the curled fingers to whoever looks
		m.position = Vector3(-0.35, 0.6, 0)
		m.rotation = Vector3(0, 0.35, -PI * 0.5)
	gild(m, col, 1.6)
	return hub

## A real thing (a hand, a shield, a sword) with the spell's light in it.
## lit: for dark iron, that would give nothing back: the light comes first, and what is carved lies on it.
## Each gold is kept: a material nobody holds any more takes its compiled shader with it, and the next shield thrown stopped the game for a tenth of a second.
static func gild(what: Node3D, col: Color, much: float, lit: bool = false) -> void:
	for q in what.find_children("*", "MeshInstance3D", true, false):
		var n := q as MeshInstance3D
		var key := "gold%d%s%.2f%s" % [n.mesh.get_instance_id(), col.to_html(), much, lit]
		if _mats.has(key):
			n.material_override = _mats[key]
			continue
		var gold := (n.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		_mats[key] = gold
		gold.metallic = 0.35
		gold.albedo_color = Color(1.35, 1.25, 1.1) * col.lerp(Color.WHITE, 0.4)
		gold.emission_enabled = true
		gold.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		gold.emission_texture = gold.albedo_texture
		gold.emission = col.lerp(Color.WHITE, 0.1)
		gold.emission_energy_multiplier = much
		if lit:
			gold.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			gold.emission = Color(col.r, col.g * 0.84, col.b * 0.5) * 0.5
			gold.emission_energy_multiplier = much
		n.material_override = gold

## One of the carved things (art/models/p_<id>.glb), `tall` units high, its foot at the origin.
func statue(id: String, tall: float) -> Node3D:
	var hub := Node3D.new()
	var m: Node3D = Puppets._of_his("p_" + id).instantiate()
	hub.add_child(m)
	var box := AABB()
	for q in m.find_children("*", "MeshInstance3D", true, false): box = box.merge((q as MeshInstance3D).get_aabb())
	m.scale = Vector3.ONE * tall / maxf(box.size.y, 0.01)
	m.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * m.scale.x
	return hub

## Something of many pieces that lives a while; step(node, k 0-1) moves it.
func _show(n: Node3D, life: float, step: Callable) -> void:
	for m in n.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).layers = OVER
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dim(m)
	add_child(n)
	step.call(n, 0.0)
	_live.append([n, 0.0, life, step])

## One blow of a flurry: a fist of light flies out, and bursts.
func fist(p: Vector2, d: Vector2, r: float, col: Color, much: float = 1.0) -> void:
	if _live.size() - _words > MOST: return
	var h := hand(false, col)
	h.rotation.y = turn(d)
	var up := randf_range(14.0, 34.0)
	_show(h, 0.17, func(n: Node3D, k: float) -> void:
		n.position = Stage.at(p + d * r * (0.25 + 0.72 * sqrt(k)), up)
		n.scale = Vector3.ONE * 0.52 * (0.7 + 0.5 * k) * (1.0 - smoothstep(0.75, 1.0, k)))
	thrust(p + d * 14.0, d, r * 0.85, 34.0 * much, col, 0.16, up + 14.0)
	wisp(p + d * r * 0.8, up + 14.0, 38.0 * much, col, 0.34)
	if much < 1.0: return
	star(p + d * r * 0.95, up + 14.0, 46.0, col, 0.17)
	stage.spark(p + d * r, col, 170.0, 1.8, 0.22)

## The mark of a palm, burned into the air where it touched.
func palm_print(p: Vector2, d: Vector2, col: Color) -> void:
	var h := hand(true, col)
	h.rotation.y = turn(d)
	_show(h, 0.5, func(n: Node3D, k: float) -> void:
		n.position = Stage.at(p + d * 16.0 * k, 8.0)
		n.scale = Vector3.ONE * 0.8 * (0.8 + 0.35 * sqrt(k)) * (1.0 - smoothstep(0.55, 1.0, k)))
	sparks(p, 40.0, 20, 80.0, col, d, 0.4)
	flash(p, 40.0, 42.0, col, 0.2)
	ring(p, 70.0, col, 0.3)

## A heel that goes round: a low sickle of air, dust off the floor, nothing sharp.
func sweep(p: Vector2, d: Vector2, r: float, arc: float, col: Color) -> void:
	slash(p, d, r, arc, Color(col, 0.75), 0.2, 1.0, 0.1, 44.0)
	slash(p, d, r * 0.72, arc, Color(col, 0.5), 0.17, 1.0, 0.18, 30.0)
	slash(p, d, r * 1.08, arc, Color(col.lightened(0.4), 0.05), 0.26, 1.0, 0.06, 52.0)
	for i in 3: wisp(p + d.rotated(deg_to_rad(arc) * (i * 0.35 - 0.35)) * r * 0.82, 34.0, 44.0, col, 0.4 + 0.06 * i)
	_nova(p, 2.0, r * 0.9, Color(col, 0.6), 0.5, false)
	for i in 5:
		var w := d.rotated(deg_to_rad(arc) * (i / 4.0 - 0.5))
		smoke(p + w * r * 0.8, 6.0, 3, 34.0, Color(0.5, 0.46, 0.4, 0.4), 0.6)
	rubble(p + d * r * 0.7, 5, r * 0.5, 3.5)

## He has gone through here heel first: a long leaf of air, rings of it round his way, dust along the floor.
func rush_of_air(from: Vector2, d: Vector2, l: float, w: float, col: Color) -> void:
	thrust(from, d, l, w * 0.8, col, 0.3, 40.0)
	for i in 4:
		var at := from + d * l * (i + 0.7) / 4.4
		ring(at, w * 0.55, col, 0.28)
		smoke(at, 6.0, 4, w * 0.6, Color(0.5, 0.46, 0.4, 0.42), 0.7)
		rubble(at, 2, w * 0.7, 4.0)
	star(from + d * l, 40.0, w * 0.9, col, 0.24)
	wisp(from + d * l, 40.0, w * 0.9, col, 0.5)
	sparks(from + d * l, 40.0, 24, w * 1.4, col, d, 0.4)
	stage.spark(from + d * l, col, w * 3.4, 3.0, 0.35)

## A gate struck shut: a wheel of light stands up and breaks.
func gate(p: Vector2, r: float, col: Color) -> void:
	ring(p, r, col, 0.24)
	star(p, 46.0, r * 1.1, col, 0.22)
	wisp(p, 46.0, r * 0.9, col, 0.5)
	sparks(p, 46.0, 16, r * 1.3, col.lightened(0.3), Vector2.ZERO, 0.35)
	var hoop := _piece(mesh("hoop"), _mat("hoop"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, col)
	hoop.set_instance_shader_parameter("a1", 1.0)
	hoop.set_instance_shader_parameter("a2", 2.4)
	var hub := Node3D.new()
	hub.add_child(hoop)
	var lean := randf_range(-0.7, 0.7)
	_show(hub, 0.3, func(n: Node3D, k: float) -> void:
		n.position = Stage.at(p, 44.0)
		n.basis = Basis.from_euler(Vector3(1.2, 0, lean)) * Basis.from_scale(Vector3(r * U * (0.4 + 0.7 * sqrt(k)), 0.12, r * U * (0.4 + 0.7 * sqrt(k))) * maxf(1.0 - k * k, 0.01)))

## Everything around is drawn in to p over sec...
func inhale(p: Vector2, r: float, col: Color, sec: float) -> void:
	for i in 34:      # threads of light, drawn in ever faster
		var way := Vector2.from_angle(TAU * i / 34.0 + randf() * 0.3)
		var far := r * randf_range(0.45, 1.05)
		var up := randf_range(6.0, 110.0)
		var n := _put(mesh("tail"), _mat("tail"), p, up, sec * randf_range(0.75, 1.0), func(m: MeshInstance3D, k: float) -> void:
			var at := p + (way * far * (1.0 - k * k)).rotated(k * 0.9)
			m.position = Stage.at(at, lerpf(up, 40.0, k)), col)
		n.scale = Vector3(0.028, randf_range(0.45, 0.95), 0.028)
		n.rotation = Vector3(0, turn(way) , -PI * 0.5)
	wisp(p, 40.0, r * 0.55, col, sec * 1.3)
	ring(p, r, Color(col, 0.6), sec * 0.8)
	smoke(p, 8.0, 12, r * 0.6, Color(0.6, 0.6, 0.62, 0.25), sec * 1.4)

## ...and thrown back: a dome of air, dust and the floor's own stones. Nothing burns.
func exhale(p: Vector2, r: float, col: Color) -> void:
	ring(p, r, col, 0.36)
	wall(p, r, 70.0, col.lerp(Color(0.8, 0.8, 0.78), 0.4), 0.6)
	var n := _put(mesh("ball"), _mat("shell"), p, 0.0, 0.34, func(m: MeshInstance3D, k: float) -> void:
		m.set_instance_shader_parameter("a2", (1.0 - k) * 0.9)
		m.scale = Vector3.ONE * r * U * (0.25 + 0.8 * sqrt(k)), col)
	n.set_instance_shader_parameter("a1", 0.0)
	for i in 8: smoke(p + Vector2.from_angle(TAU * i / 8.0) * r * 0.7, 6.0, 3, r * 0.4, Color(0.55, 0.5, 0.45, 0.4), 0.8)
	rubble(p, 14, r)
	sparks(p, 40.0, 30, r * 1.3, col, Vector2.ZERO, 0.5)
	stage.spark(p, col, r * 2.6, 3.4, 0.4)

## A lotus of stone and gold (art/models/p_lotus.glb) opens under someone and holds him.
func lotus(who: Node2D, col: Color, on: Callable) -> void:
	var hub := Node3D.new()
	var bloom := statue("lotus", 0.42)
	hub.add_child(bloom)
	for i in 2: hub.add_child(Auras.band(self, 62.0 + 14.0 * i, 5.0, col, 0.9 - 0.3 * i, 9, 1.8))
	ring(who.global_position, 110.0, col, 0.45)
	sparks(who.global_position, 20.0, 26, 100.0, col, Vector2.ZERO, 0.7)
	stage.spark(who.global_position, col, 260.0, 2.4, 0.5)
	var t0 := [0.0]
	ride(who, hub, 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		t0[0] = move_toward(t0[0], 1.0 if on.call() else 0.0, delta * 3.2)
		if t0[0] <= 0.0 and not on.call(): return t.queue_free()
		t.position = Stage.at(Stage.where(q) + Vector2(0, 12.0), 5.0)
		t.rotation.y += delta * 0.6
		var k := smoothstep(0.0, 1.0, t0[0] as float)
		t.scale = Vector3(1.15, 1.0, 1.15) * maxf(k, 0.01)
		if randf() < delta * 9.0: sparks(q.global_position + Vector2(randf_range(-34, 34), 10), 10.0, 1, 40.0, col, Vector2.ZERO, 0.9))
	for m in hub.find_children("*", "GeometryInstance3D", true, false): (m as GeometryInstance3D).layers = 1      # under him

## A wheel of light stands behind someone's head while on() says so.
func halo(who: Node2D, col: Color, on: Callable) -> void:
	var hub := Node3D.new()
	for i in 2:
		var hoop := _piece(mesh("hoop"), _mat("hoop"), Vector3.ZERO, Vector3(0.46 - 0.15 * i, 0.04, 0.46 - 0.15 * i), Vector3(PI * 0.5 - 0.35, 0, 0), col)
		hoop.set_instance_shader_parameter("a1", 1.0)
		hoop.set_instance_shader_parameter("a2", 2.6)
		hub.add_child(hoop)
	var rays := Node3D.new()
	rays.rotation.x = -0.35
	for i in 12: rays.add_child(_piece(mesh("lance"), _mat("lance"), Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0) * 0.58, Vector3(0.028, 0.24, 0.028), Vector3(0, 0, TAU * i / 12.0 - PI * 0.5), col))
	hub.add_child(rays)
	var t0 := [0.0]
	ride(who, hub, 72.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		t0[0] = move_toward(t0[0], 1.0 if on.call() else 0.0, delta * 3.0)
		if t0[0] <= 0.0 and not on.call(): return t.queue_free()
		t.scale = Vector3.ONE * maxf(t0[0], 0.01)
		rays.rotation.z += delta * 0.5
		if randf() < delta * 10.0: sparks(q.global_position + Vector2(randf_range(-26, 26), 0), 20.0, 2, 60.0, col, Vector2.ZERO, 0.9))
	for m in hub.find_children("*", "GeometryInstance3D", true, false): (m as GeometryInstance3D).layers = 1      # behind him

# --- the elements: fire, frost, storm, arcane light ----------------------------------------------------------------
## One breath of an element at a place: a flame, cold mist, a spark that jumps, motes of light.
func puff(el: String, p: Vector2, up: float, r: float, col: Color) -> void:
	match el:
		"fire": fire(p, up, 4, r, col, 0.5)
		"frost":
			smoke(p, up, 2, r, Color(0.75, 0.9, 1.0, 0.22), 0.9)
			sparks(p, up, 2, r, Color(0.85, 0.95, 1.0), Vector2.ZERO, 0.6)
		"storm": beam(p, up, p + Vector2.from_angle(randf() * TAU) * r * Vector2(1, 0.6), maxf(up + randf_range(-r, r), 2.0), 3.0, col, 0.14, 22.0)
		_: sparks(p, up, 4, r, col.lightened(0.3), Vector2.ZERO, 0.6)

## A ring of an element that runs outward along the floor (SkillField "ring").
func front(f: SkillField, el: String, col: Color) -> void:
	ring(f.global_position, f.s.r as float, col, f.s.dur as float)
	stage.spark(f.global_position, col, (f.s.r as float) * 2.4, 4.0, f.s.dur as float)
	var last := [0.0]
	ride(f, Node3D.new(), 0.0, func(_t: Node3D, q: Node2D, delta: float) -> void:
		last[0] -= delta
		if last[0] > 0.0 or f._t > (f.s.dur as float): return
		last[0] = 0.028
		var turned := randf() * TAU
		for i in 11:
			var at := q.global_position + Vector2.from_angle(turned + TAU * i / 11.0) * f.front()
			if f.s.get("look", "") == "wind":
				smoke(at, 16.0, 3, 40.0, Color(0.82, 0.93, 0.95, 0.3), 0.6)
				sparks(at, 22.0, 2, 60.0, col, (at - q.global_position).orthogonal().normalized(), 0.35)
				if i % 3 == 0: rubble(at, 1, 40.0, 4.0)
			elif el == "fire": fire(at, 8.0, 5, 34.0, col, 0.55)
			elif el == "frost": spikes(at, 7.0, 1, 42.0, col.lerp(Color(0.6, 0.75, 0.95), 0.5), 0.05, 0.6)
			else: puff(el, at, 12.0, 34.0, col))

## Lightning out of the sky.
func skybolt(p: Vector2, r: float, col: Color) -> void:
	var w := clampf(r * 0.1, 7.0, 17.0)
	bolt(p + Vector2(randf_range(-70, 70), -20), 680.0, p, 0.0, w, col, 0.3)
	for i in 2 + int(r / 60.0): beam(p, 4.0, p + Vector2.from_angle(randf() * TAU) * r, 2.0, w * 0.35, col, 0.22, 26.0)
	ring(p, r, col, 0.28)
	flash(p, 14.0, minf(r * 0.24, 34.0), col.lightened(0.2), 0.12)
	cracks(p, r * 0.9, col, 1.6)
	sparks(p, 12.0, 20, r * 1.2, col.lightened(0.4), Vector2.ZERO, 0.45)
	stage.spark(p, col, r * 3.6, clampf(r / 50.0, 1.6, 3.6), 0.22)

var _signs: Dictionary = {}      ## foe and status -> whether its sign hangs over it already
## The sign over a foe that is marked or weakened, for as long as it is.
func brand(e: Enemy, key: String, col: Color) -> void:
	var id := "%d%s" % [e.get_instance_id(), key]
	if _signs.has(id): return
	_signs[id] = true
	var hub := Node3D.new()
	var light := _stuff(col.lightened(0.2), 1.6, 0.1)
	if key == "mark":
		var hoop := _piece(mesh("hoop"), _mat("hoop"), Vector3.ZERO, Vector3(0.24, 0.05, 0.24), Vector3(1.2, 0, 0), col)
		hoop.set_instance_shader_parameter("a1", 1.0)
		hoop.set_instance_shader_parameter("a2", 2.6)
		hub.add_child(hoop)
		for i in 4: hub.add_child(_piece(mesh("spike"), light, Vector3(cos(TAU * i / 4.0), sin(TAU * i / 4.0), 0) * 0.17, Vector3(0.05, 0.14, 0.05), Vector3(0, 0, TAU * i / 4.0 + PI * 0.5)))
	else:      # an arrow that points down
		hub.add_child(_piece(mesh("spike"), light, Vector3(0, -0.05, 0), Vector3(0.16, 0.22, 0.08), Vector3(0, 0, PI)))
	var tall := float(e._sprite_info.get("top_h", 90.0)) + (44.0 if key == "mark" else 66.0)
	var t0 := [0.0]
	ride(e, hub, func(_q: Node2D) -> float: return tall, func(t: Node3D, q: Node2D, delta: float) -> void:
		if not (q as Enemy).status.has(key):
			_signs.erase(id)
			return t.queue_free()
		t0[0] += delta
		t.rotation = Vector3(0, 0, t0[0] * 1.6) if key == "mark" else Vector3.ZERO
		t.scale = Vector3.ONE * minf(t0[0] / 0.12, 1.0) * (1.0 + 0.08 * sin(t0[0] * 7.0)))

## Ice breaks here.
func icebreak(p: Vector2, up: float, col: Color) -> void:
	rubble(p, 12, 70.0, 5.0, col.lerp(Color(0.8, 0.93, 1.0), 0.6), 0.35)
	smoke(p, up, 6, 50.0, Color(0.78, 0.92, 1.0, 0.35), 0.7)
	sparks(p, up, 14, 90.0, Color(0.85, 0.95, 1.0), Vector2.ZERO, 0.4)

## Plates of ice that hang about someone like armour, and break off him at the end.
func icemail(who: Node2D, col: Color, on: Callable) -> void:
	var hub := Node3D.new()
	var ice := _stuff(col.lerp(Color(0.72, 0.88, 1.0), 0.5), 0.3, 0.05, 0.15)
	for q in 3:
		var row := Node3D.new()
		row.position.y = high([22.0, 50.0, 78.0][q])
		for i in 6:
			var a := TAU * (i + 0.5 * (q % 2)) / 6.0
			var far: float = [40.0, 36.0, 30.0][q] * U
			row.add_child(_piece(mesh("spike"), ice, Vector3(cos(a) * far, 0, sin(a) * far), Vector3(0.24, 0.44 - 0.05 * q, 0.07), Vector3(-sin(a) * 0.22, PI * 0.5 - a, cos(a) * 0.22)))
		hub.add_child(row)
	hub.add_child(_piece(mesh("ball"), _mat("shell"), Vector3(0, high(50.0), 0), Vector3(50.0, 62.0, 50.0) * U, Vector3.ZERO, col))
	icebreak(who.global_position, 40.0, col)
	var t0 := [0.0]
	ride(who, hub, 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		if not on.call():
			icebreak(q.global_position, 50.0, col)
			return t.queue_free()
		t0[0] = move_toward(t0[0], 1.0, delta * 5.0)
		t.scale = Vector3.ONE * (1.6 - 0.6 * t0[0])
		for i in 3: (t.get_child(i) as Node3D).rotation.y += delta * [0.7, -0.9, 1.2][i]
		if randf() < delta * 9.0: puff("frost", q.global_position, 40.0, 34.0, col))

## An element breaks out of someone's whole body, for as long as on() says: he burns, freezes, crackles or shines.
func surge(who: Node2D, el: String, col: Color, on: Callable) -> void:
	var hub := Node3D.new()
	var sign := _piece(mesh("disc"), _mat("glyph", false), Vector3(0, 0.02, 0), flat(74.0), Vector3.ZERO, col)
	sign.set_instance_shader_parameter("k", 0.3)
	sign.set_instance_shader_parameter("a2", 1.0)
	hub.add_child(sign)
	hub.add_child(_piece(mesh("ball"), _mat("shell"), Vector3(0, high(46.0), 0), Vector3(44.0, 62.0, 44.0) * U, Vector3.ZERO, col))
	var ring_ := Node3D.new()
	ring_.position.y = high(58.0)
	var solid := _stuff(col.lightened(0.35), 1.4, 0.1)
	for i in 5:
		var a := TAU * i / 5.0
		ring_.add_child(_piece(mesh("spike" if el == "frost" else "chunk"), solid, Vector3(cos(a), 0, sin(a)) * 50.0 * U, Vector3(0.07, 0.2, 0.07)))
	hub.add_child(ring_)
	var last := [0.0]
	ride(who, hub, 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		if not on.call():
			ring(q.global_position, 90.0, col, 0.4)
			return t.queue_free()
		ring_.rotation.y += delta * 4.0
		sign.rotation.y -= delta * 0.6
		last[0] -= delta
		if last[0] > 0.0: return
		last[0] = 0.05
		for i in 2: puff(el, q.global_position + Vector2(randf_range(-20, 20), randf_range(-3, 6)), randf_range(6.0, 86.0), 26.0, col)
		if randf() < 0.25: stage.spark(q.global_position, col, 260.0, 2.6, 0.2))
	sign.layers = 1

## The aura of a spell on his bar: a quiet band on the floor about him, and a breath of its element now and then.
func aura(who: Node2D, col: Color, el: String, on: Callable) -> Node3D:
	var hub := Node3D.new()
	for i in 2: hub.add_child(Auras.band(self, 46.0 + 14.0 * i, 4.0 - i, col, 0.7 - 0.25 * i, 8 - 4 * i, 1.2))
	ride(who, hub, 1.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		if not on.call(): return t.queue_free()
		t.scale.z = Auras.SQUASH
		(t.get_child(0) as Node3D).rotation.y += delta * 0.5
		(t.get_child(1) as Node3D).rotation.y -= delta * 0.35
		if randf() < delta * 5.0: puff(el, q.global_position + Vector2.from_angle(randf() * TAU) * 48.0 * Vector2(1, 0.7), 5.0, 16.0, col))
	for m in hub.find_children("*", "GeometryInstance3D", true, false): (m as GeometryInstance3D).layers = 1
	return hub

const TOTEMS: Dictionary = {"bell": 132.0, "dragon": 142.0, "tiger": 122.0, "turtle": 84.0, "wind": 148.0}      ## art/models/p_<look>.glb -> how tall it stands (px)
## A pillar of the temple falls out of the sky, does what it does (SkillField "field"), and sinks away.
func totem(f: SkillField, look: String, col: Color) -> void:
	var hub := statue(look, high(TOTEMS[look] as float))
	if look == "wind":
		hub.add_child(_piece(mesh("funnel"), _mat("funnel", false), Vector3.ZERO, Vector3((f.s.r as float) * U * 0.6, high(150.0), (f.s.r as float) * U * 0.6), Vector3.ZERO, col.lerp(Color.WHITE, 0.4)))
		(hub.get_child(1) as MeshInstance3D).set_instance_shader_parameter("k", 0.6)
	var r: float = f.s.r
	var dur: float = f.s.dur
	var s := [false, 0.0]
	ride(f, hub, 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		var at := q.global_position
		var down := clampf(f._t / 0.16, 0.0, 1.0)
		t.position = Stage.at(Stage.where(q), 560.0 * (1.0 - down * down) - 230.0 * smoothstep(dur, dur + 0.33, f._t))
		if t.get_child_count() > 1: (t.get_child(1) as Node3D).rotation.y -= delta * 7.0
		if down >= 1.0 and not s[0]:
			s[0] = true
			impact(at, minf(r, 170.0), col)
			glyph(at, r, col, dur)
		s[1] -= delta
		if down < 1.0 or s[1] > 0.0 or f._t > dur: return
		s[1] = maxf(f.s.tick as float, 0.09) if look in ["bell", "turtle"] else 0.09
		_totem_does(f, look, col, at, r))

func _totem_does(f: SkillField, look: String, col: Color, at: Vector2, r: float) -> void:
	match look:
		"bell":
			ring(at, r, col, 0.5)
			wall(at, r * 0.8, 60.0, col, 0.45, 0.4)
			stage.spark(at, col, r * 3.0, 4.0, 0.35)
		"dragon":
			var way := f._aim
			flame(at, way, r * 0.95, 60.0, col)
			fire(at + Vector2.from_angle(randf() * TAU) * r * 0.8 * sqrt(randf()), 5.0, 6, 40.0, col, 0.6)
		"tiger":
			for i in 2: puff("storm", at, randf_range(30.0, 170.0), 60.0, col)
		"turtle":
			ring(at, r, col, 0.6)
			for i in 7: rubble(at + Vector2.from_angle(TAU * i / 7.0 + randf()) * r * randf_range(0.4, 0.9), 2, 50.0, 6.0)
			cracks(at, r * 0.9, col, 1.6)
			smoke(at, 6.0, 8, r * 0.9, Color(0.5, 0.44, 0.34, 0.35), 1.0)
		"wind":
			var a := at + Vector2.from_angle(randf() * TAU) * r * randf_range(0.4, 0.95)
			smoke(a, 14.0, 2, 60.0, Color(0.8, 0.95, 0.9, 0.28), 0.7)
			rubble(a, 1, 60.0, 4.0)
			sparks(a, 40.0, 3, 90.0, col, (a - at).orthogonal().normalized(), 0.5)

## A sign written on the floor in light.
func glyph(p: Vector2, r: float, col: Color, sec: float) -> void:
	if _live.size() - _words > MOST: return
	var n := _put(mesh("disc"), _mat("glyph", false), p, 1.4, sec, _k, col, false)
	n.set_instance_shader_parameter("a1", randf())
	n.set_instance_shader_parameter("a2", 1.4)
	n.scale = flat(r)

## Rays from someone's hand for as long as at() gives them: [how wide, colour, [way, how far], ...].
func ray(who: Node2D, at: Callable) -> void:
	var hub := Node3D.new()
	var t0 := [0.0]
	ride(who, hub, 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		var now_: Array = at.call()
		if now_.is_empty(): return t.queue_free()
		var w: float = now_[0]
		var c: Color = now_[1]
		var ways := now_.slice(2)
		while t.get_child_count() < ways.size() * 3:
			for k in 3:
				var m := _piece(mesh("rod"), _mat("ray"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c)
				m.top_level = true
				m.layers = OVER
				m.set_instance_shader_parameter("a1", 1.0 if k == 0 else 0.0)
				t.add_child(m)
		t0[0] -= delta
		var from := Stage.where(q)
		for i in ways.size():
			var d: Vector2 = ways[i][0]
			var end := from + d * (ways[i][1] as float)
			for k in 3:
				var m := t.get_child(i * 3 + k) as MeshInstance3D
				span(m, from + d * 30.0, 42.0, end, 38.0, w * [0.34, 0.85, 1.35][k] * (1.0 + 0.08 * sin(Time.get_ticks_msec() * 0.03 + k)))
				m.set_instance_shader_parameter("a2", (ways[i][1] as float) * U)
			if t0[0] <= 0.0:
				sparks(end, 38.0, 7, 70.0, c.lightened(0.3), -d, 0.3)
				flash(end, 38.0, w * 0.55, c, 0.12)
				sparks(from + d * (ways[i][1] as float) * randf(), 38.0, 3, 40.0, c, d, 0.3)
				stage.spark(end, c, 190.0, 2.0, 0.1)
		if t0[0] <= 0.0: t0[0] = 0.06)

## A breath of fire along d, r px far, so many degrees wide.
func flame(p: Vector2, d: Vector2, r: float, arc: float, col: Color) -> void:
	var many := maxi(ceili(arc / 52.0), 1)
	for i in many:
		var way := d.rotated(deg_to_rad(arc) * ((i + 0.5) / many - 0.5) * 0.86)
		_emit("breath", p + way * 26.0, 34.0, 26, r, Color(col, 0.55), way, 0.5)
		smoke(p + way * r * 0.8, 40.0, 3, r * 0.4, Color(0.12, 0.09, 0.08, 0.35), 0.9)
		sparks(p + way * r * 0.3, 34.0, 12, r * 0.9, Color(1.0, 0.7, 0.3), way, 0.5)
		stage.spark(p + way * r * 0.6, col, r * 1.5, 3.2, 0.25)
	if arc < 200.0: cracks(p + d * r * 0.62, r * 0.42, col, 1.6)
	else: cracks(p, r * 0.9, col, 1.6)

## Bands of light winding up round someone, a thin shaft in their midst, and the air and stones shaken off him.
func pillar(p: Vector2, r: float, col: Color, sec: float = 0.7) -> void:
	column(p, r * 2.4, 460.0, col, sec * 1.25)
	wisp(p, 50.0, r * 1.9, col, sec * 1.2)
	for i in 2:
		var wide := r * (1.15 - 0.45 * i)
		var n := _put(mesh("ribbon"), _mat("ribbon"), p, 0.0, sec * 1.3, func(m: MeshInstance3D, k: float) -> void:
			_k(m, k)
			var tall := high(300.0 - 60.0 * i)
			m.rotation.y = (k * 5.0 + i * 1.3) * (1.0 - 2.0 * i)
			m.position = Stage.at(p, 0.0) + Vector3(0, tall * 0.5, 0)
			m.scale = Vector3(wide * U, tall, wide * U), col)
		n.set_instance_shader_parameter("a1", i * 0.37)
	wall(p, r * 1.4, 60.0, col.lerp(Color(0.5, 0.45, 0.4), 0.6), sec, 0.3)
	rubble(p, 8, r * 1.8, 4.0)
	sparks(p, 20.0, 26, r * 2.4, col, Vector2.ZERO, 0.6)
	stage.spark(p, col, r * 6.0, 4.0, sec)

# --- what lies about someone for a while ---------------------------------------------------------------------------
## One frame for all of them: hub rides on who, grows in, and goes when on() says so. tick(delta) while it is there.
func _worn(who: Node2D, hub: Node3D, up: float, on: Callable, tick: Callable, gone: Callable = Callable()) -> Node3D:
	var t0 := [0.0]
	return ride(who, hub, up, func(t: Node3D, q: Node2D, delta: float) -> void:
		t0[0] = move_toward(t0[0], 1.0 if on.call() else 0.0, delta * 3.5)
		if t0[0] <= 0.0 and not on.call():
			if gone.is_valid(): gone.call(q)
			return t.queue_free()
		t.scale = Vector3.ONE * maxf(t0[0], 0.01)
		tick.call(q, delta))

## The avatar's: two great wings of black feathers, ember at their roots, and dark fire off his back.
func wings(who: Node2D, col: Color, on: Callable) -> void:
	var hub := Node3D.new()
	var black := _stuff(Color(0.06, 0.035, 0.05), 0.0, 0.6)
	var ember := _stuff(col.lerp(Color(1.0, 0.25, 0.1), 0.4), 1.5, 0.5)
	var both: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(side * 0.06, 0, -0.05)
		wing.add_child(_piece(mesh("wing"), ember, Vector3(0, -0.012, -0.03), Vector3(side * 0.715, 0.72, 0.7)))      # it glows along its edge
		wing.add_child(_piece(mesh("wing"), black, Vector3.ZERO, Vector3(side * 0.66, 0.66, 0.7)))
		hub.add_child(wing)
		both.append(wing)
	var c := [0.0, 0.0]
	_worn(who, hub, 62.0, on, func(q: Node2D, delta: float) -> void:
		c[0] += delta
		for i in 2: both[i].rotation = Vector3(-0.3, (0.35 + 0.28 * sin(c[0] * 5.0)) * (1.0 if i == 0 else -1.0), 0)
		c[1] -= delta
		if c[1] > 0.0: return
		c[1] = 0.06
		smoke(q.global_position + Vector2(randf_range(-22, 22), 0), randf_range(20.0, 90.0), 2, 30.0, Color(0.05, 0.03, 0.05, 0.6), 0.8)
		fire(q.global_position + Vector2(randf_range(-26, 26), 0), randf_range(6.0, 70.0), 2, 22.0, col, 0.5))
	for m in hub.find_children("*", "GeometryInstance3D", true, false): (m as GeometryInstance3D).layers = 1      # behind him
	pillar(who.global_position, 60.0, col, 0.9)
	impact(who.global_position, 170.0, col)

## A charge on the floor, its fuse burning down for sec.
func charge(p: Vector2, sec: float, col: Color) -> void:
	var hub := Node3D.new()
	hub.add_child(_piece(mesh("ball"), _stuff(Color(0.12, 0.1, 0.11), 0.0, 0.35, 0.8), Vector3(0, 0.13, 0), Vector3.ONE * 0.15))
	hub.add_child(_halo(0.3, col))
	_show(hub, sec, func(n: Node3D, k: float) -> void:
		n.position = Stage.at(p, 0.0)
		n.scale = Vector3.ONE * (1.0 + 0.25 * k + 0.12 * sin(k * k * 60.0))
		sparks(p, 28.0, 2, 26.0, col, Vector2.ZERO, 0.25))

## A cloak of shadow: it hangs about his shoulders, pools at his feet and trails after him (Player darkens him in it).
func cloak(who: Node2D, col: Color, on: Callable) -> void:
	var hub := Node3D.new()
	hub.add_child(Auras.band(self, 50.0, 4.0, col, 0.8, 7, 1.4))
	var c := [0.0]
	_worn(who, hub, 0.0, on, func(q: Node2D, delta: float) -> void:
		hub.rotation.y += delta * 2.2
		c[0] -= delta
		if c[0] > 0.0: return
		c[0] = 0.05
		for i in 2: smoke(q.global_position + Vector2(randf_range(-30, 30), randf_range(-6, 10)), randf_range(2.0, 34.0) if i == 0 else randf_range(30.0, 80.0), 3 - i, 34.0, Color(0.035, 0.035, 0.06, 0.62 - 0.25 * i), 0.9)
		sparks(q.global_position, randf_range(10.0, 80.0), 1, 30.0, col, Vector2.ZERO, 0.5))
	for m in hub.find_children("*", "GeometryInstance3D", true, false): (m as GeometryInstance3D).layers = 1
	ring(who.global_position, 90.0, col, 0.35)

## Night gathers where he stands: it closes in, and hangs about him.
func dark(who: Node2D, col: Color, on: Callable) -> void:
	inhale(who.global_position, 170.0, col, 0.35)
	for i in 10: smoke(who.global_position + Vector2.from_angle(TAU * i / 10.0) * 44.0, 24.0, 3, 60.0, Color(0.03, 0.03, 0.05, 0.75), 1.5)
	var c := [0.0]
	_worn(who, Node3D.new(), 0.0, on, func(q: Node2D, delta: float) -> void:
		c[0] -= delta
		if c[0] > 0.0: return
		c[0] = 0.08
		smoke(q.global_position + Vector2(randf_range(-34, 34), randf_range(-8, 10)), randf_range(4.0, 80.0), 2, 40.0, Color(0.03, 0.03, 0.05, 0.6), 1.1)
		sparks(q.global_position, 40.0, 1, 60.0, col, Vector2.ZERO, 0.6))

## Stones out of the floor that turn about him like a wall, and fall when it is over.
func rocks(who: Node2D, col: Color, on: Callable) -> void:
	var hub := Node3D.new()
	var stone := _stuff(Color(0.36, 0.31, 0.26).lerp(col, 0.12), 0.0)
	for q in 2:
		var row := Node3D.new()
		row.position.y = high([24.0, 62.0][q])
		for i in 7 - q:
			var a := TAU * i / (7.0 - q)
			row.add_child(_piece(mesh("rock"), stone, Vector3(cos(a), 0, sin(a)) * [56.0, 48.0][q] * U, Vector3(0.1, 0.125, 0.08) * randf_range(0.8, 1.3), Vector3(randf() * 3.0, randf() * 3.0, 0)))
		hub.add_child(row)
	rubble(who.global_position, 16, 90.0, 6.0)
	ring(who.global_position, 100.0, col, 0.35)
	_worn(who, hub, 0.0, on, func(q: Node2D, delta: float) -> void:
		for i in 2: (hub.get_child(i) as Node3D).rotation.y += delta * [1.5, -1.9][i]
		if randf() < delta * 7.0: rubble(q.global_position, 1, 60.0, 4.0),
		func(q: Node2D) -> void: rubble(q.global_position, 18, 100.0, 7.0))

## The oath not to die: a crown of red thorns turns about his feet until death has come for it.
func vow(who: Node2D, col: Color, on: Callable) -> Node3D:
	var hub := Node3D.new()
	var thorn := _stuff(col.darkened(0.25), 0.9, 0.35)
	for i in 10:
		var a := TAU * i / 10.0
		hub.add_child(_piece(mesh("spike"), thorn, Vector3(cos(a), 0.05, sin(a)) * 56.0 * U, Vector3(0.05, 0.2, 0.05), Vector3(sin(a) * 0.6, 0, -cos(a) * 0.6)))
	hub.add_child(Auras.band(self, 56.0, 4.0, col, 0.9, 10, 1.6))
	var out := _worn(who, hub, 1.0, on, func(q: Node2D, delta: float) -> void:
		hub.rotation.y -= delta * 0.9
		if randf() < delta * 5.0: sparks(q.global_position + Vector2.from_angle(randf() * TAU) * 50.0 * Vector2(1, 0.7), 6.0, 2, 40.0, col, Vector2.ZERO, 0.8))
	for m in hub.find_children("*", "GeometryInstance3D", true, false): (m as GeometryInstance3D).layers = 1
	return out

## Two walls of earth stand up on either side of p and clap together after sec.
## A boss is dead: what held him together goes, blow after blow, and last of all a shaft of light.
func finale(p: Vector2, col: Color) -> void:
	explode(p, 170.0, col)
	var tw := create_tween()
	for i in 6:
		tw.tween_interval(0.13)
		tw.tween_callback(func() -> void: explode(p + Vector2(randf_range(-150, 150), randf_range(-100, 70)), randf_range(60.0, 110.0), col, 0.5))
	tw.tween_callback(func() -> void:
		pillar(p, 150.0, col, 1.5)
		for r in 3: ring(p, 180.0 + 130.0 * r, col, 0.5 + 0.2 * r)
		cracks(p, 300.0, col, 6.0)
		stage.spark(p, col, 900.0, 9.0, 1.4))

## A boulder torn out at a and thrown to b.
func boulder(a: Vector2, b: Vector2, sec: float) -> void:
	var n := Node3D.new()
	n.add_child(_piece(mesh("rock"), _stuff(Color(0.24, 0.21, 0.19), 0.0, 0.95), Vector3.ZERO, Vector3.ONE * 0.3))
	rubble(a, 8, 40.0, 6.0)
	_show(n, sec, func(q: Node3D, k: float) -> void:
		q.position = Stage.at(a.lerp(b, k), 60.0 * (1.0 - k) + 190.0 * sin(PI * k))
		q.rotation = Vector3(k * 7.0, k * 3.0, 0.0))

func slabs(p: Vector2, r: float, d: Vector2, col: Color, sec: float) -> void:
	var side := d.orthogonal()
	var stone := _stuff(Color(0.34, 0.28, 0.22).lerp(col, 0.28), 0.0)
	var hub := Node3D.new()
	for i in 2:
		var wall_ := Node3D.new()
		for q in 6: wall_.add_child(_piece(mesh("rock"), stone, Vector3((q - 2.5) * r * U * 0.32, high(r * (0.14 + 0.1 * (q % 2))), randf_range(-0.05, 0.05)), Vector3(r * U * 0.2, high(r * (0.34 + 0.16 * (q % 2))), r * U * 0.15), Vector3(randf_range(-0.15, 0.15), q * 1.3, randf_range(-0.2, 0.2))))
		hub.add_child(wall_)
	var long := sec + 0.5
	_show(hub, long, func(n: Node3D, k: float) -> void:
		var q := clampf(k * long / sec, 0.0, 1.0)
		for i in 2:
			var w := n.get_child(i) as Node3D
			w.position = Stage.at(p + side * (1.0 if i == 0 else -1.0) * r * lerpf(1.25, 0.2, q * q), -high(r) * 40.0 * maxf(k - 0.75, 0.0) * 4.0)
			w.rotation.y = turn(d)
			w.scale = Vector3(1, clampf(q * 2.2, 0.01, 1.0) * (1.0 - smoothstep(0.7, 1.0, k)) + 0.01, 1))
	cracks(p, r, col, 1.6)
	rubble(p, 8, r, 5.0)
