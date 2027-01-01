class_name ChainFx
extends RefCounted
## The battle mage's chains, in 3D: forged links, dark at the hand and glowing through towards the end, where a hooked blade hangs. They crack like a whip (lash), fly out
## and pull him along (hook), or catch everyone around and draw them in (drag); behind the blade the air burns along the very way it went. And the life he drinks (drink).

static var _link: ArrayMesh
## One link: a ring drawn long, one unit from end to end along x.
static func link() -> ArrayMesh:
	if _link != null: return _link
	const ROUND := 14
	const THICK := 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ROUND:
		var a := TAU * i / ROUND
		var mid := Vector3(cos(a) * 0.42, 0, sin(a) * 0.24)
		var out := Vector3(cos(a) * 0.5, 0, sin(a)).normalized()
		for j in THICK:
			var b := TAU * j / THICK
			var n := out * cos(b) + Vector3.UP * sin(b)
			st.set_normal(n)
			st.add_vertex(mid + n * 0.1)
	for i in ROUND: for j in THICK:
		var q := [i * THICK + j, ((i + 1) % ROUND) * THICK + j, ((i + 1) % ROUND) * THICK + (j + 1) % THICK, i * THICK + (j + 1) % THICK]
		for k in [0, 1, 2, 0, 2, 3]: st.add_index(q[k])
	_link = st.commit()
	return _link

## The iron: dark, and lit from within along its cracks by the spell. How hot a link is stands in its custom data (r), or, for a piece by itself, in `warm`; UV.y 1 is a cutting edge.
const IRON := """shader_type spatial;
render_mode cull_disabled;
uniform vec3 hue : source_color = vec3(1.0, 0.4, 0.1);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
instance uniform float warm = 0.0;
varying float heat; varying vec3 at;
void vertex() { heat = clamp(INSTANCE_CUSTOM.r + warm, 0.0, 1.0); at = VERTEX; }
void fragment() {
	float n = texture(grain, at.xz * 1.7 + at.yx * 0.9 + vec2(heat * 0.7)).r;
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	float vein = smoothstep(0.62 - heat * 0.12, 0.74 - heat * 0.1, n + 0.04 * sin(TIME * 9.0 + at.x * 5.0));
	float edge = smoothstep(0.55, 1.0, UV.y);
	ALBEDO = mix(vec3(0.045, 0.04, 0.045), vec3(0.17, 0.15, 0.15), n * 0.45 + rim * 0.55);
	METALLIC = 0.55; ROUGHNESS = 0.36; SPECULAR = 0.7;
	vec3 hot = mix(hue, vec3(1.0, 0.95, 0.85), smoothstep(0.85, 1.0, heat) * vein * 0.5 + edge * 0.45);
	EMISSION = hot * (vein * heat * 2.2 + rim * heat * 0.55 + heat * heat * 0.16 + edge * (0.4 + heat) * 1.3);
}"""
static var _iron: Shader
static var _hot: Dictionary = {}
static func iron(c: Color) -> ShaderMaterial:
	var key := c.to_html(false)
	if not _hot.has(key):
		if _iron == null:
			_iron = Shader.new()
			_iron.code = IRON
		var m := ShaderMaterial.new()
		m.shader = _iron
		m.set_shader_parameter("hue", c)
		m.set_shader_parameter("grain", Spells.noise())
		_hot[key] = m
	return _hot[key]

static var _blade: ArrayMesh
## The hook at its end: a curved blade, one unit from its eye (at the origin) to its point, along x and bent towards +z. UV.y 1 along the edge.
static func blade() -> ArrayMesh:
	if _blade != null: return _blade
	const N := 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	for i in N + 1:
		var f := float(i) / N
		var mid := Vector3(f - 0.12 * sin(f * PI), 0.0, 0.46 * f * f - 0.1 * sin(f * PI))
		var way := Vector3(1.0 - 0.12 * PI * cos(f * PI), 0.0, 0.92 * f - 0.1 * PI * cos(f * PI)).normalized()
		var out := Vector3(way.z, 0.0, -way.x)      # away from the bend: the edge
		var wide := 0.05 + 0.2 * sin(clampf(f * 1.25 + 0.12, 0.0, 1.0) * PI) * (1.0 - 0.35 * f)
		if i == N: wide = 0.004
		rows.append([mid + out * wide, mid - out * wide * 0.55, 0.055 * (1.0 - f * 0.8)])
	for i in N:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for up: float in [1.0, -1.0]:
			var ea: Vector3 = a[0]
			var eb: Vector3 = b[0]
			var ma: Vector3 = (a[0] as Vector3).lerp(a[1], 0.62) + Vector3(0, up * (a[2] as float), 0)
			var mb: Vector3 = (b[0] as Vector3).lerp(b[1], 0.62) + Vector3(0, up * (b[2] as float), 0)
			for tri: Array in [[ea, eb, mb, 1.0, 1.0, 0.0], [ea, mb, ma, 1.0, 0.0, 0.0], [ma, mb, b[1], 0.0, 0.0, 0.0], [ma, b[1], a[1], 0.0, 0.0, 0.0]]:
				var n: Vector3 = ((tri[1] as Vector3) - (tri[0] as Vector3)).cross((tri[2] as Vector3) - (tri[0] as Vector3)).normalized()
				if n.y * up < 0.0: n = -n
				for q in 3:
					st.set_normal(n)
					st.set_uv(Vector2(float(i) / N, tri[3 + q]))
					st.add_vertex(tri[q])
	_blade = st.commit()
	return _blade

## The burning air behind the blade. UV.x: how long ago it passed (0 now, 1 gone), UV.y: 0 at the inner side, 1 where the point went.
const WAKE := """shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
uniform vec3 hue : source_color = vec3(1.0, 0.4, 0.1);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
instance uniform float voice = 1.0;
void fragment() {
	float n = texture(grain, vec2(UV.x * 0.9 - TIME * 0.7, UV.y * 0.8)).r;
	float n2 = texture(grain, vec2(UV.x * 2.6 - TIME * 1.6, UV.y * 1.9 + 0.4)).r;
	float old = UV.x;
	float torn = UV.y - 0.55 * old - 0.5 * (n - 0.45) - 0.3 * (n2 - 0.45);      // its inner side is flames, and it burns away from there
	float lick = smoothstep(0.3, 0.75, torn) * smoothstep(0.28, 0.6, n * 0.55 + n2 * 0.6);
	float rim = smoothstep(0.88, 0.95, UV.y) * smoothstep(1.0, 0.96, UV.y) * pow(1.0 - old, 1.5);
	rim *= mix(0.35, 1.0, smoothstep(0.4, 1.0, voice)); float body = lick * pow(1.0 - old, 1.1);
	ALBEDO = mix(hue * (0.5 + 1.2 * n2), vec3(1.0, 0.9, 0.72), clamp(rim * 0.9 + body * pow(1.0 - old, 5.0) * 0.6, 0.0, 1.0)) * mix(0.3, 1.35, smoothstep(0.35, 1.0, voice));
	ALPHA = clamp(body * 0.8 + rim, 0.0, 1.0) * smoothstep(0.0, 0.14, old) * voice * voice;
}"""
static var _wake: Shader
static var _wakes: Dictionary = {}
static func wake(c: Color) -> ShaderMaterial:
	var key := c.to_html(false)
	if not _wakes.has(key):
		if _wake == null:
			_wake = Shader.new()
			_wake.code = WAKE
		var m := ShaderMaterial.new()
		m.shader = _wake
		m.set_shader_parameter("hue", c)
		m.set_shader_parameter("grain", Spells.noise())
		_wakes[key] = m
	return _wakes[key]

## Draws it: was is where the inner side and the point of the blade have been, the newest last.
static func trail(im: ImmediateMesh, was: Array) -> void:
	im.clear_surfaces()
	if was.size() < 2: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in was.size():
		var old := 1.0 - float(i) / (was.size() - 1)
		for q in 2:
			im.surface_set_uv(Vector2(old, q))
			im.surface_add_vertex(was[i][q])
	im.surface_end()

## A chain of n links, laid afterwards (lay) along any line. The last child is what hangs at its end: the hooked blade, or (bare) nothing yet.
static func chain(sp: Spells, n: int, c: Color, bare: bool = false) -> Node3D:
	var hub := Node3D.new()
	var many := MultiMeshInstance3D.new()
	many.multimesh = MultiMesh.new()
	many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	many.multimesh.use_custom_data = true
	many.multimesh.mesh = link()
	many.multimesh.instance_count = n
	for i in n: many.multimesh.set_instance_custom_data(i, Color(0.12 + 0.88 * pow((i + 1.0) / n, 1.4), 0, 0))
	many.material_override = iron(c)
	many.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 40, 120))
	hub.add_child(many)
	var end := Node3D.new()
	if not bare:
		var hook_ := MeshInstance3D.new()
		hook_.mesh = blade()
		hook_.material_override = iron(c)
		hook_.set_instance_shader_parameter("warm", 0.75)
		hook_.scale = Vector3(0.62, 0.9, 0.62)
		end.add_child(hook_)
		end.add_child(sp._halo(0.17, c.darkened(0.35)))
	hub.add_child(end)
	return hub

## Lays it: at(f) is where it is, f of the way from the hand (0) to its end (1). side: which way the blade is bent.
static func lay(hub: Node3D, at: Callable, much: float = 1.0, side_: float = 1.0) -> void:
	var mm := (hub.get_child(0) as MultiMeshInstance3D).multimesh
	var n := mm.instance_count
	var was: Vector3 = at.call(0.0)
	var x := Vector3.RIGHT
	for i in n:
		var to: Vector3 = at.call((i + 1.0) / n)
		var way := to - was
		var long := maxf(way.length(), 0.001)
		x = way / long
		var side := x.cross(Vector3.UP)
		side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
		var b := Basis(x, side.cross(x), side) if i % 2 == 0 else Basis(x, side, x.cross(side))      # every other one stands on its edge
		var thick := (0.25 + 0.1 * i / n) * much
		mm.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(maxf(long * 1.42, 0.05), thick, thick)), (was + to) * 0.5))
		was = to
	var end := hub.get_child(1) as Node3D
	var flat := Vector3(x.x, 0, x.z)
	flat = flat.normalized() if flat.length() > 0.01 else Vector3.RIGHT
	end.transform = Transform3D(Basis(flat, Vector3.UP, flat.cross(Vector3.UP) * side_) * Basis.from_scale(Vector3.ONE * maxf(much, 0.01)), was)

## What its element does to the air and the floor where the blade passes.
static func bite(sp: Spells, at: Vector2, col: Color, d: Vector2) -> void:
	if col == SkillsData.FROST: sp.smoke(at, 20.0, 2, 26.0, Color(0.75, 0.9, 1.0, 0.3), 0.6)
	elif col == SkillsData.THUNDER: sp.beam(at, 26.0, at + Vector2.from_angle(randf() * TAU) * 52.0, 4.0, 5.0, col, 0.16, 22.0)
	elif col == SkillsData.ARCANE: sp.wisp(at, 24.0, 24.0, col, 0.35)
	else: sp.fire(at, 14.0, 5, 24.0, col, 0.5)
	sp.sparks(at, 16.0, 4, 56.0, col.lightened(0.3), d, 0.35)

## A chain cracks through arc degrees about p, d in the middle; all the way round it is two, one from each hand. side: 1 or -1, which way.
static func lash(sp: Spells, p: Vector2, d: Vector2, r: float, arc: float, col: Color, sec: float = 0.3, side: float = 0.0) -> void:
	if side == 0.0: side = 1.0 if randf() < 0.5 else -1.0
	var whole := arc >= 330.0
	sec *= 1.25
	for q in 2 if whole else 1:
		var way := d.rotated(PI * q)
		var wide := deg_to_rad(230.0 if whole else arc * 1.12)
		var hub := chain(sp, clampi(roundi(r / 10.0), 10, 30), col)
		var air := MeshInstance3D.new()
		var im := ImmediateMesh.new()
		air.mesh = im
		air.material_override = wake(col)
		air.extra_cull_margin = 30.0
		air.visible = Spells.voice > 0.6 or q == 0 and randf() < 0.5
		hub.add_child(air)      # chain on chain: the burning air of every other one is enough
		var bit := [0]
		# where it is, k of its time gone, f of the way along it: the hand leads, the end comes after and overtakes it as it cracks
		var line := func(f: float, k: float) -> Vector3:
			var go := 1.0 - pow(1.0 - minf(k * 1.45, 1.0), 2.4)
			var late := 0.42 * f * f * (1.0 - smoothstep(0.35, 0.75, k))
			var a := wide * (clampf(go * 1.16 - late, 0.0, 1.0) - 0.5) * side
			var out := smoothstep(0.0, 0.2, k) * (1.0 - 0.82 * smoothstep(0.74, 1.0, k))
			var wave := sin(f * 7.0 - k * 16.0) * 0.1 * f * (1.0 - f) * 4.0 * (1.0 - k)
			return Stage.at(p + way.rotated(a + wave) * r * (0.08 + 0.86 * f) * out, 50.0 - 26.0 * f + 10.0 * sin(f * 8.0 + k * 13.0) * (1.0 - f))
		sp._show(hub, sec, func(n: Node3D, k: float) -> void:
			lay(n, line.bind(k), 1.0 - 0.9 * smoothstep(0.9, 1.0, k), -side)
			var been: Array = []      # where it was in the last tenth of a second, and a little of what it swept
			for i in 20 if k < 0.92 else 0:
				var kk := maxf(k - 0.11 / sec * (19 - i) / 19.0, 0.02)
				var tip: Vector3 = line.call(1.0, kk)
				var in_: Vector3 = line.call(0.62, kk)
				been.append([in_, tip + (tip - in_) * 0.2])
			if air.visible: trail(im, been)
			if k < 0.72 and int(k * 12.0) > bit[0]:
				bit[0] = int(k * 12.0)
				var go := 1.0 - pow(1.0 - minf(k * 1.45, 1.0), 2.4)
				var w := way.rotated(wide * (clampf(go * 1.16 - 0.42 * (1.0 - smoothstep(0.35, 0.75, k)), 0.0, 1.0) - 0.5) * side)
				bite(sp, p + w * r * 0.92, col, w.orthogonal() * side))
	sp.stage.spark(p + d * r * 0.5, col, r * 2.2, 2.6, sec)
	sp.sparks(p + d * r * 0.8, 24.0, 14, r * 0.7, col.lightened(0.25), d.orthogonal() * side, 0.4)

## It flies out to `to`, holds, and pulls whoever threw it there: the hand end stays with him.
static func hook(sp: Spells, who: Node2D, to: Vector2, col: Color, sec: float = 0.34) -> void:
	var from := who.global_position
	sp._show(chain(sp, clampi(roundi(from.distance_to(to) / 11.0), 8, 32), col), sec, func(n: Node3D, k: float) -> void:
		var me := who.global_position if is_instance_valid(who) else from
		var end := from.lerp(to, minf(k / 0.22, 1.0))
		lay(n, func(f: float) -> Vector3: return Stage.at(me.lerp(end, f), 44.0 - 10.0 * f + 9.0 * sin(f * 12.0) * maxf(0.3 - k, 0.0)), 1.0 - 0.9 * smoothstep(0.85, 1.0, k)))
	sp.star(to, 40.0, 60.0, col, 0.26)
	sp.sparks(to, 36.0, 22, 110.0, col, Vector2.ZERO, 0.45)
	sp.stage.spark(to, col, 220.0, 3.0, 0.3)

## Eight of them out on every side, and in again with whoever they have caught.
static func drag(sp: Spells, p: Vector2, r: float, col: Color, sec: float = 0.42) -> void:
	for i in 8:
		var w := Vector2.from_angle(TAU * (i + 0.5) / 8.0)
		sp._show(chain(sp, clampi(roundi(r / 15.0), 9, 24), col), sec * 1.15, func(n: Node3D, k: float) -> void:
			var out := smoothstep(0.0, 0.32, k) * (1.0 - 0.86 * smoothstep(0.42, 1.0, k))
			lay(n, func(f: float) -> Vector3: return Stage.at(p + w.rotated(0.35 * sin(f * 3.0 + k * 5.0) * (1.0 - k)) * r * f * out, 40.0 - 24.0 * f), 1.0 - 0.9 * smoothstep(0.9, 1.0, k)))
		bite(sp, p + w * r * 0.9, col, -w)
	sp.ring(p, r, Color(col, 0.6), 0.3)

## Balls of lightning on short chains go round him as long as `on` says.
static func balls(sp: Spells, who: Node2D, n: int, r: float, col: Color, on: Callable) -> void:
	var hub := Node3D.new()
	for i in n:
		var c := chain(sp, 11, col, true)
		var ball := Node3D.new()
		ball.add_child(sp._piece(Spells.mesh("ball"), Spells._stuff(col.lightened(0.6), 1.5, 0.15), Vector3.ZERO, Vector3.ONE * 0.1))
		ball.add_child(sp._halo(0.27, col.darkened(0.3)))
		c.get_child(1).add_child(ball)
		hub.add_child(c)
	var t := [0.0, 0.0, 0.0]
	sp.ride(who, hub, 0.0, func(h: Node3D, q: Node2D, delta: float) -> void:
		t[0] += delta
		t[1] = move_toward(t[1], 1.0 if on.call() else 0.0, delta * 4.0)
		if t[1] <= 0.0 and t[0] > 0.3: return h.queue_free()
		h.position = Vector3.ZERO
		t[2] -= delta
		for i in n:
			var a: float = t[0] * 5.2 + TAU * i / n
			if t[2] <= 0.0:      # it crackles down to the floor as it goes
				var at := Stage.where(q) + Vector2.from_angle(a - 0.5) * r
				sp.beam(at, 42.0, at + Vector2.from_angle(randf() * TAU) * 46.0, 2.0, 5.0, col, 0.14, 24.0)
				sp.sparks(at, 40.0, 3, 40.0, col.lightened(0.4), Vector2.ZERO, 0.3)
			lay(h.get_child(i) as Node3D, func(f: float) -> Vector3: return Stage.at(Stage.where(q) + Vector2.from_angle(a - 0.5 * f * f) * r * f * (t[1] as float), 42.0 + 8.0 * sin(f * 6.0 + t[0] * 7.0) * (1.0 - f)), maxf(t[1], 0.05))
		if t[2] <= 0.0: t[2] = 0.09)

## A lance of ice in his fist, driven out and broken off.
static func spear(sp: Spells, p: Vector2, d: Vector2, r: float, arc: float, col: Color) -> void:
	var it := sp._piece(Shrines._crystal(), Spells._stuff(col.darkened(0.12), 0.75, 0.1, 0.1), Vector3.ZERO, Vector3.ONE)
	var hub := Node3D.new()
	hub.add_child(it)
	var long := r * Spells.U
	it.basis = Basis(Vector3(0, 0, 1), -PI * 0.5) * Basis.from_scale(Vector3(0.0035 * r * clampf(arc / 50.0, 0.8, 1.5), long * 0.55, 0.0035 * r * clampf(arc / 50.0, 0.8, 1.5)))
	sp._show(hub, 0.26, func(n: Node3D, k: float) -> void:
		var q := 1.0 - pow(1.0 - minf(k * 2.6, 1.0), 2.0)
		n.position = Stage.at(p + d * r * lerpf(0.08, 0.52, q), 36.0)
		n.rotation.y = Spells.turn(d)
		n.scale = Vector3.ONE * (1.0 - smoothstep(0.7, 1.0, k)))
	sp.thrust(p, d, r, 42.0 * arc / 50.0, Color(col, 0.6), 0.2)
	sp.icebreak(p + d * r * 0.85, 34.0, col)

## Life goes from whom he strikes to him.
static func drink(sp: Spells, from: Vector2, who: Node2D, much: float) -> void:
	for i in 3:
		var o := Vector2.from_angle(randf() * TAU) * 26.0
		var late := 0.12 * i
		var drop := sp._piece(Spells.mesh("ball"), Spells._stuff(Color(1.0, 0.22, 0.12), 1.7, 0.2), Vector3.ZERO, Vector3.ONE)
		var hub := Node3D.new()
		hub.add_child(drop)
		sp._show(hub, 0.42, func(n: Node3D, k: float) -> void:
			var q := clampf((k - late) / (1.0 - late), 0.0, 1.0)
			var me := who.global_position if is_instance_valid(who) else from
			n.position = Stage.at((from + o * (1.0 - q)).lerp(me, q * q), 34.0 + 46.0 * sin(q * PI))
			n.scale = Vector3.ONE * (0.045 + 0.03 * much) * sin(clampf(q * 1.05, 0.02, 1.0) * PI * 0.9 + 0.2))
