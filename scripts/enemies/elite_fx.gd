class_name EliteFx
extends RefCounted
## What elites look like and what their powers are made of: the burning sign under each, in the colours of all it can do; what circles it, its strongest three
## powers each by a body of their own; and the rays, pools, maelstroms and shields those powers throw. Only looks: where and when it hurts is the Hazard's.
## The stuffs are Spells' (CODES: the same head, the same four numbers), made and warmed up with its own.

const RIM: Dictionary = {"leader": Color(1.0, 0.7, 0.2), "champion": Color(0.3, 0.55, 1.0), "guard": Color(0.85, 0.42, 0.18)}

const CODES: Dictionary = {
	# the sign under an elite: a ring of letters on fire, and within it the colours of its powers, wound into one another. a1: how many, a2: how bright; size.x: how wide its rim
	"sigil": ["blend_add", """instance uniform vec4 c1 : source_color = vec4(0.0);
instance uniform vec4 c2 : source_color = vec4(0.0);
instance uniform vec4 c3 : source_color = vec4(0.0);
instance uniform vec4 c4 : source_color = vec4(0.0);
varying vec2 p;
void vertex() { p = VERTEX.xz * 1.25; }
float ln(float d, float w) { return smoothstep(w, w * 0.2, abs(d)); }
vec3 hue(float i) { float n = max(a1, 1.0); float j = mod(i, n); return j < 1.0 ? c1.rgb : (j < 2.0 ? c2.rgb : (j < 3.0 ? c3.rgb : c4.rgb)); }
void fragment() {
	float r = length(p); if (r > 1.25) discard; float a = atan(p.y, p.x) / 6.2831853 + 0.5; float t = TIME * 0.09;
	float n = texture(noise, vec2(a * 2.0 + t, r * 0.45 - TIME * 0.16)).r; float n2 = texture(noise, vec2(a * 4.0 - t * 1.7, r * 0.9 - TIME * 0.33)).r;
	float lick = smoothstep(1.24, 0.92, r + (0.5 - n) * 0.34) * smoothstep(0.86, 0.95, r); float ring = ln(r - 0.93, 0.022) + 0.7 * ln(r - 0.74, 0.012);
	float cell = (a + t * 0.6) * 22.0; float u = fract(cell) - 0.5; float v = (r - 0.835) / 0.075; float h = fract(sin(mod(floor(cell), 22.0) * 91.7) * 437.5); float h2 = fract(h * 7.13);
	float sign_ = clamp(ln(u + 0.12, 0.07) * step(0.25, h) + ln(u * 0.8 + v * 0.28 * (h2 > 0.5 ? 1.0 : -1.0) - 0.04, 0.07) + ln(v - (h2 - 0.5) * 1.2, 0.16) * step(abs(u), 0.25) * step(h, 0.7), 0.0, 1.0) * step(abs(v), 0.9);
	float s = (a - t + r * 0.42 + (n - 0.5) * 0.12) * max(a1, 1.0); vec3 own = mix(hue(floor(s)), hue(floor(s) + 1.0), smoothstep(0.55, 1.0, fract(s)));
	float arm = smoothstep(0.38, 0.78, n * 0.55 + n2 * 0.55) * smoothstep(0.98, 0.7, r) * smoothstep(0.05, 0.4, r); float beat = 0.82 + 0.18 * sin(TIME * 2.6 - r * 5.0);
	vec3 c = col.rgb * (ring * (0.7 + 0.8 * n) + sign_ * (0.5 + 0.9 * n2) + lick * n2 * 1.5) + own * (arm * 1.05 + 0.1 * smoothstep(1.0, 0.3, r)) * beat + mix(own, vec3(1.0), 0.6) * pow(arm, 4.0) * 0.35;
	ALBEDO = c; ALPHA = clamp(a2, 0.0, 1.0) * (1.0 - k);
}"""],
	# a maelstrom over the floor: everything runs to its middle, and there is nothing there. k: how near it is to closing
	"maelstrom": ["blend_premul_alpha", """varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	float r = length(p); if (r > 1.0) discard; float a = atan(p.y, p.x) / 6.2831853 + 0.5; float in_ = pow(r, 0.55);
	float n = texture(noise, vec2(a * 3.0 + in_ * 2.6 - TIME * 0.5, in_ * 1.1 + TIME * 0.75)).r; float n2 = texture(noise, vec2(a * 6.0 + in_ * 4.4 - TIME * 0.9, in_ * 2.3 + TIME * 1.3)).r;
	float arm = smoothstep(0.44, 0.8, n * 0.6 + n2 * 0.5); float thread = smoothstep(0.62, 0.8, n2) * arm; float heart = smoothstep(0.26, 0.1, r); float rim = exp(-pow((r - 0.965) / 0.018, 2.0)) * (0.5 + n2);
	float event = exp(-pow((r - 0.2) / 0.035, 2.0)); float on = smoothstep(0.0, 0.14, k) * (0.55 + 0.45 * k); float edge = smoothstep(1.0, 0.72, r);
	vec3 c = col.rgb * (arm * (0.2 + 0.7 * n2) * edge + rim * 1.1) + mix(col.rgb, vec3(1.0), 0.6) * (thread * edge * 0.34 + event * 0.9);
	float dark = clamp(heart + (1.0 - r) * 0.55 * edge, 0.0, 0.96); ALBEDO = c * on * (1.0 - heart); ALPHA = dark * on;
}"""],
	# a ray of burning matter along a rod: torn at its sides, threads racing through it. a1: how thick the threads, a2: how long it is (units)
	"plasma": ["blend_premul_alpha", """void vertex() { float n = textureLod(noise, vec2(UV.x * 2.0, UV.y * a2 * 0.3 - TIME * 1.6), 0.0).r; VERTEX.xz *= 0.72 + 0.6 * n; }
void fragment() {
	float f = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0); float l = UV.y * a2;
	float n = texture(noise, vec2(UV.x * 1.0 + 0.2, l * 0.28 - TIME * 2.6)).r; float n2 = texture(noise, vec2(UV.x * 3.0 - TIME * 0.6, l * 0.8 - TIME * 4.4)).r;
	float torn = smoothstep(0.15, 0.75, f * 0.85 + (n - 0.5) * 0.9); float vein = smoothstep(0.055, 0.0, abs(n2 - 0.5)) * f; float core = pow(f, 14.0) * (0.35 + 0.9 * n);
	float ends = smoothstep(0.0, 0.03, UV.y) * smoothstep(0.5, 0.47, UV.y); vec3 deep = pow(col.rgb, vec3(1.6));
	vec3 c = deep * torn * (0.12 + 0.62 * n2 * n2) + col.rgb * vein * 0.75 + mix(col.rgb, vec3(1.0), 0.6) * core * 0.75;
	ALBEDO = c * ends * (1.0 - k); ALPHA = torn * 0.5 * ends * (1.0 - k);
}"""],
	# the light of a ray on the floor under it, and the scar it cuts. size: px either way
	"scorch": ["blend_premul_alpha", """instance uniform vec2 size = vec2(100.0);
varying vec2 q;
void vertex() { q = VERTEX.xz * size; }
void fragment() {
	float y = abs(q.y) / size.y; float ends = smoothstep(0.0, 26.0, size.x - abs(q.x)); float n = texture(noise, q / 210.0 + vec2(0.0, TIME * 0.06)).r; float n2 = texture(noise, q / 64.0).r;
	float cut = smoothstep(0.2, 0.05, y + (n2 - 0.5) * 0.16); float air = exp(-y * y * 5.0) * (0.35 + 0.6 * n); float ember = smoothstep(0.62, 0.78, n2) * exp(-y * y * 9.0);
	ALBEDO = (col.rgb * air * 0.5 + col.rgb * ember * 0.8 + mix(col.rgb, vec3(1.0, 0.9, 0.7), 0.5) * cut * 0.7) * ends * (1.0 - k); ALPHA = (cut * 0.7 + exp(-y * y * 12.0) * 0.35) * ends * (1.0 - k);
}"""],
	# a pool of plague: thick, slick, seething with blisters. k: its age
	"plague": ["blend_premul_alpha", """varying vec2 p;
vec2 h2(vec2 q) { q = vec2(dot(q, vec2(127.1, 311.7)), dot(q, vec2(269.5, 183.3))); return fract(sin(q) * 43758.5453); }
void vertex() { p = VERTEX.xz; }
void fragment() {
	float r = length(p); if (r > 1.0) discard; float a = atan(p.y, p.x); float n = texture(noise, p * 0.5 + a1).r; float ray = texture(noise, vec2(a * 0.48 + a1, a1)).r;
	float grown = 1.0 - pow(1.0 - min(k * 9.0, 1.0), 3.0); float edge = (0.86 + (ray - 0.5) * 0.32 + (n - 0.5) * 0.12) * grown; float d = edge - r; float in_ = smoothstep(0.0, 0.03, d); if (in_ <= 0.0) discard;
	vec2 w = vec2(texture(noise, p * 0.9 + TIME * 0.05).r, texture(noise, p * 0.9 - TIME * 0.04 + 0.4).r) - 0.5; vec2 q = p * 4.2 + w * 1.3; vec2 g = floor(q); vec2 f = fract(q); float blister = 0.0; float shine = 0.0; float ring = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); vec2 h = h2(g + o); float age = fract(TIME * (0.35 + 0.4 * h.y) + h.x * 7.0); vec2 v = o + 0.2 + 0.6 * h - f; float R = 0.42 * sqrt(age) * (0.5 + 0.5 * h.x); float l = length(v); blister += smoothstep(R, R * 0.6, l) * (1.0 - age) * step(0.35, h.y); ring += smoothstep(0.05, 0.0, abs(l - R)) * (1.0 - age) * step(0.35, h.y); shine += smoothstep(0.09, 0.0, length(v + vec2(R * 0.35, R * 0.4))) * (1.0 - age) * step(0.35, h.y); }
	float swirl = smoothstep(0.42, 0.72, texture(noise, p * 1.3 + w * 0.7 + TIME * 0.03).r); float rim = exp(-d * 16.0); vec3 deep = pow(col.rgb, vec3(1.8));
	vec3 c = deep * (0.10 + 0.32 * swirl) + col.rgb * (rim * 0.55 + ring * 0.5 + blister * 0.28) + vec3(0.9, 1.0, 0.8) * shine * 0.55; float gone = 1.0 - smoothstep(0.88, 1.0, k);
	ALBEDO = c * in_ * gone; ALPHA = in_ * 0.78 * gone;
}"""],
	# a shield: plates of light set edge to edge, a shimmer running over them. a2: how strong
	"aegis": ["blend_add, cull_back", """varying vec3 o;
void vertex() { o = VERTEX; }
float hex(vec2 q) { q = abs(q); return max(dot(q, vec2(0.5, 0.8660254)), q.x); }
void fragment() {
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0); vec2 u = vec2(atan(o.z, o.x) * 2.2, o.y * 2.6) * 1.9 + vec2(TIME * 0.12, 0.0); vec2 s = vec2(1.0, 1.7320508); vec2 g1 = mod(u, s) - s * 0.5; vec2 g2 = mod(u - s * 0.5, s) - s * 0.5; vec2 g = dot(g1, g1) < dot(g2, g2) ? g1 : g2; vec2 id = u - g;
	float e = 0.5 - hex(g); float seam = smoothstep(0.075, 0.0, e); float h = fract(sin(dot(floor(id * 2.0), vec2(12.98, 78.2))) * 43758.5); float lit_ = smoothstep(0.75, 1.0, sin(TIME * 2.4 + h * 6.28)); float run = exp(-pow((o.y - 1.0 + mod(TIME * 0.9, 2.6)) * 4.5, 2.0)); float rim = pow(1.0 - f, 2.4);
	ALBEDO = col.rgb * (seam * 0.8 + lit_ * 0.28 + run * 0.6) + mix(col.rgb, vec3(1.0), 0.6) * (rim * 0.45 + seam * run * 0.9); ALPHA = clamp((rim * 0.8 + seam * 0.35 + lit_ * 0.12 + run * 0.35 + 0.05) * a2, 0.0, 1.0);
}"""],
	# thick air over the floor: ripples that run inward, no line that could be taken for an edge. a2: how strong
	"stillness": ["blend_add", """varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	float r = length(p); if (r > 1.0) discard; float a = atan(p.y, p.x) / 6.2831853 + 0.5; float n = texture(noise, vec2(a * 2.0, r * 0.4 + TIME * 0.05)).r; float n2 = texture(noise, vec2(a * 5.0 + TIME * 0.06, r * 1.5 + TIME * 0.12)).r;
	float wave_ = pow(0.5 + 0.5 * sin((r + (n - 0.5) * 0.12) * 40.0 + TIME * 2.6), 6.0); float rim = smoothstep(0.80, 0.965, r) * smoothstep(1.0, 0.972, r);
	ALBEDO = col.rgb * (wave_ * 0.3 * n2 * r + rim * 0.55 * n2 * n2 + 0.035 * n); ALPHA = a2;
}"""],
	# a black sun: nothing, in a crown of fire. It faces the eye. a1: a seed
	"eclipse": ["blend_premul_alpha", """void fragment() {
	vec2 q = (UV - 0.5) * 2.0; float r = length(q); if (r > 1.0) discard; float a = atan(q.y, q.x) / 6.2831853 + 0.5; float n = texture(noise, vec2(a * 3.0 + a1, r * 0.5 - TIME * 0.5)).r; float n2 = texture(noise, vec2(a * 6.0, r - TIME * 0.9)).r;
	float disc_ = smoothstep(0.45, 0.42, r); float crown = smoothstep(0.42, 0.47, r) * pow(clamp(1.0 - (r - 0.42) / (0.2 + 0.5 * n), 0.0, 1.0), 1.6); float edge = exp(-pow((r - 0.45) / 0.03, 2.0));
	ALBEDO = (col.rgb * crown * (0.5 + 1.2 * n2) + mix(col.rgb, vec3(1.0, 0.85, 0.7), 0.6) * edge * 0.9) * (1.0 - k); ALPHA = clamp(disc_ + crown * 0.35, 0.0, 1.0) * (1.0 - k);
}"""],
}

static func _disc(sp: Spells, kind: String, r: float, c: Color) -> MeshInstance3D:
	return sp._piece(Spells.mesh("disc"), Spells._mat(kind, false), Vector3.ZERO, Spells.flat(r), Vector3.ZERO, c)

# --- on its body ---------------------------------------------------------------------------------------------------
## The powers that have a body of their own, the most telling first; an elite shows three of them, one of a leader's guard one. All of them burn in its sign.
const SHOWN: Array[String] = ["doom", "jailer", "tethering", "mortar", "starfall", "tidal", "ringing", "reaper", "bonestorm", "cyclone", "walling", "arcane", "teleporter", "doors", "vampiric", "blighted", "toxic", "unstoppable", "hardened", "hurling", "ground", "swift", "illusion", "gravecall", "dread"]

static func sign(kit: EliteKit, sp: Spells) -> MeshInstance3D:
	var foe := kit.foe
	var rim: Color = RIM.get(foe.kind, Color(1.0, 0.35, 0.2))
	var s := _disc(sp, "sigil", foe.hit_radius * (4.6 if foe.elite or foe is Boss else 3.0), rim)
	s.position.y = Spells.high(1.8)      # clear of the paving
	s.set_instance_shader_parameter("a1", float(mini(kit.powers.size(), 4)))
	s.set_instance_shader_parameter("a2", 1.0 if foe.elite or foe is Boss else 0.6)
	for i in mini(kit.powers.size(), 4): s.set_instance_shader_parameter("c%d" % (i + 1), kit._col(kit.powers[i]))
	return s

## [node, what moves it (node, time, its foe)] for each power that shows.
static func bodies(kit: EliteKit, sp: Spells) -> Array:
	var out: Array = []
	var r := kit.foe.hit_radius
	for p in SHOWN.filter(func(q: String) -> bool: return kit.powers.has(q)).slice(0, 3 if kit.foe.elite or kit.foe is Boss else 1):
		var c := kit._col(p)
		var n := Node3D.new()
		var move := Callable()
		var circling := func(many: int, wide: float, up: float, speed: float, tall: float = 0.0) -> Callable:
			return func(t: Node3D, tt: float) -> void:
				for i in many:
					var a := TAU * i / many + tt * speed
					var q := t.get_child(i) as Node3D
					var turned := q.rotation
					Auras._orbit(q, a, wide, up + tall * sin(tt * 1.7 + i * 2.1))
					if tall != 0.0: q.rotation = turned + Vector3(0.02, 0.03, 0.01)
		match p:
			"doom", "ground":
				if p == "doom":
					var e := sp._piece(Spells._sheet(), Spells._mat("eclipse"), Vector3.ZERO, Vector3.ONE * r * 0.05, Vector3.ZERO, c)
					n.add_child(e)
					move = func(t: Node3D, tt: float) -> void:
						t.position.y = Spells.high(r * 6.4 + 3.0 * sin(tt * 2.0))
						(t.get_child(0) as Node3D).basis = Basis.from_euler(Vector3(-Stage.PITCH, 0, 0)) * Basis.from_scale(Vector3.ONE * r * 0.05 * (1.0 + 0.06 * sin(tt * 3.0)))
				else: n.add_child(Auras.breath(sp, "fire", c, r * 1.5, 12, 0.6))
			"jailer", "tethering":      # his chains go round him, waiting
				for i in 14: n.add_child(sp._piece(ChainFx.link(), ChainFx.iron(c), Vector3.ZERO, Vector3(0.2, 0.17, 0.17)))
				move = func(t: Node3D, tt: float) -> void:
					for i in 14:
						var a := TAU * i / 14.0 + tt * 0.9
						var q := t.get_child(i) as Node3D
						Auras._orbit(q, a, r * 1.55, r * 2.1 + r * 0.5 * sin(a * 2.0 + tt))
						q.basis = Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5 * (i % 2)) * Basis.from_scale(Vector3(0.2, 0.17, 0.17))
			"mortar", "starfall", "tidal":
				for i in 3:
					var o := HazardBody.orb(sp, 7.0 if p == "mortar" else 8.0, c)
					n.add_child(o)
				move = circling.call(3, r * 1.5, r * 5.2, 2.3, 5.0)
			"reaper":
				for i in 2:
					var w := HazardBody._axe(sp, 17.0)
					w.rotation = Vector3(PI * 0.5, 0, 0)
					n.add_child(w)
				move = circling.call(2, r * 1.9, r * 2.6, 3.1, 4.0)
			"bonestorm":
				for i in 7: n.add_child(sp._piece(Spells.mesh("spike"), Spells._stuff(HazardBody.GROWN.bone, 0.0, 0.7), Vector3.ZERO, Vector3(0.3, 0.42, 0.3), Vector3(0.4, 0, 0.3)))
				move = circling.call(7, r * 1.75, r * 1.6, -1.5, 5.0)
			"cyclone", "hurling":
				n.add_child(HazardBody.funnel(sp, c))
				move = func(t: Node3D, tt: float) -> void: HazardBody.gyre(t.get_child(0) as Node3D, tt, r * 2.1, r * (3.4 if p == "cyclone" else 1.5), 0.55)
			"walling", "unstoppable", "hardened":
				for i in 6: n.add_child(sp._piece(Spells.mesh("block" if p == "walling" else "rock"), sp._rock() if p != "hardened" else Spells._stuff(Color(0.4, 0.04, 0.03), 0.5, 0.3), Vector3.ZERO, Vector3(0.13, 0.08, 0.1) if p == "walling" else Vector3.ONE * (0.07 + 0.02 * (i % 3)), Vector3(i, i * 2.0, 0)))
				move = circling.call(6, r * 1.8, r * 1.1, 0.8, 7.0)
			"arcane", "ringing":
				n.add_child(_disc(sp, "glyph", r * 1.5, c))
				(n.get_child(0) as MeshInstance3D).set_instance_shader_parameter("a2", 1.6)
				Spells._k(n.get_child(0), 0.3)
				move = func(t: Node3D, tt: float) -> void:
					t.position.y = Spells.high(r * 5.6)
					t.rotation = Vector3(0.35 * sin(tt), 0, 0.35 * cos(tt * 0.8))
			"doors":
				n.add_child(_disc(sp, "swirl", r * 1.4, c))
				Spells._k(n.get_child(0), 0.5)
				move = func(t: Node3D, _tt: float) -> void:
					t.position = Vector3(0, Spells.high(r * 2.6), -0.35)
					t.rotation.x = 1.1
			"vampiric":      # drops of blood that rise into it
				for i in 7: n.add_child(sp._piece(Spells.mesh("rock"), Spells._stuff(Color(0.5, 0.0, 0.02), 0.5, 0.08), Vector3.ZERO, Vector3.ONE * 0.05))
				move = func(t: Node3D, tt: float) -> void:
					for i in 7:
						var h := fposmod(tt * 0.5 + i * 0.31, 1.0)
						var q := t.get_child(i) as Node3D
						Auras._orbit(q, i * 2.4 + h * 3.0, r * 2.2 * (1.0 - h * h), r * 4.0 * h)
						q.scale = Vector3(0.05, 0.075, 0.05) * sin(h * PI) * 1.3
			"swift":
				for i in 5: n.add_child(sp._piece(Spells.mesh("tail"), Spells._mat("tail"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c))
				move = func(t: Node3D, _tt: float) -> void:
					var v := kit.foe.velocity
					t.visible = v.length() > 60.0
					if not t.visible: return
					for i in 5: Spells.span(t.get_child(i) as MeshInstance3D, Vector2(0, -r * 0.6) + v.normalized().orthogonal() * r * 0.42 * (i - 2) , r * (0.8 + 0.7 * ((i * 2) % 5)), Vector2(0, -r * 0.6) + v.normalized().orthogonal() * r * 0.42 * (i - 2) - v.normalized() * minf(v.length() * 0.45, 130.0), r * (0.8 + 0.7 * ((i * 2) % 5)), 7.0)
			"blighted", "toxic": n.add_child(Auras.breath(sp, "smoke", Color(c.r * 0.45, c.g * 0.5, c.b * 0.4, 0.5), r * 1.5, 14, 1.3))
			"teleporter", "illusion": n.add_child(Auras.breath(sp, "smoke", Color(c.r * 0.4, c.g * 0.3, c.b * 0.55, 0.45), r * 1.3, 11, 0.9))
			_: continue
		for q in n.get_children():
			if q is GPUParticles3D: (q as Node3D).position = Vector3(0, Spells.high(r * (1.0 if p != "ground" else 0.5)), 0)
		out.append([n, move])
	return out

## It wakes: the floor cracks, its colours stand over it for a moment, so that nobody overlooks it.
static func rise(foe: Enemy, sp: Spells) -> void:
	var c: Color = RIM.get(foe.kind, Color.WHITE)
	var p := foe.global_position + Vector2(0, foe.hit_radius)
	if foe.kind == "guard": return sp.ring(p, 70.0, c, 0.4)
	sp.pillar(p, foe.hit_radius * 1.5, c, 0.8)
	sp.cracks(p, foe.hit_radius * 5.0, c, 2.6)
	sp.ring(p, foe.hit_radius * 9.0, c, 0.6)

## It falls: whatever it had in it goes up, one colour after the other.
static func end(foe: Enemy, sp: Spells) -> void:
	var c: Color = RIM.get(foe.kind, Color.WHITE)
	var p := foe.global_position + Vector2(0, foe.hit_radius * 0.6)
	var cols: Array = foe.kit.powers.map(func(q: String) -> Color: return foe.kit._col(q)) if foe.kit != null else []
	sp.explode(p, 110.0 if foe.kind == "leader" else 80.0, c, 1.2)
	sp.column(p, 120.0, 560.0, c, 1.0)
	for i in mini(cols.size(), 4):
		sp.wisp(p + Vector2.from_angle(TAU * i / 4.0) * 26.0, 40.0 + 26.0 * i, 78.0, cols[i], 0.8 + 0.15 * i)
		sp.sparks(p, 30.0, 14, 230.0, cols[i], Vector2.from_angle(TAU * i / 4.0 - 0.8), 0.9)
	sp.rubble(p, 12, 120.0, 5.0)

# --- what its powers throw -----------------------------------------------------------------------------------------
## A pool of plague for as long as z lies there.
static func pool(z: Hazard, sp: Spells, c: Color, r: float) -> void:
	var sec := z.f("dur", 3.0)
	var d := _disc(sp, "plague", r * 1.08, c)
	var hub := Node3D.new()
	hub.add_child(d)
	var rest := [0.0]
	sp.ride(z, hub, 1.2, func(_t: Node3D, q: Node2D, delta: float) -> void:
		Spells._k(d, clampf((z.t - z.warn()) / sec, 0.0, 1.0))
		rest[0] -= delta
		if rest[0] > 0.0: return
		rest[0] = 0.16
		var at := q.global_position + Vector2.from_angle(randf() * TAU) * r * sqrt(randf()) * Vector2(0.85, 0.68)
		sp.smoke(at, 6.0, 2, r * 0.42, Color(c.r * 0.5, c.g * 0.55, c.b * 0.4, 0.3), 1.1)
		if randf() < 0.5: sp.sparks(at, 5.0, 3, 34.0, c.lightened(0.2), Vector2(0, -1), 0.4))
	d.layers = 1
	sp.stage.spark(z.global_position, c, r * 3.0, 2.4, 0.5)

## Rays as long as z burns: [from, to] each by ends(i). One of storm is lightning; the others are matter on fire.
static func rays(z: Hazard, sp: Spells, c: Color, n: int, w: float, ends: Callable) -> void:
	var hub := Node3D.new()
	for i in n:
		for q in 2: hub.add_child(sp._piece(Spells.mesh("rod"), Spells._mat("plasma"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c))
		hub.add_child(sp._piece(Spells.mesh("disc"), Spells._mat("scorch", false), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c))
	var spit := [0.0]
	sp.ride(z, hub, 0.0, func(t: Node3D, _q: Node2D, delta: float) -> void:
		t.position = Vector3.ZERO
		if z.kind == "line" and not z._ends(): return
		spit[0] -= delta
		var s := Stage.seen(z.t)
		var on := clampf((s - z.warn()) / 0.12, 0.05, 1.0) * clampf((z.warn() + z.f("dur", 1.0) - s) / 0.18, 0.05, 1.0)
		for i in n:
			var e: Array = ends.call(i)
			var a := e[0] as Vector2
			var b := e[1] as Vector2
			var long := a.distance_to(b)
			for q in 2:
				var m := t.get_child(i * 3 + q) as MeshInstance3D
				Spells.span(m, a, 24.0, b, 24.0, w * ([1.0, 1.7][q] as float) * on * (1.0 + 0.09 * sin(s * 31.0 + i)))
				m.basis = m.basis * Basis(Vector3.UP, s * (5.0 if q == 0 else -3.0))
				m.set_instance_shader_parameter("a2", long * Spells.U)
				Spells._k(m, 0.0 if q == 0 else 0.6)
			var f := t.get_child(i * 3 + 2) as MeshInstance3D
			f.layers = 1
			var size := Vector2(long * 0.5 + 20.0, w * 2.6)
			f.set_instance_shader_parameter("size", size)
			f.position = Stage.at((a + b) * 0.5, 1.6)
			f.basis = Basis(Vector3.UP, Spells.turn(b - a)) * Basis.from_scale(Vector3((Stage.at(a) - Stage.at(b)).length() * 0.5 + 0.2, 1.0, size.y * Spells.U / sin(Stage.PITCH)))
			if spit[0] <= 0.0:
				var at := a.lerp(b, randf())
				sp.sparks(at, 24.0, 5, 80.0, c.lightened(0.25), Vector2.ZERO, 0.4)
				sp.star(b, 22.0, w * 1.7, c, 0.14)
				sp.sparks(b, 24.0, 6, 80.0, c, (a - b).normalized(), 0.35)
				sp.stage.spark(at, c, 200.0, 1.8, 0.14)
		if spit[0] <= 0.0: spit[0] = 0.06)

## What stands where an arcane ray turns: a stone of light over its sign, for `sec` seconds.
static func sentry(p: Vector2, sp: Spells, c: Color, sec: float) -> void:
	sp.glyph(p, 48.0, c, sec)
	var eye := HazardBody.orb(sp, 13.0, c)
	eye.scale = Vector3.ONE * 0.01
	var hub := Node3D.new()
	hub.add_child(eye)
	for i in 4: hub.add_child(sp._piece(Spells.mesh("chunk"), Spells._stuff(c.darkened(0.35), 0.5, 0.2), Vector3.ZERO, Vector3(0.05, 0.13, 0.05)))
	for m in hub.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).layers = Spells.OVER
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hub.position = Stage.at(p, 26.0)
	sp._show(hub, sec, func(t: Node3D, k: float) -> void:
		var on := smoothstep(0.0, 0.08, k) * smoothstep(1.0, 0.94, k)
		eye.scale = Vector3.ONE * maxf(on, 0.01)
		for i in 4:
			var a := TAU * i / 4.0 + k * sec * 2.4
			(t.get_child(i + 1) as Node3D).position = Vector3(cos(a) * 0.3, 0.1 * sin(a * 2.0), sin(a) * 0.3) * on)

## Chains out of the floor, all to the middle: he stood there.
static func shackles(p: Vector2, r: float, sp: Spells, c: Color) -> void:
	for i in 5:
		var d := Vector2.from_angle(TAU * i / 5.0 + 0.4)
		for j in 6:
			sp._put(ChainFx.link(), ChainFx.iron(c), p, 0.0, 0.95, func(m: MeshInstance3D, k: float) -> void:
				var out := clampf(k * 6.0 - j * 0.12, 0.0, 1.0)
				var u := (j + 0.5) / 6.0
				var tight := smoothstep(0.05, 0.3, k)
				m.position = Stage.at(p + d * r * (1.0 - u * 0.86), (sin(u * PI * 0.62) * 46.0) * tight * out)
				m.basis = Basis(Vector3.UP, Spells.turn(d)) * Basis(Vector3(0, 0, 1), -0.7 * tight) * Basis(Vector3.RIGHT, PI * 0.5 * (j % 2)) * Basis.from_scale(Vector3(0.21, 0.18, 0.18) * maxf(out * (1.0 - smoothstep(0.8, 1.0, k)), 0.001)))
	sp.ring(p, r, c, 0.4)
	sp.glyph(p, r, c, 0.9)
	sp.rubble(p, 8, r, 4.0)
	sp.stage.spark(p, c, r * 3.0, 3.0, 0.4)
