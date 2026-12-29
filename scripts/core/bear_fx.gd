class_name BearFx
extends RefCounted
## What the bear's spells look like: the floor itself, broken by his weight. Teeth of rock stand up out of it (teeth), slabs of it tilt and fall back (slabs), boulders come
## down on it (boulder). No light and no fire: rock, dust and the marks of his claws. Spells lends the parts, moves them and clears them away.

const DUST := Color(0.36, 0.33, 0.3, 0.42)

static var _dark: StandardMaterial3D
## The rock under the floor: dark and rough, with light along its edges so that it stands out from the floor.
static func stone() -> StandardMaterial3D:
	if _dark == null:
		_dark = StandardMaterial3D.new()
		_dark.albedo_texture = WeaponArt._load("res://art/world/face_14.jpg")
		_dark.normal_enabled = true
		_dark.normal_texture = WeaponArt._load("res://art/world/face_14_n.jpg")
		_dark.normal_scale = 1.4
		_dark.albedo_color = Color(0.74, 0.72, 0.72)
		_dark.uv1_triplanar = true
		_dark.uv1_scale = Vector3.ONE * 0.32
		_dark.roughness = 0.85
		_dark.rim_enabled = true
		_dark.rim = 0.35
		_dark.rim_tint = 0.3
	return _dark

## Teeth of rock: spots is [[where, how high (px), when (s), which way it leans (zero: none)], ...]. They shoot up, stand, and sink again.
static func teeth(sp: Spells, spots: Array, stand: float = 0.7) -> void:
	if spots.is_empty(): return
	var hub := Node3D.new()
	var last := 0.0
	for s: Array in spots:
		var tall := Spells.high(s[1] as float)
		var n := sp._piece(Spells.mesh("spike"), stone(), Stage.at(s[0] as Vector2), Vector3(tall * 0.62, 0.001, tall * 0.62))
		var lean: Vector2 = s[3]
		n.rotation = Vector3(lean.y * 0.6, 0.0, -lean.x * 0.6)
		n.rotate_object_local(Vector3.UP, randf() * TAU)
		hub.add_child(n)
		last = maxf(last, s[2] as float)
	var sec := last + stand + 0.35
	sp._show(hub, sec, func(h: Node3D, k: float) -> void:
		var t := k * sec
		for i in h.get_child_count():
			var s: Array = spots[i]
			var q := t - (s[2] as float)
			var tall := Spells.high(s[1] as float)
			var up := clampf(q / 0.07, 0.0, 1.0)
			up = up * (1.0 + 0.22 * sin(minf(q / 0.2, 1.0) * PI)) * (1.0 - smoothstep(stand, stand + 0.3, q)) if q > 0.0 else 0.0
			var n := h.get_child(i) as Node3D
			n.visible = up > 0.01
			n.scale = Vector3(tall * 0.62, maxf(tall * up, 0.001), tall * 0.62))

## Plates of the floor thrown up on edge, that fall back. spots: [where, how wide (px), when (s), which way it falls].
static func slabs(sp: Spells, spots: Array) -> void:
	var hub := Node3D.new()
	var last := 0.0
	for s: Array in spots:
		var w := (s[1] as float) * Spells.U
		var n := Node3D.new()
		n.position = Stage.at(s[0] as Vector2)
		n.rotation.y = Spells.turn(s[3] as Vector2)
		var plate := sp._piece(Spells.mesh("rock"), stone(), Vector3(w * 0.36, 0, 0), Vector3(w * 0.4, w * 0.13, w * 0.46), Vector3(0, randf() * TAU, 0))
		n.add_child(plate)
		hub.add_child(n)
		last = maxf(last, s[2] as float)
	var sec := last + 0.75
	sp._show(hub, sec, func(h: Node3D, k: float) -> void:
		for i in h.get_child_count():
			var q := clampf((k * sec - (spots[i][2] as float)) / 0.62, 0.0, 1.0)
			var n := h.get_child(i) as Node3D
			n.visible = q > 0.0 and q < 1.0
			var up := sin(pow(q, 0.55) * PI)
			n.rotation.z = 1.25 * up
			n.position.y = 0.16 * up - 0.12 * smoothstep(0.75, 1.0, q))

## One paw, as wide as a cart: four gashes in the air, and teeth of rock out of the floor where it passed.
static func paw(sp: Spells, p: Vector2, d: Vector2, r: float, arc: float, col: Color, side: float) -> void:
	var wide := deg_to_rad(arc)
	for i in 4: sp.slash(p - d * r * 0.12, d, r * (0.6 + 0.16 * i), arc * 0.95, Color(col, 0.0), 0.17, side, 0.24 * side, 58.0 - 11.0 * i)
	var spots: Array = []
	for i in 8:
		var f := i / 7.0
		var w := d.rotated(wide * (f - 0.5) * side)
		spots.append([p + w * r * 0.88 + Vector2(randf_range(-9, 9), randf_range(-7, 7)), randf_range(36.0, 56.0), 0.016 * i + 0.03, w * 0.7])
		if i % 2 == 0: spots.append([p + w * r * 0.6 + Vector2(randf_range(-9, 9), randf_range(-7, 7)), randf_range(20.0, 30.0), 0.016 * i, w * 0.7])
	teeth(sp, spots, 0.5)
	sp.cracks(p + d * r * 0.62, r * 0.62, col, 1.8)
	for i in 3:
		var at := p + d.rotated(wide * (i - 1) * 0.33) * r * 0.75
		sp.smoke(at, 8.0, 3, r * 0.3, DUST, 0.7)
		sp.rubble(at, 4, r * 0.4, 5.0)
	sp.stage.spark(p + d * r * 0.6, Color(1.0, 0.82, 0.6), r * 1.9, 1.8, 0.2)

## His whole weight on one place: two rings of teeth that lean outward, slabs, and dust.
static func slam(sp: Spells, p: Vector2, r: float, col: Color, small: bool = false) -> void:
	var spots: Array = []
	for ring in 2:
		var n := clampi(int(r * (0.55 + 0.4 * ring) / 15.0), 5, 15)
		for i in n:
			var w := Vector2.from_angle(TAU * (i + 0.5 * ring) / n + randf_range(-0.1, 0.1))
			spots.append([p + w * r * (0.48 + 0.42 * ring) * Vector2(1, 0.86), randf_range(26.0, 40.0) + (0.0 if small else 20.0 * ring), 0.05 * ring + randf() * 0.03, w])
	teeth(sp, spots, 0.45 if small else 0.7)
	if not small:
		var plates: Array = []
		for i in 7:
			var w := Vector2.from_angle(TAU * i / 7.0 + randf() * 0.4)
			plates.append([p + w * r * 0.32, r * randf_range(0.2, 0.3), 0.0, w])
		slabs(sp, plates)
	sp.cracks(p, r * 1.05, col, 2.4)
	sp.flash(p, 10.0, r * 0.16, Color(1.0, 0.86, 0.66), 0.1)
	for i in 4 if small else 9: sp.smoke(p + Vector2.from_angle(TAU * i / (4.0 if small else 9.0)) * r * 0.75, 6.0, 3, r * 0.36, DUST, 1.0)
	sp.rubble(p, 8 if small else 18, r, 6.0)
	sp.stage.spark(p, Color(1.0, 0.8, 0.55), r * 2.4, 2.0 if small else 3.4, 0.28)

## A row of teeth across the way of a blow that runs on through the floor.
static func row(sp: Spells, at: Vector2, d: Vector2, w: float) -> void:
	var o := d.orthogonal()
	var spots: Array = []
	for i in 4: spots.append([at + o * w * (i - 1.5) * 0.3 + d * randf_range(-10, 10), randf_range(38.0, 66.0), 0.0, d * 0.7 + o * (i - 1.5) * 0.25])
	teeth(sp, spots, 0.55)
	sp.cracks(at, w * 0.5, Color(0.85, 0.66, 0.42), 1.6)
	sp.rubble(at, 3, w * 0.7, 5.0)
	sp.smoke(at, 6.0, 2, w * 0.45, DUST, 0.8)

## He has run straight through: the floor stands open on both sides of his way.
static func stampede(sp: Spells, from: Vector2, d: Vector2, l: float, w: float, col: Color) -> void:
	var o := d.orthogonal()
	var n := maxi(int(l / 44.0), 3)
	var plates: Array = []
	var spots: Array = []
	for i in n:
		var at := from + d * l * (i + 0.5) / n
		for side: float in [-1.0, 1.0]:
			plates.append([at + o * side * w * randf_range(0.3, 0.42), w * randf_range(0.26, 0.4), 0.012 * i, (o * side + d * randf_range(0.1, 0.8)).normalized()])
			spots.append([at + o * side * w * 0.66 + d * randf_range(-14, 14), randf_range(20.0, 40.0), 0.02 + 0.012 * i, o * side])
		sp.smoke(at, 6.0, 3, w * 0.5, DUST, 0.9)
		if i % 2 == 0: sp.cracks(at, w * 0.6, col, 2.0)
		sp.rubble(at, 3, w * 0.8, 5.0)
	slabs(sp, plates)
	teeth(sp, spots, 0.4)
	for i in 3: sp.slash(from + d * l * 0.94, d, w * (0.62 + 0.16 * i), 120.0, Color(col, 0.0), 0.2, 1.0 if i % 2 == 0 else -1.0, 0.3, 60.0 - 14.0 * i)
	sp.stage.spark(from + d * l, Color(1.0, 0.8, 0.55), w * 3.0, 2.6, 0.3)

## The floor rakes them in: stones roll to the middle from every side, and teeth close about it.
static func rake(sp: Spells, p: Vector2, r: float, sec: float) -> void:
	var hub := Node3D.new()
	var ways: Array = []
	for i in 16:
		ways.append([Vector2.from_angle(TAU * i / 16.0 + randf() * 0.25), randf_range(0.75, 1.05), randf_range(9.0, 17.0)])
		hub.add_child(sp._piece(Spells.mesh("rock"), stone(), Vector3.ZERO, Vector3.ONE * (ways[i][2] as float) * Spells.U))
	sp._show(hub, sec, func(h: Node3D, k: float) -> void:
		for i in h.get_child_count():
			var far := r * (ways[i][1] as float) * (1.0 - 0.85 * k * k)
			var n := h.get_child(i) as Node3D
			n.position = Stage.at(p + ((ways[i][0] as Vector2) * far).rotated(k * 0.6), (ways[i][2] as float) + 14.0 * absf(sin(k * 9.0 + i)))
			n.rotation = Vector3(k * 11.0, float(i), k * 7.0))
	for i in 8:
		var w := Vector2.from_angle(TAU * i / 8.0)
		sp.smoke(p + w * r * 0.8, 6.0, 3, 40.0, DUST, 0.9)
	var spots: Array = []
	for i in 14:
		var w := Vector2.from_angle(TAU * i / 14.0)
		spots.append([p + w * 118.0 * Vector2(1, 0.86), randf_range(38.0, 58.0), sec * 0.55 + 0.01 * i, -w])
	teeth(sp, spots, 0.45)

## A piece of the mountain comes down: grey rock, dust behind it, no fire.
static func boulder(sp: Spells, p: Vector2, r: float, sec: float) -> void:
	var from := Vector2(randf_range(-190.0, 190.0), -70.0)
	var last := [0.0]
	var n := sp._put(Spells.mesh("rock"), stone(), p, 560.0, sec, func(m: MeshInstance3D, k: float) -> void:
		var q := k * k * 0.6 + k * 0.4
		m.position = Stage.at(p + from * (1.0 - q), 560.0 * (1.0 - q) + r * 0.26)
		m.rotation += Vector3(0.09, 0.05, 0.06)
		if k - (last[0] as float) > 0.09:
			last[0] = k
			sp.smoke(p + from * (1.0 - q), 560.0 * (1.0 - q) + r * 0.5, 3, r * 0.4, DUST, 0.7))
	n.scale = Vector3.ONE * r * Spells.U * 0.46
