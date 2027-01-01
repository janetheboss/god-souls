class_name OathFx
extends RefCounted
## What the knight's spells look like: his shield, his hammer, his flail and a sword out of the sky, all of them of light. No two of them share a shape, so that
## each is known at a glance. Spells lends the parts, moves them and clears them away.

## A shield that goes along d shows us its face as well: edge-on it would be a line.
static func front(d: Vector2) -> float: return Spells.turn((d + Vector2(0, 0.85)).normalized())

## A weapon of light that stands on its foot, `long` units tall.
static func arm(sp: Spells, id: String, long: float, col: Color, much: float = 2.4) -> Node3D:
	var hub := Node3D.new()
	var w := sp.weapon(id, long)
	Spells.gild(w, col, much, id != "shield")
	w.position.y = long * 0.5
	hub.add_child(w)
	return hub

## Punish: a hammer of light swings down on the place before him.
static func hammerfall(sp: Spells, p: Vector2, d: Vector2, r: float, col: Color) -> void:
	var at := p + d * r * 0.7
	sp._show(arm(sp, "hammer", 1.35, col, 2.8), 0.3, func(n: Node3D, k: float) -> void:
		var q := minf(k / 0.32, 1.0)
		n.position = Stage.at(p + d * 14.0, 30.0)
		n.rotation = Vector3(0, Spells.turn(d), lerpf(0.9, -1.45, q * q))
		n.scale = Vector3.ONE * (1.0 - smoothstep(0.72, 1.0, k)))
	sp.flash(at, 16.0, r * 0.36, col, 0.2)
	sp.ring(at, r * 0.72, col, 0.3)
	sp.cracks(at, r * 0.62, col, 0.9)
	sp.sparks(at, 12.0, 20, r, col.lightened(0.2), Vector2.ZERO, 0.4)
	sp.rubble(at, 5, r * 0.6, 4.5)

## Sweeping Flail: a spiked head on a long chain goes round before him (or all the way round).
static func flail(sp: Spells, p: Vector2, d: Vector2, r: float, arc: float, col: Color, sec: float = 0.32) -> void:
	const LINKS := 10
	var hub := Node3D.new()
	var light := Spells._stuff(col.lightened(0.3), 1.5, 0.3, 0.4)
	for i in LINKS: hub.add_child(sp._piece(Spells.mesh("block"), light, Vector3.ZERO, Vector3(0.1, 0.035, 0.05), Vector3(PI * 0.5 * (i % 2), 0, 0)))
	var head := Node3D.new()
	head.add_child(sp._piece(Spells.mesh("ball"), light, Vector3.ZERO, Vector3.ONE * 0.13))
	for i in 12:
		var n := Vector3(cos(i * 2.4), 1.0 - 2.0 * (i + 0.5) / 12.0, sin(i * 2.4)).normalized()
		var s := sp._piece(Spells.mesh("spike"), light, n * 0.1, Vector3.ONE)
		s.basis = Basis(Quaternion(Vector3.UP, n)) * Basis.from_scale(Vector3(0.09, 0.2, 0.09))
		head.add_child(s)
	head.add_child(sp._piece(Spells.mesh("ball"), Spells._mat("ball"), Vector3.ZERO, Vector3.ONE * 0.24, Vector3.ZERO, col))
	hub.add_child(head)
	var side := 1.0 if randf() < 0.5 else -1.0
	sp._show(hub, sec, func(n: Node3D, k: float) -> void:
		var q := 1.0 - pow(1.0 - minf(k * 1.25, 1.0), 2.0)
		var small := 1.0 - smoothstep(0.82, 1.0, k)
		for i in LINKS + 1:
			var f := (i + 1.0) / (LINKS + 1.0)
			var o := d.rotated(deg_to_rad(arc) * (clampf(q * 1.12 - 0.12 * f, 0.0, 1.0) - 0.5) * side) * r * 0.94 * f      # the chain trails behind the hand
			var c := n.get_child(i) as Node3D
			c.position = Stage.at(p + o, 36.0 - 14.0 * sin(PI * f))
			if i < LINKS: c.rotation.y = Spells.turn(o)
			else: c.rotation.y += 0.5
			c.scale = Vector3.ONE * maxf(small, 0.01) if i == LINKS else Vector3(0.1, 0.035, 0.05) * maxf(small, 0.01))
	sp.slash(p, d, r, arc, Color(col, 0.45), sec * 0.85, side, 0.12, 30.0)
	sp.sparks(p + d * r * 0.8, 28.0, 14, r * 0.8, col, d.orthogonal() * side, 0.35)

## Shield Bash: a shield as tall as a door goes ahead of him and strikes.
static func bash(sp: Spells, p: Vector2, d: Vector2, r: float, col: Color) -> void:
	sp._show(arm(sp, "shield", 1.55, col, 2.4), 0.34, func(n: Node3D, k: float) -> void:
		var q := 1.0 - pow(1.0 - minf(k * 2.4, 1.0), 2.0)
		n.position = Stage.at(p + d * lerpf(22.0, r * 0.74, q), 2.0)
		n.rotation.y = front(d)
		n.scale = Vector3.ONE * lerpf(0.7, 1.15, q) * (1.0 - smoothstep(0.72, 1.0, k)))
	var at := p + d * r * 0.76
	sp.flash(at, 46.0, r * 0.32, col, 0.2)
	sp.ring(at, r * 0.7, col, 0.28)
	sp.sparks(at, 42.0, 26, r * 1.1, col.lightened(0.2), d, 0.4)
	sp.rush_of_air(p, d, r * 0.95, 70.0, col)
	sp.rubble(at, 5, r * 0.5, 4.5)

## Sword from Heaven: a sword as tall as a tower comes down on its point, `sec` from now, stands there a moment and goes out.
static func sword(sp: Spells, p: Vector2, r: float, col: Color, sec: float) -> void:
	const TALL := 3.5
	var hub := Node3D.new()
	var w := sp.weapon("sword", TALL)
	w.scale = Vector3(1.9, 1.0, 1.9)      # a giant's
	Spells.gild(w, col, 2.4, true)
	w.rotation.x = PI
	w.position.y = TALL * 0.5 - 0.45
	hub.add_child(w)
	var whole := sec + 1.1
	var struck := [false]
	sp._show(hub, whole, func(n: Node3D, k: float) -> void:
		var t := k * whole
		n.visible = t > sec * 0.35
		n.position = Stage.at(p, 820.0 * clampf(1.0 - (t - sec * 0.35) / (sec * 0.65), 0.0, 1.0))
		n.scale = Vector3.ONE * maxf(1.0 - smoothstep(whole - 0.3, whole, t), 0.01)
		if t < sec or struck[0]: return
		struck[0] = true
		sp.pillar(p, r * 0.36, col, 0.9)
		sp.cracks(p, r * 1.05, col, 1.7)
		sp.wall(p, r, 80.0, col, 0.5)
		sp.rubble(p, 14, r * 1.1, 7.0)
		sp.flash(p, 24.0, r * 0.5, col.lightened(0.3), 0.22))

## Consecration: golden light out of the floor, a turning sign and rays along its rim.
static func ground(sp: Spells, who: Node2D, r: float, col: Color, sec: float) -> void:
	var hub := Node3D.new()
	var sign := sp._piece(Spells.mesh("disc"), Spells._mat("glyph", false), Vector3(0, 0.02, 0), Spells.flat(r), Vector3.ZERO, col)
	sign.set_instance_shader_parameter("a2", 1.0)
	hub.add_child(sign)
	var rim := Node3D.new()
	hub.add_child(rim)
	for i in 14:
		var a := TAU * i / 14.0
		var ray := sp._piece(Spells.mesh("rod"), Spells._mat("beam", false), Vector3(cos(a) * r * 0.97 * Spells.U, 0.0, sin(a) * r * 0.97 * Spells.U), Vector3(0.05, 1.0, 0.05), Vector3.ZERO, col)
		Spells._k(ray, 0.45)
		rim.add_child(ray)
	var t0 := [0.0, 0.0, 0.0]
	sp.ride(who, hub, 2.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		t0[0] += delta
		var on := smoothstep(0.0, 0.25, t0[0]) * (1.0 - smoothstep(sec - 0.3, sec, t0[0]))
		Spells._k(sign, 1.0 - 0.75 * on)
		rim.rotation.y -= delta * 0.18
		rim.scale = Vector3(1, 1, 1.0 / sin(Stage.PITCH))
		for i in rim.get_child_count():
			var ray := rim.get_child(i) as Node3D
			var tall := Spells.high(66.0 + 34.0 * sin(t0[0] * 3.0 + i * 2.1)) * maxf(on, 0.01)
			ray.scale.y = tall
			ray.position.y = tall * 0.5
		t0[1] -= delta
		if t0[1] <= 0.0:
			t0[1] = 0.08
			sp.sparks(q.global_position + Vector2.from_angle(randf() * TAU) * r * sqrt(randf()) * Vector2(0.95, 0.72), 4.0, 3, 46.0, col.lightened(0.3), Vector2.ZERO, 0.9)
		t0[2] -= delta
		if t0[2] <= 0.0:
			t0[2] = 0.22
			sp.stage.spark(q.global_position, col, r * 2.6, 2.6, 0.32))
	for m in hub.find_children("*", "GeometryInstance3D", true, false): (m as GeometryInstance3D).layers = 1
	sp.ring(who.global_position, r, col, 0.35)

## Law of Iron: its seal stands up over him in the law's colour.
static func seal(sp: Spells, who: Node2D, col: Color) -> void:
	col = Color(1.0, 0.68, 0.2, 0.75) if col.s < 0.15 else Color(col, 0.75)      # the plain law is written in gold, over his head and under his feet
	sp.glyph(who.global_position, 120.0, col, 1.4)
	var hub := Node3D.new()
	var eye := sp.stage.cam.global_basis
	var disc := sp._piece(Spells.mesh("disc"), Spells._mat("glyph"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, col)
	disc.set_instance_shader_parameter("a2", 2.0)
	hub.add_child(disc)
	var rim := sp._piece(Spells.mesh("hoop"), Spells._mat("hoop"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, col)
	rim.set_instance_shader_parameter("a1", 1.0)
	rim.set_instance_shader_parameter("a2", 2.2)
	hub.add_child(rim)
	var home := who.global_position
	sp._show(hub, 1.25, func(n: Node3D, k: float) -> void:
		if is_instance_valid(who): home = Stage.where(who)
		var g := smoothstep(0.0, 0.18, k) * (1.0 - smoothstep(0.75, 1.0, k))
		n.position = Stage.at(home, lerpf(90.0, 168.0, smoothstep(0.0, 0.35, k)))
		var up := Basis(eye.x, eye.z, eye.y).rotated(eye.z, k * 0.7)
		disc.basis = up * Basis.from_scale(Vector3.ONE * 0.62 * maxf(g, 0.01))
		rim.basis = up * Basis.from_scale(Vector3(0.64, 0.06, 0.64) * maxf(g, 0.01))
		Spells._k(disc, 1.0 - 0.8 * g))
	sp.pillar(who.global_position, 34.0, col, 0.6)

## Iron Skin: plates of steel close round him.
static func steel(sp: Spells, who: Node2D, col: Color, on: Callable) -> void:
	var hub := Node3D.new()
	var iron := Spells._stuff(Color(0.6, 0.64, 0.72), 0.14, 0.2, 0.95)
	for q in 3:
		var row := Node3D.new()
		row.position.y = Spells.high([24.0, 52.0, 78.0][q])
		for i in 7:
			var a := TAU * (i + 0.5 * (q % 2)) / 7.0
			var far: float = [40.0, 37.0, 31.0][q] * Spells.U
			row.add_child(sp._piece(Spells.mesh("block"), iron, Vector3(cos(a) * far, 0, sin(a) * far), Vector3(0.03, 0.3 - 0.03 * q, 0.2), Vector3(0, -a, 0.16)))
		hub.add_child(row)
	hub.add_child(sp._piece(Spells.mesh("ball"), Spells._mat("shell"), Vector3(0, Spells.high(50.0), 0), Vector3(50.0, 62.0, 50.0) * Spells.U, Vector3.ZERO, Color(0.45, 0.6, 0.85) if col.s < 0.15 else col))
	sp.wisp(who.global_position, 50.0, 90.0, Color(0.55, 0.7, 1.0) if col.s < 0.15 else col, 0.6)
	sp.ring(who.global_position, 90.0, col, 0.3)
	sp.sparks(who.global_position, 50.0, 24, 90.0, col, Vector2.ZERO, 0.4)
	sp._worn(who, hub, 0.0, on, func(q: Node2D, delta: float) -> void:
		for i in 3: (hub.get_child(i) as Node3D).rotation.y += delta * [0.5, -0.7, 0.9][i]
		if randf() < delta * 5.0: sp.sparks(q.global_position, randf_range(20.0, 90.0), 2, 40.0, Color.WHITE, Vector2.ZERO, 0.25),
		func(q: Node2D) -> void:
			sp.sparks(q.global_position, 50.0, 30, 130.0, col, Vector2.ZERO, 0.45)
			sp.rubble(q.global_position, 12, 90.0, 5.0, Color(0.5, 0.54, 0.6), 0.1))

## Blinding Shield: light leaps from his shield into everyone's eyes.
static func glare(sp: Spells, p: Vector2, d: Vector2, r: float, arc: float, col: Color) -> void:
	sp._show(arm(sp, "shield", 1.25, col, 3.4), 0.5, func(n: Node3D, k: float) -> void:
		n.position = Stage.at(p + d * 30.0, 10.0)
		n.rotation.y = front(d)
		n.scale = Vector3.ONE * smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.75, 1.0, k)))
	var many := 9 if arc < 300.0 else 20
	for i in many:
		var way := d.rotated(deg_to_rad(arc) * ((i + 0.5) / many - 0.5))
		sp.beam(p + way * 34.0, 46.0, p + way * r * randf_range(0.7, 1.0), 14.0, r * randf_range(0.018, 0.04), col, randf_range(0.22, 0.4), 0.0, true)
	sp.flash(p + d * 32.0, 52.0, r * 0.12, col.lightened(0.4), 0.22)
	sp.sparks(p + d * 40.0, 46.0, 34, r, col.lightened(0.3), d if arc < 300.0 else Vector2.ZERO, 0.5)
	sp.stage.spark(p + d * r * (0.4 if arc < 300.0 else 0.0), col, r * 2.4, 2.6, 0.4)

## Champion of Light: two great wings of light, and the halo behind his head.
static func champion(sp: Spells, who: Node2D, col: Color, on: Callable) -> void:
	sp.halo(who, col, on)
	var hub := Node3D.new()
	var both: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(side * 0.05, 0.02, -0.05)
		for row in 2:      # long feathers of light, and shorter ones over them
			for i in 9 - 3 * row:
				var f := i / (8.0 - 3.0 * row)
				var a := lerpf(1.25, -0.45, f)
				var long := lerpf(1.2, 0.5, pow(f, 0.8)) * (1.0 - 0.45 * row)
				var feather := sp._piece(Spells.mesh("lance"), Spells._mat("lance", false), Vector3(side * cos(a), sin(a), 0.02 * row) * (0.1 + long * 0.5), Vector3(0.075 - 0.02 * row, long, 0.03), Vector3(0, 0, side * (a - PI * 0.5)), col)
				Spells._k(feather, 0.25 + 0.2 * row)
				wing.add_child(feather)
		hub.add_child(wing)
		both.append(wing)
	var c := [0.0, 0.0]
	sp._worn(who, hub, 62.0, on, func(q: Node2D, delta: float) -> void:
		c[0] += delta
		for i in 2: both[i].rotation = Vector3(-0.3, (0.3 + 0.22 * sin(c[0] * 3.4)) * (1.0 if i == 0 else -1.0), 0)
		c[1] -= delta
		if c[1] > 0.0: return
		c[1] = 0.09
		sp.sparks(q.global_position + Vector2(randf_range(-50, 50), 0), randf_range(40.0, 110.0), 2, 40.0, col.lightened(0.3), Vector2.ZERO, 0.9)
		if randf() < 0.3: sp.stage.spark(q.global_position, col, 320.0, 2.4, 0.3))
	for m in hub.find_children("*", "GeometryInstance3D", true, false): (m as GeometryInstance3D).layers = 1      # behind him
	sp.pillar(who.global_position, 62.0, col, 1.0)
	sp.cracks(who.global_position, 120.0, col, 1.4)

## A war hammer as a smith made it: forged steel, bands of gold, leather about the haft, and his light in the sign that is cut into it (tools/kit.py lighthammer). It lies flat, the head towards +x.
const FORGED := """shader_type spatial;
render_mode cull_back;
uniform vec3 base : source_color = vec3(0.7); uniform vec3 hue : source_color = vec3(1.0, 0.8, 0.4);
uniform float shine = 1.0; uniform float lit = 0.0; uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float n = texture(grain, at.xy * 2.3 + at.zx * 1.7).r;
	vec3 v = normalize(NORMAL);
	float up = v.y * 0.5 + 0.5;
	float sky = 0.16 + 0.34 * smoothstep(0.45, 0.62, up) + 0.75 * smoothstep(0.8, 0.94, up) * (0.7 + 0.6 * n);      // what polished metal shows of the sky: in bands, not evenly
	float rim = pow(1.0 - abs(dot(v, normalize(VIEW))), 2.6);
	ALBEDO = base * COLOR.rgb * (0.7 + 0.5 * n);
	METALLIC = 0.55 * shine; ROUGHNESS = mix(0.85, 0.34, shine);
	EMISSION = base * COLOR.rgb * sky * shine * 0.5 + hue * (rim * 0.3 + lit * (0.55 + 0.9 * n));
}"""
static var _forge: Shader
static var _forged: Dictionary = {}
static func forged(base: Color, hue: Color, shine: float, lit: float = 0.0) -> ShaderMaterial:
	var key := [base, hue, shine, lit]
	if not _forged.has(key):
		if _forge == null:
			_forge = Shader.new()
			_forge.code = FORGED
		var m := ShaderMaterial.new()
		m.shader = _forge
		for q in [["base", base], ["hue", hue], ["shine", shine], ["lit", lit], ["grain", Spells.noise()]]: m.set_shader_parameter(q[0], q[1])
		_forged[key] = m
	return _forged[key]

## of: "" steel and gold; "fire" iron that glows from the forge; "ward" blued steel and silver.
static func warhammer(col: Color, long: float, of: String = "") -> Node3D:
	var hub := Node3D.new()
	var head: Array = {"fire": [Color(0.16, 0.13, 0.13), 0.55], "ward": [Color(0.2, 0.3, 0.5), 0.0]}.get(of, [Color(0.46, 0.49, 0.56), 0.0])
	var band: Color = {"fire": Color(0.55, 0.22, 0.08), "ward": Color(0.72, 0.78, 0.9)}.get(of, Color(0.95, 0.58, 0.16))
	for q in [["i", forged(head[0], col, 1.0, head[1])], ["y", forged(band, col, 1.0)], ["w", forged(Color(0.3, 0.17, 0.09), col, 0.12)], ["g", forged(col.lightened(0.35), col, 0.0, 1.6)]]:
		var n := MeshInstance3D.new()
		n.mesh = load("res://art/models/kit/lighthammer_%s.res" % q[0])
		n.material_override = q[1]
		hub.add_child(n)
	hub.scale = Vector3.ONE * long
	return hub

## Hammers of Light: one of those that circle him, turning over as it flies.
static func circling(sp: Spells, f: SkillField) -> void:
	if Spells.theirs and f.place >= 8: return      # of another player's ring one sees the inner ones; all of them strike
	var c: Color = f.s.col
	var size := 0.62 * (f.s.size as float) / 42.0
	var n := Node3D.new()
	var hot: bool = f.s.get("el", "") == "fire"
	var it := warhammer(c, size, "fire" if hot else "ward" if f.s.has("wall") else "")
	n.add_child(it)
	var tail := sp._piece(Spells.mesh("tail"), Spells._mat("tail"), Vector3(-0.5 * size, 0, 0), Vector3(0.2 * size, 1.15 * size, 0.2 * size), -Spells.LIE, Color(c.r, c.g, c.b) * 0.55)
	n.add_child(tail)
	var t0 := [0.0]
	sp.ride(f, n, 34.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		var h := q as SkillField
		if not is_instance_valid(h.runner): return
		var mid := Stage.where(h.runner.player)
		var age := Stage.seen(h._t)
		var clock := h.runner._t + Stage.late()
		var at := h.round_him(age, clock, mid)
		var to := h.round_him(age, clock + 0.02, mid) - at
		t.position = Stage.at(at, 34.0)
		t.rotation.y = Spells.turn(to)
		it.rotation.y = -clock * 13.0 - h.place * 1.7
		t.scale = Vector3.ONE * (clampf(age / 0.16, 0.05, 1.0) * clampf(((h.s.dur as float) - age) / 0.25, 0.05, 1.0))
		t0[0] -= delta
		if hot and t0[0] <= 0.0:
			t0[0] = 0.09
			sp.sparks(at, 34.0, 1, 30.0, c, Vector2.ZERO, 0.35))

# --- Symphony of Destruction: what one sees of the noise. Bars of light, as an amplifier shows its loudness. --------------------
static var _beat: int = 0

## A power chord: the bars jump up in a ring about him and run outward.
static func chord(sp: Spells, at: Vector2, r: float, col: Color) -> void:
	Sfx.play("chord")
	const N := 30
	var hub := Node3D.new()
	var tall: Array = []
	for i in N:
		hub.add_child(sp._piece(Spells.mesh("block"), Spells._stuff(col.lightened(0.1), 0.9, 0.4), Vector3.ZERO, Vector3.ONE * 0.05, Vector3(0, -TAU * i / N, 0)))
		tall.append(randf_range(0.35, 1.0))
	sp._show(hub, 0.42, func(n: Node3D, k: float) -> void:
		var far := r * (0.42 + 0.56 * (1.0 - pow(1.0 - k, 2.0)))      # it begins beside him, not upon him
		for i in N:
			var bar := n.get_child(i) as Node3D
			var h := Spells.high(64.0 * (tall[i] as float) * absf(sin(k * 17.0 + i * 1.9)) + 8.0) * (1.0 - k * k)
			bar.position = Stage.at(at + Vector2.from_angle(TAU * i / N) * far, 0.0) + Vector3(0, h * 0.5, 0)
			bar.scale = Vector3(0.045, maxf(h, 0.01), 0.1 * (1.0 - 0.6 * k)))
	var edge := sp._put(Spells.mesh("disc"), Spells._mat("ring", false), at, 1.2, 0.5, Spells._k, col, false)      # the ring alone, without the gas other rings throw up: one stands in the middle of it all the time
	edge.scale = Spells.flat(r)
	sp.sparks(at, 20.0, 14, r * 0.9, col.lightened(0.2), Vector2.ZERO, 0.35)

## A riff: a row of the same bars that runs before him, up and down as it goes.
static func riff(sp: Spells, n: Node3D, w: float, col: Color) -> void:
	_beat = (_beat + 1) % 4
	Sfx.play("riff_%d" % _beat)
	for row in 2: for i in 9:
		var q := (i - 4) / 4.0
		n.add_child(sp._piece(Spells.mesh("block"), Spells._stuff(col.lightened(0.15 - 0.15 * row), 1.1 - 0.5 * row, 0.4), Vector3(-0.3 * row - 0.22 * q * q, 0, q * w * 0.5 / sin(Stage.PITCH)), Vector3(0.06, 0.3, 0.05)))

static func riffing(t: Node3D) -> void:
	var now := Time.get_ticks_msec() * 0.001
	for i in t.get_child_count():
		var h := 0.1 + 0.62 * absf(sin(now * 26.0 + i * 1.7)) * (1.0 - 0.07 * absi(i % 9 - 4)) * (1.0 if i < 9 else 0.6)
		var bar := t.get_child(i) as Node3D
		bar.scale.y = h
		bar.position.y = h * 0.5 - 0.15
