class_name HazardBody
extends RefCounted
## The body of a Hazard while it hurts, made of Spells' pieces: walls and rings of standing force, bars, thorns, rolling stones,
## burning orbs, rays, what falls and what a giant breathes. The marks on the floor stay the Hazard's own drawing: they say where.

const GROWN: Dictionary = {"ice": Color(0.55, 0.75, 0.95), "bone": Color(0.62, 0.57, 0.47), "thorn": Color(0.24, 0.3, 0.12), "iron": Color(0.2, 0.2, 0.23)}

## Called once, as it begins to hurt.
static func rise(z: Hazard, sp: Spells) -> void:
	var c := z.col()
	var skin: String = z.h.get("skin", "")
	match z.kind:
		"ring", "cage", "wall":
			_row(z, sp, c, skin)
		"beam", "line":
			_rays(z, sp, c, skin)
		"orbit":
			var hub := Node3D.new()
			for i in z._orbs(z.t).size(): hub.add_child(orb(sp, z.f("rr", 16.0), c))
			sp.ride(z, hub, 0.0, func(t: Node3D, _q: Node2D, delta: float) -> void:
				t.position = Vector3.ZERO
				var ps := z._orbs(Stage.seen(z.t))
				for i in mini(ps.size(), t.get_child_count()):
					var o := t.get_child(i) as Node3D
					o.position = Stage.at(Hazard._look(z.h.get("on", z)) + (ps[i] as Vector2), 22.0)
					o.rotation += Vector3(1.7, 2.3, 0.6) * delta)
		"ball" when skin == "wind":
			_whirl(z, sp, c)
		"ball":
			var r0 := z.f("r", 20.0)
			var thing := orb(sp, r0, c) if not skin in ["stone", "ice"] else _boulder(sp, r0, c, skin)
			var dust := [0.0]
			sp.ride(z, thing, 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
				var r := z.f("r", 20.0)
				var v: Vector2 = z.h.v
				t.position = Stage.at(Stage.where(q), r * 0.8)
				t.scale = Vector3.ONE * r / r0
				t.basis = Basis(Vector3(v.y, 0, -v.x).normalized(), v.length() / maxf(r, 1.0) * delta) * t.basis.orthonormalized() * Basis.from_scale(t.scale) if v.length() > 1.0 else t.basis
				dust[0] -= delta
				if dust[0] <= 0.0:
					dust[0] = 0.09
					if skin in ["stone", "ice"]: sp.rubble(q.global_position - v.normalized() * r * 0.7, 1, r * 1.6, 4.0, GROWN.get(skin, Color(0.32, 0.28, 0.25)))
					else: sp.sparks(q.global_position, r * 0.8, 3, r * 2.2, c, -v.normalized(), 0.3))
		"fling":
			var w := _key(sp) if skin == "key" else _axe(sp, z.f("r", 34.0))
			sp.ride(z, w, 30.0, func(t: Node3D, _q: Node2D, delta: float) -> void: t.rotation.y -= delta * 17.0)
		"mine":
			var m := Node3D.new()
			var r := z.f("r", 20.0) * Spells.U
			var iron := Spells._stuff(Color(0.16, 0.15, 0.18), 0.0, 0.4, 0.6)
			m.add_child(sp._halo(r * 1.6, c))
			m.add_child(sp._piece(Spells.mesh("rock"), iron, Vector3.ZERO, Vector3.ONE * r * 0.8))
			for i in 9:
				var n := Vector3(cos(i * 2.4), 0.25 + 0.7 * (i % 3) / 2.0, sin(i * 2.4)).normalized()
				var p := sp._piece(Spells.mesh("spike"), iron, n * r * 0.6, Vector3.ONE)
				p.basis = Basis(Quaternion(Vector3.UP, n)) * Basis.from_scale(Vector3(r * 0.9, r * 1.1, r * 0.9))
				m.add_child(p)
			sp.ride(z, m, 14.0, func(t: Node3D, _q: Node2D, d: float) -> void:
				t.rotation.y += 1.2 * d
				(t.get_child(0) as Node3D).scale = Vector3.ONE * r * (1.6 + 0.5 * sin(Stage.seen(z.t) * (4.0 + 10.0 * clampf((Stage.seen(z.t) - z.warn()) / z.f("dur", 3.0), 0.0, 1.0)))))
		"circle" when skin == "door":
			Auras.door(z, sp, c)
		"circle":
			strike(sp, z.global_position, z.f("r", 80.0), c, skin)
			if z.f("dur", 0.25) > 0.5:
				sp.patch(z, z.f("r", 80.0) * 0.95, c, {"ice": "ice", "thorn": "rot"}.get(skin, "fire"), z.f("dur", 0.25))
		"box", "doom":
			var b := Rect2(z.global_position - (z.h.size as Vector2) * 0.5, z.h.size as Vector2) if z.kind == "box" else z.h.box as Rect2
			if z.kind == "box" and z.f("dur", 0.25) > 1.0:   # molten ground: it seethes for as long as it lies there
				var rest := [0.0]
				sp.ride(z, Node3D.new(), 0.0, func(_t: Node3D, _q: Node2D, delta: float) -> void:
					rest[0] -= delta
					if rest[0] > 0.0: return
					rest[0] = 0.12
					sp.fire(b.position + Vector2(randf(), randf()) * b.size, 4.0, 5, 40.0, c, 0.7))
			var many := clampi(int(b.size.x * b.size.y / 34000.0), 2, 14)
			for i in many:
				var at := b.position + Vector2(fposmod(i * 0.618 + z._seed, 1.0), (i + 0.5) / many) * b.size
				if z.kind == "box" or z.hits(at, z.t, -30.0): strike(sp, at, 74.0, c, skin, i % 3 != 0)
		"cone":
			var puff := [0.0]
			sp.ride(z, Node3D.new(), 0.0, func(_t: Node3D, q: Node2D, delta: float) -> void:
				puff[0] -= delta
				if puff[0] > 0.0: return
				puff[0] = 0.1
				for i in 3:
					var far := (i + randf()) / 3.0
					var at := q.global_position + Vector2.from_angle(z.f("a0") + randf_range(-0.45, 0.45) * z.f("arc", 1.0)) * z.f("len", 300.0) * far
					if skin in ["ice", "bone", "thorn"]: sp.spikes(at, 20.0, 2, 30.0 + 40.0 * far, GROWN[skin], 0.0, 0.6)
					else: sp.fire(at, 14.0 + 16.0 * far, 9, 34.0 + 60.0 * far, c, 0.5))
		"well":
			sp.patch(z, z.f("r", 46.0) * 2.4, c, "hole", z.f("dur", 2.0))

## One blow out of the sky or the floor.
static func strike(sp: Spells, p: Vector2, r: float, c: Color, skin: String = "", small: bool = false) -> void:
	match skin:
		"storm":
			sp.bolt(p + Vector2(randf_range(-60, 60), 0), 560.0, p, 0.0, 10.0, c, 0.3)
			sp.impact(p, r, c, true)
			if not small: sp.cracks(p, r, c, 1.2)
		"ice", "bone", "thorn":
			sp.spikes(p, r * 0.75, 4 if small else 8, r * 1.15 + 20.0, GROWN[skin], 0.04 if skin == "ice" else 0.0, 0.75)
			sp.rubble(p, 5, r, 4.0, GROWN[skin])
			sp.cracks(p, r, c, 1.2)
		_:
			sp.impact(p, r, c, small)
			sp.fire(p, 14.0, 30, r * 1.05, c, 0.65)

static func orb(sp: Spells, r: float, c: Color) -> Node3D:
	var u := r * Spells.U
	var n := Node3D.new()
	n.add_child(sp._piece(Spells.mesh("rock"), Spells._stuff(c.darkened(0.3), 0.55), Vector3.ZERO, Vector3.ONE * u * 0.7))
	n.add_child(sp._halo(u * 1.8, c))
	return n

static func _boulder(sp: Spells, r: float, c: Color, skin: String) -> Node3D:
	var u := r * Spells.U
	var n := Node3D.new()
	n.add_child(sp._piece(Spells.mesh("chunk" if skin == "ice" else "rock"), Spells._stuff(Color(0.5, 0.7, 0.92) if skin == "ice" else Color(0.3, 0.26, 0.23), 0.06 if skin == "ice" else 0.0, 0.25 if skin == "ice" else 0.9), Vector3.ZERO, Vector3.ONE * u))
	for i in 7:      # knobs, so one sees it turn
		var d := Vector3(cos(i * 2.4), sin(i * 1.7), sin(i * 2.4)).normalized()
		n.add_child(sp._piece(Spells.mesh("chunk"), Spells._stuff(Color(0.65, 0.82, 1.0) if skin == "ice" else Color(0.4, 0.35, 0.3), 0.0), d * u * 0.78, Vector3.ONE * u * 0.34, d))
	n.add_child(sp._halo(u * 1.3, c))
	return n

## A flat shape given thickness (y up), its rim ground thin.
static func _slab(pts: PackedVector2Array, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid := Vector2.ZERO
	for p in pts: mid += p / pts.size()
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		for s in [1.0, -1.0]:
			for v in [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(mid.x, thick * s, mid.y)]: st.add_vertex(v)
	st.generate_normals()
	return st.commit()

static func _axe(sp: Spells, r: float) -> Node3D:
	var u := r * Spells.U
	var n := Node3D.new()
	var steel := Spells._stuff(Color(0.4, 0.44, 0.52), 0.0, 0.35, 0.2)
	n.add_child(sp._piece(Spells.mesh("rod"), Spells._stuff(Color(0.26, 0.17, 0.11), 0.0), Vector3(-0.15 * u, 0, 0), Vector3(0.09 * u, 2.3 * u, 0.09 * u), Spells.LIE))
	for s in [-1.0, 1.0]:
		var edge := PackedVector2Array([Vector2(0.35, 0.05 * s) * u])
		for i in 7: edge.append((Vector2(0.62, 0.35 * s) + Vector2.from_angle(lerpf(-2.6, -0.55, i / 6.0) * -s) * Vector2(0.75, 0.85)) * u)
		edge.append(Vector2(0.85, 0.05 * s) * u)
		n.add_child(sp._piece(_slab(edge, 0.2 * u), steel, Vector3(0, 0.03, 0), Vector3.ONE))
	n.add_child(sp._piece(Spells.mesh("spike"), steel, Vector3(0.9 * u, 0, 0), Vector3(u * 0.7, u * 0.6, u * 0.7), -Spells.LIE))
	return n

static func _key(sp: Spells) -> Node3D:
	var n := Node3D.new()
	var iron := Spells._stuff(Color(0.36, 0.3, 0.25), 0.0, 0.4, 0.65)
	n.add_child(sp._piece(Spells.mesh("rod"), iron, Vector3.ZERO, Vector3(0.045, 0.72, 0.045), Spells.LIE))
	var bow := TorusMesh.new()
	bow.inner_radius = 0.1
	bow.outer_radius = 0.18
	n.add_child(sp._piece(bow, iron, Vector3(-0.46, 0, 0), Vector3.ONE))
	var bit := BoxMesh.new()
	bit.size = Vector3(0.07, 0.07, 0.2)
	for x in [0.16, 0.31]: n.add_child(sp._piece(bit, iron, Vector3(x, 0, 0.1), Vector3.ONE))
	return n

## A ring, a cage or a front: a row of standing pieces, left out where the way through is.
static func _row(z: Hazard, sp: Spells, c: Color, skin: String) -> void:
	var grown := GROWN.has(skin)
	var n := (44 if grown else 26) if z.kind == "wall" else (40 if grown else 26)
	var hub := Node3D.new()
	for i in n:
		if grown:
			var s := sp._piece(Spells.mesh("spike" if skin != "iron" else "rod"), Spells._stuff((GROWN[skin] as Color).darkened(0.2 * fposmod(i * 0.618, 1.0)), 0.04 if skin == "ice" else 0.0, 0.4, 0.6 if skin == "iron" else 0.0), Vector3.ZERO, Vector3.ONE)
			hub.add_child(s)
		else:
			hub.add_child(sp._piece(Spells.mesh("crest"), Spells._mat("crest"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c))
	sp.ride(z, hub, 0.0, func(t: Node3D, _q: Node2D, _delta: float) -> void:
		t.position = Vector3.ZERO
		var l := maxf(Stage.seen(z.t) - z.warn(), 0.0)
		var u := clampf(l / maxf(z.f("dur", 0.25), 0.01), 0.0, 1.0)
		var up := clampf(l / 0.12, 0.05, 1.0) * clampf((1.0 - u) * 8.0, 0.05, 1.0)
		var thick := z.f("thick", 26.0 if z.kind != "cage" else 20.0)
		for i in n:
			var s := t.get_child(i) as MeshInstance3D
			var at: Vector2
			var d: Vector2
			var half: float
			var open: bool
			if z.kind == "wall":
				d = (z.h.v as Vector2).normalized()
				var long := z.f("len", 1300.0)
				var x := long * ((i + 0.5) / n - 0.5)
				half = long / n * 0.5
				open = (z.h.get("gaps", []) as Array).any(func(g: Array) -> bool: return absf(x - (g[0] as float)) < (g[1] as float))
				at = Stage.where(z) + (z.h.v as Vector2) * l + d.orthogonal() * x
			else:
				var r := z.f("r0", 20.0) + z.f("v", 200.0) * l if z.kind == "ring" else lerpf(z.f("r0", 200.0), z.f("r1", 90.0), u)
				var a := TAU * (i + 0.5) / n
				var gaps: Array = z.h.get("gaps", []) if z.kind == "ring" else [[(z.h.get("gap", [0.0, 0.5])[0] as float) + z.f("turn") * l, z.h.get("gap", [0.0, 0.5])[1]]]
				d = Vector2.from_angle(a)
				half = PI * r / n
				open = Hazard._in_gap(a, gaps, 0.0)
				at = Hazard._look(z.h.get("on", z)) + d * r
			s.visible = not open
			if open: continue
			var wob := fposmod(i * 0.618, 1.0)
			s.position = Stage.at(at, 0.0)
			if grown:
				var tall := Spells.high(thick * (2.6 if skin == "iron" else 1.9) + 14.0 * wob) * up
				var fat := clampf(half * 5.0 * Spells.U, 0.18, 0.75) if skin != "iron" else 0.035
				s.basis = Basis.from_euler(Vector3(d.y * 0.3 * (wob - 0.2), wob * TAU, -d.x * 0.3 * (wob - 0.2)) if skin != "iron" else Vector3.ZERO) * Basis.from_scale(Vector3(fat, tall, fat))
				if skin == "iron": s.position.y += tall * 0.5
			else:
				s.basis = Basis(Vector3.UP, Spells.turn(d)) * Basis.from_scale(Vector3(thick * Spells.U * 1.3, Spells.high(thick * (1.7 + 0.5 * sin(Stage.seen(z.t) * 7.0 + i * 0.9))) * up, half * 1.5 * Spells.U / sin(Stage.PITCH))))

## A whirlwind: funnels of racing sand one inside the other. gyre() sets it going, r px wide at the rim and h px tall.
static func funnel(sp: Spells, c: Color) -> Node3D:
	var n := Node3D.new()
	for i in 3:
		n.add_child(sp._piece(Spells.mesh("funnel"), Spells._mat("funnel"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c.lerp(Color(0.7, 0.55, 0.38), 0.7).darkened(0.12 * i)))
		(n.get_child(i) as MeshInstance3D).set_instance_shader_parameter("a1", 0.37 * i)
	return n

static func gyre(n: Node3D, s: float, r: float, h: float, k: float = 0.95) -> void:
	for i in 3:
		var m := n.get_child(i) as MeshInstance3D
		var w := r * (1.0 - 0.22 * i) * Spells.U
		m.basis = Basis.from_euler(Vector3(sin(s * 2.1 + i) * 0.13, -s * 3.0, cos(s * 1.7 + i) * 0.13)) * Basis.from_scale(Vector3(w, Spells.high(h * (1.0 - 0.13 * i)), w))
		Spells._k(m, k)

static func _whirl(z: Hazard, sp: Spells, c: Color) -> void:
	var dust := [0.0]
	sp.ride(z, funnel(sp, c), 0.0, func(t: Node3D, q: Node2D, delta: float) -> void:
		var s := Stage.seen(z.t)
		var r := z.f("r", 38.0)
		var up := clampf((s - z.warn()) / 0.35, 0.02, 1.0) * clampf((z.warn() + z.f("dur", 5.0) - s) / 0.35, 0.02, 1.0)
		gyre(t, s, r * 1.9 * up, 170.0 * up)
		dust[0] -= delta
		if dust[0] <= 0.0:
			dust[0] = 0.07
			sp.smoke(q.global_position, 6.0, 2, r * 1.7, Color(0.62, 0.48, 0.33, 0.5), 0.8)
			sp.rubble(q.global_position, 1, r * 1.8, 2.5, Color(0.6, 0.48, 0.34)))

static func _rays(z: Hazard, sp: Spells, c: Color, skin: String) -> void:
	var w := z.f("w", 30.0 if z.kind == "beam" else 14.0)
	var n := int(z.f("n", 1.0)) if z.kind == "beam" else 1
	var ends := func(i: int) -> Array:
		if z.kind == "line": return [Hazard._look(z.h.a), Hazard._look(z.h.b)]
		var d := Vector2.from_angle(z.f("a0") + z.f("spin") * maxf(Stage.seen(z.t) - z.warn(), 0.0) + TAU * i / n)
		return [Stage.where(z) + d * z.f("skip"), Stage.where(z) + d * z.f("len", 900.0)]
	if w > 60.0:   # a broad lane: blow on blow falling along it
		for i in n:
			var e: Array = ends.call(i)
			var many := clampi(int((e[0] as Vector2).distance_to(e[1]) / (w * 0.75)), 2, 8)
			for j in many: strike(sp, (e[0] as Vector2).lerp(e[1], (j + 0.5) / many), w * 0.6, c, skin, j % 2 == 1)
		return
	var hub := Node3D.new()
	for i in n * 3:      # the ray, the fire round it, and a band wound about them
		var m := sp._piece(Spells.mesh("ribbon" if i % 3 == 2 else "rod"), Spells._mat("ribbon" if i % 3 == 2 else "beam"), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c)
		m.set_instance_shader_parameter("a1", (1.0 if i % 3 == 0 else 0.6) if skin == "storm" else (0.0 if i % 3 == 0 else 0.6))
		m.set_instance_shader_parameter("a2", (5.0 if i % 3 == 0 else 1.6) if skin == "storm" else 0.0)
		m.visible = i % 3 != 2 or skin != "storm"
		hub.add_child(m)
	var spit := [0.0]
	sp.ride(z, hub, 0.0, func(t: Node3D, _q: Node2D, delta: float) -> void:
		t.position = Vector3.ZERO
		if z.kind == "line" and not z._ends(): return
		spit[0] -= delta
		for i in n:
			var e: Array = ends.call(i)
			var a := e[0] as Vector2
			var b := e[1] as Vector2
			for q in 3:
				var m := t.get_child(i * 3 + q) as MeshInstance3D
				Spells.span(m, a, 24.0, b, 24.0, w * ([0.5, 1.25, 0.75][q] as float) * (1.0 + 0.07 * sin(Stage.seen(z.t) * 40.0 + i)))
				if q == 2: m.basis = m.basis * Basis(Vector3.UP, Stage.seen(z.t) * 6.0)
				Spells._k(m, 0.45 if q == 2 else (fposmod(floorf(Stage.seen(z.t) * 18.0) * 0.137, 0.4) if skin == "storm" else fposmod(Stage.seen(z.t) * 0.8, 1.0) * 0.25))
			if spit[0] <= 0.0:
				var at := a.lerp(b, randf())
				sp.sparks(at, 24.0, 5, 60.0, c, Vector2.ZERO, 0.35)
				if b.distance_to(a) < 1000.0: sp.sparks(b, 24.0, 5, 60.0, c, (a - b).normalized(), 0.3)
		if spit[0] <= 0.0: spit[0] = 0.07)
