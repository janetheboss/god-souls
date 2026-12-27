class_name ChainFx
extends RefCounted
## The battle mage's chains, in 3D: real links, hot in the colour of the spell, a heavy ring at the end. They sweep (lash), fly out and pull him along (hook), or catch
## everyone around and draw them in (drag). And the life he drinks (drink).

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

static var _hot: Dictionary = {}
static func iron(c: Color) -> StandardMaterial3D:
	var key := c.to_html(false)
	if not _hot.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.34, 0.3, 0.3).lerp(c, 0.25)
		m.metallic = 0.7
		m.roughness = 0.3
		m.rim_enabled = true
		m.rim = 0.6
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.62
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_hot[key] = m
	return _hot[key]

## A chain of n links, laid afterwards (lay) along any line. The last child is the ring at its end.
static func chain(sp: Spells, n: int, c: Color) -> Node3D:
	var hub := Node3D.new()
	var many := MultiMeshInstance3D.new()
	many.multimesh = MultiMesh.new()
	many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	many.multimesh.mesh = link()
	many.multimesh.instance_count = n
	many.material_override = iron(c)
	many.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 40, 120))
	hub.add_child(many)
	var end := Node3D.new()
	var ring := MeshInstance3D.new()
	ring.mesh = link()
	ring.material_override = iron(c)
	ring.scale = Vector3(0.3, 0.3, 0.42)
	end.add_child(ring)
	end.add_child(sp._halo(0.26, c.darkened(0.25)))
	hub.add_child(end)
	return hub

## Lays it: at(f) is where it is, f of the way from the hand (0) to its end (1).
static func lay(hub: Node3D, at: Callable, much: float = 1.0) -> void:
	var mm := (hub.get_child(0) as MultiMeshInstance3D).multimesh
	var n := mm.instance_count
	var was: Vector3 = at.call(0.0)
	for i in n:
		var to: Vector3 = at.call((i + 1.0) / n)
		var way := to - was
		var long := maxf(way.length(), 0.001)
		var x := way / long
		var side := x.cross(Vector3.UP)
		side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
		var b := Basis(x, side.cross(x), side) if i % 2 == 0 else Basis(x, side, x.cross(side))      # every other one stands on its edge
		mm.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(maxf(long * 1.32, 0.05), 0.2 * much, 0.2 * much)), (was + to) * 0.5))
		was = to
	(hub.get_child(1) as Node3D).position = was
	(hub.get_child(1) as Node3D).scale = Vector3.ONE * maxf(much, 0.01)

## A chain sweeps through arc degrees about p, d in the middle; all the way round it is two, one from each hand. side: 1 or -1, which way.
static func lash(sp: Spells, p: Vector2, d: Vector2, r: float, arc: float, col: Color, sec: float = 0.3, side: float = 0.0) -> void:
	if side == 0.0: side = 1.0 if randf() < 0.5 else -1.0
	var whole := arc >= 330.0
	for q in 2 if whole else 1:
		var way := d.rotated(PI * q)
		var wide := deg_to_rad(230.0 if whole else arc * 1.08)
		sp._show(chain(sp, clampi(roundi(r / 13.0), 9, 24), col), sec, func(n: Node3D, k: float) -> void:
			var go := 1.0 - pow(1.0 - minf(k * 1.3, 1.0), 2.2)
			var out := smoothstep(0.0, 0.22, k) * (1.0 - 0.75 * smoothstep(0.8, 1.0, k))
			lay(n, func(f: float) -> Vector3:
				var a := wide * (clampf(go * 1.3 - 0.3 * f, 0.0, 1.0) - 0.5) * side      # its end comes after the hand
				return Stage.at(p + way.rotated(a) * r * f * out, 46.0 - 22.0 * f + 7.0 * sin(f * 9.0 + k * 14.0) * (1.0 - f)), 1.0 - 0.9 * smoothstep(0.86, 1.0, k)))
		sp.slash(p, way, r, minf(rad_to_deg(wide), 340.0), Color(col, 0.4), sec * 0.85, side, 0.1, 30.0)
	sp.sparks(p + d * r * 0.75, 28.0, 12, r * 0.7, col, d.orthogonal() * side, 0.35)

## It flies out to `to`, holds, and pulls whoever threw it there: the hand end stays with him.
static func hook(sp: Spells, who: Node2D, to: Vector2, col: Color, sec: float = 0.34) -> void:
	var from := who.global_position
	sp._show(chain(sp, clampi(roundi(from.distance_to(to) / 14.0), 8, 26), col), sec, func(n: Node3D, k: float) -> void:
		var me := who.global_position if is_instance_valid(who) else from
		var end := from.lerp(to, minf(k / 0.22, 1.0))
		lay(n, func(f: float) -> Vector3: return Stage.at(me.lerp(end, f), 44.0 - 10.0 * f + 9.0 * sin(f * 12.0) * maxf(0.3 - k, 0.0)), 1.0 - 0.9 * smoothstep(0.85, 1.0, k)))
	sp.sparks(to, 36.0, 16, 90.0, col, Vector2.ZERO, 0.4)

## Eight of them out on every side, and in again with whoever they have caught.
static func drag(sp: Spells, p: Vector2, r: float, col: Color, sec: float = 0.42) -> void:
	for i in 8:
		var w := Vector2.from_angle(TAU * (i + 0.5) / 8.0)
		sp._show(chain(sp, clampi(roundi(r / 20.0), 8, 20), col), sec, func(n: Node3D, k: float) -> void:
			var out := smoothstep(0.0, 0.32, k) * (1.0 - 0.86 * smoothstep(0.42, 1.0, k))
			lay(n, func(f: float) -> Vector3: return Stage.at(p + w.rotated(0.35 * sin(f * 3.0 + k * 5.0) * (1.0 - k)) * r * f * out, 40.0 - 24.0 * f), 1.0 - 0.9 * smoothstep(0.9, 1.0, k)))
	sp.ring(p, r, col, 0.3)

## Balls of lightning on short chains go round him as long as `on` says.
static func balls(sp: Spells, who: Node2D, n: int, r: float, col: Color, on: Callable) -> void:
	var hub := Node3D.new()
	for i in n:
		var c := chain(sp, 9, col)
		var ball := Node3D.new()
		ball.add_child(sp._piece(Spells.mesh("ball"), Spells._stuff(col.lightened(0.35), 1.7, 0.15), Vector3.ZERO, Vector3.ONE * 0.15))
		ball.add_child(sp._halo(0.42, col))
		c.get_child(1).add_child(ball)
		hub.add_child(c)
	var t := [0.0, 0.0]
	sp.ride(who, hub, 0.0, func(h: Node3D, q: Node2D, delta: float) -> void:
		t[0] += delta
		t[1] = move_toward(t[1], 1.0 if on.call() else 0.0, delta * 4.0)
		if t[1] <= 0.0 and t[0] > 0.3: return h.queue_free()
		h.position = Vector3.ZERO
		for i in n:
			var a: float = t[0] * 5.2 + TAU * i / n
			lay(h.get_child(i) as Node3D, func(f: float) -> Vector3: return Stage.at(Stage.where(q) + Vector2.from_angle(a - 0.5 * f * f) * r * f * (t[1] as float), 42.0 + 8.0 * sin(f * 6.0 + t[0] * 7.0) * (1.0 - f)), maxf(t[1], 0.05)))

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
