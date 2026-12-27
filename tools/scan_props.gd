extends SceneTree
## What stands and lies about in the rifts, built here from scanned models (tools/scans.py fetch) and from stone, cloth, bark and crystal made by
## rule, lit once and photographed from the figures' own angle -> art/props/real/f<art>_<kind>.png, art/decals/real/f<art>_<n>.png.
##   godot --path . -s tools/scan_props.gd -- [art...]        (needs a screen; about a minute for all)
const MODELS := "res://tools/_gen/scans/models/%s/%s.gltf"
const TILT := 38.0
const PX := 480
## stone: [scan it is cut from, colour laid on it]; acc: what glows there; cloth: its banners
const PLACE: Dictionary = {
	0: {"tint": Color(0.84, 0.8, 0.84), "acc": Color(1.0, 0.42, 0.12), "cloth": Color(0.36, 0.05, 0.04), "column": "kit stub", "statue": "queen", "rune": "stone"},
	1: {"tint": Color(0.8, 0.8, 0.86), "acc": Color(1.0, 0.5, 0.15), "cloth": Color(0.3, 0.1, 0.04), "column": "kit column", "statue": "bull", "pot": "barrel"},
	2: {"tint": Color(0.8, 0.84, 0.78), "acc": Color(0.6, 1.0, 0.3), "column": "kit stub", "rune": "stone", "pot": "stump", "crystal": "caps"},
	3: {"tint": Color(0.82, 0.82, 0.86), "acc": Color(0.5, 0.72, 1.0), "cloth": Color(0.09, 0.16, 0.42), "column": "kit column", "statue": "horse", "rune": "stone", "crystal": "gem"},
	4: {"tint": Color(0.8, 0.76, 0.84), "acc": Color(1.0, 0.22, 0.28), "cloth": Color(0.3, 0.02, 0.05), "column": "kit column", "statue": "queen", "rune": "stone"},
	6: {"tint": Color(0.76, 0.82, 0.78), "acc": Color(0.35, 0.95, 0.7), "column": "kit column", "statue": "bust", "rune": "tomb", "pot": "urns"},
	7: {"tint": Color(0.66, 0.72, 0.82), "acc": Color(0.55, 0.85, 1.0), "cloth": Color(0.14, 0.22, 0.32), "column": "kit stub", "statue": "queen", "rune": "stone", "crystal": "gem"},
	10: {"tint": Color(0.72, 0.68, 0.62), "acc": Color(1.0, 0.72, 0.35), "column": "kit stub", "statue": "lion", "rune": "stone", "pot": "urns", "tree": "quiver"},
	11: {"tint": Color(0.8, 0.76, 0.76), "acc": Color(1.0, 0.25, 0.2), "cloth": Color(0.45, 0.02, 0.03), "column": "kit column", "statue": "queen", "rune": "tomb"},
	12: {"tint": Color(0.74, 0.78, 0.9), "acc": Color(0.35, 0.95, 0.9), "column": "shard", "rune": "stone", "pot": "caps_small", "crystal": "gem", "tree": "caps_tall"},
	13: {"tint": Color(0.8, 0.8, 0.78), "acc": Color(0.75, 0.95, 0.35), "cloth": Color(0.2, 0.2, 0.1), "column": "lamp", "statue": "bust", "rune": "gate", "pot": "goods", "brazier": "drum"},
	14: {"tint": Color(0.78, 0.76, 0.86), "acc": Color(0.75, 0.5, 1.0), "cloth": Color(0.2, 0.08, 0.34), "column": "kit stub", "statue": "horse", "rune": "stone", "crystal": "gem"},
	15: {"tint": Color(0.72, 0.56, 0.54), "acc": Color(1.0, 0.35, 0.3), "column": "flesh", "statue": "shell", "rune": "flesh_gate", "pot": "egg", "brazier": "bowl"},
	16: {"tint": Color(0.62, 0.52, 0.44), "acc": Color(1.0, 0.72, 0.35), "column": "kit column", "statue": "bust", "rune": "books", "pot": "cabinet"},
}
const KINDS: Array = ["column", "brazier", "statue", "candelabra", "rune", "banner", "pot", "tree", "crystal", "root"]
const LITTER: Dictionary = {      ## six for each place, lying flat
	0: ["estoc", "stones", "branch", "shield", "stones", "stones"], 1: ["planks", "stones", "estoc", "stones", "planks", "shield"], 2: ["branch", "root", "stones", "branch", "root", "branch"], 3: ["stones", "estoc", "stones", "stones", "shield", "stones"],
	4: ["estoc", "stones", "stones", "shield", "stones", "estoc"], 6: ["stones", "planks", "stones", "stones", "branch", "estoc"], 7: ["stones", "branch", "stones", "shield", "branch", "estoc"], 10: ["branch", "stones", "stones", "estoc", "shield", "branch"],
	11: ["stones", "stones", "estoc", "stones", "stones", "shield"], 12: ["stones", "root", "stones", "branch", "stones", "root"], 13: ["planks", "stones", "planks", "stones", "branch", "planks"], 14: ["stones", "estoc", "stones", "shield", "stones", "branch"],
	15: ["root", "stones", "root", "stones", "branch", "root"], 16: ["book", "book", "stones", "book", "planks", "book"]}

var rng := RandomNumberGenerator.new()
var vp: SubViewport
var cam: Camera3D
var art: int
var here: Dictionary
var _kept: Dictionary = {}

func _initialize() -> void: _go()

func _go() -> void:
	await process_frame
	vp = SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.78)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 0.35
	env.ssao_intensity = 3.0
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for l in [[Vector3(-44, -46, 0), Color(1.0, 0.9, 0.76), 1.7, true], [Vector3(-26, 142, 0), Color(0.6, 0.74, 1.0), 1.3, false], [Vector3(-10, 60, 0), Color(1.0, 0.7, 0.5), 0.22, false]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		d.shadow_enabled = l[3]
		d.directional_shadow_max_distance = 30.0
		vp.add_child(d)
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or "walls" in args:
		art = 16
		here = PLACE[16]
		await _front(_shelves(), Vector2(6.4, 2.9), Vector2i(1412, 640), 0.0, "res://art/world/face_16.jpg")
		art = 4
		here = PLACE[4]
		await _front(_palace(), Vector2(14.6, 3.98), Vector2i(2560, 698), 14.0, "res://art/world/hub_wall.jpg")
	for a in PLACE:
		if not args.is_empty() and not str(a) in args: continue
		art = a
		here = PLACE[a]
		var props: Array = ["column"]
		for fd in FloorsData.FLOORS: if fd.art == a: props = fd.props
		for k in KINDS:
			if not k in props: continue
			rng.seed = hash([a, k])
			await _shoot(_build(k), TILT, "res://art/props/real/f%d_%s.png" % [a, k + ("_cold" if k == "brazier" else "")])
		for n in 6:
			rng.seed = hash([a, n])
			await _shoot(_litter(LITTER[a][n]), 90.0, "res://art/decals/real/f%d_%d.png" % [a, n], 150)
		print(a)
	quit()

func _shoot(n: Node3D, tilt: float, path: String, px: int = PX) -> void:
	vp.add_child(n)
	var box := AABB()
	var first := true
	for m in n.find_children("*", "GeometryInstance3D", true, false) + ([n] if n is GeometryInstance3D else []):
		var b := (m as GeometryInstance3D).global_transform * (m as GeometryInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	var r := box.size.length() * 0.5
	cam.rotation_degrees = Vector3(-tilt, 0, 0)
	cam.size = r * 2.1
	cam.position = box.get_center() + cam.basis.z * (r + 4.0)
	cam.near = 0.05
	cam.far = r * 2.0 + 9.0
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	var used := im.get_used_rect()
	im = im.get_region(used)
	var k := float(px) / maxf(im.get_height(), im.get_width() * 0.7)
	if k < 1.0: im.resize(maxi(int(im.get_width() * k), 1), maxi(int(im.get_height() * k), 1), Image.INTERPOLATE_LANCZOS)
	im.save_png(path)
	n.queue_free()
	await process_frame

## A wall seen from the front, so wide and so high (metres), cut exactly there.
func _front(n: Node3D, size: Vector2, px: Vector2i, tilt: float, path: String) -> void:
	vp.add_child(n)
	vp.size = px
	vp.transparent_bg = false
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = size.y * cos(deg_to_rad(tilt)) * 1.0
	cam.rotation_degrees = Vector3(-tilt, 0, 0)
	cam.position = Vector3(0, size.y * 0.5, 0) + cam.basis.z * 8.0
	cam.near = 0.05
	cam.far = 20.0
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_jpg(path, 0.92)
	n.queue_free()
	vp.size = Vector2i(1024, 1024)
	vp.transparent_bg = true
	await process_frame

func _wood(dark: float = 1.0) -> StandardMaterial3D:
	var m := _stone(dark, 0.8, "wood")
	m.albedo_color = Color(0.95, 0.72, 0.5) * dark
	return m

## Cases of books, four bays that meet themselves at the edges.
func _shelves() -> Node3D:
	var n := Node3D.new()
	var w := _wood(1.0)
	var dark := _wood(0.3)
	_put(n, BoxMesh.new(), dark, Vector3(0, 1.45, -0.42), Vector3(9, 3.2, 0.05))
	for y in [0.09, 0.62, 1.05, 1.48, 1.91, 2.34]: _put(n, BoxMesh.new(), w, Vector3(0, y, -0.2), Vector3(9, 0.05, 0.42))
	_put(n, BoxMesh.new(), w, Vector3(0, 0.05, 0.05), Vector3(9, 0.16, 0.2))
	_put(n, BoxMesh.new(), w, Vector3(0, 0.34, -0.02), Vector3(9, 0.5, 0.06))
	for k in 3: _put(n, BoxMesh.new(), _wood([1.2, 0.8, 1.1][k]), Vector3(0, 2.62 + k * 0.1, 0.02 + k * 0.05), Vector3(9, 0.09, 0.2 + k * 0.08))
	var books := []
	for i in 7:      # one bay's books, the same in the bay that comes in from the other side
		var row := []
		rng.seed = 60 + i % 4
		for s in 5:
			var x := 0.0
			while x < 1.34:
				var b := rng.randf_range(0.035, 0.09)
				var h := rng.randf_range(0.24, 0.355)
				var tint: Color = [Color(0.34, 0.09, 0.06), Color(0.12, 0.2, 0.15), Color(0.3, 0.2, 0.1), Color(0.12, 0.13, 0.24), Color(0.4, 0.3, 0.16), Color(0.2, 0.08, 0.1), Color(0.1, 0.09, 0.08)][rng.randi() % 7]
				if rng.randf() < 0.07: x += rng.randf_range(0.08, 0.26)
				row.append([s, x, b, h, tint, rng.randf_range(-0.03, 0.03) if rng.randf() < 0.85 else 0.2])
				x += b + 0.004
		books.append(row)
	for i in 7:
		var x0 := (i - 3) * 1.6 - 0.8
		_put(n, BoxMesh.new(), w, Vector3(x0, 1.3, -0.06), Vector3(0.12, 2.6, 0.32))
		_tube(n, w, Vector3(x0, 0.62, 0.12), 0.05, 0.05, 1.9, 12)
		for y in [0.62, 2.48]: _put(n, BoxMesh.new(), w, Vector3(x0, y, 0.12), Vector3(0.17, 0.1, 0.17))
		for q in 2: _put(n, BoxMesh.new(), _wood(0.7), Vector3(x0 + 0.44 + q * 0.72, 0.34, 0.02), Vector3(0.6, 0.36, 0.05))
		for b in books[posmod(i, 4)]:
			var m := StandardMaterial3D.new()
			m.albedo_color = (b[4] as Color).lerp(Color(0.16, 0.1, 0.07), 0.45) * 0.8
			m.roughness = 0.6
			var y0: float = 0.645 + (b[0] as int) * 0.43
			var at := Vector3(x0 + 0.1 + (b[1] as float), y0 + (b[3] as float) * 0.5, -0.12 + (b[5] as float) * 0.5)
			_put(n, BoxMesh.new(), m, at, Vector3(b[2], b[3], 0.24), Vector3(0, 0, b[5] if absf(b[5]) > 0.1 else 0.0))
			for f in [0.28, -0.3]: _put(n, BoxMesh.new(), _metal(Color(0.62, 0.46, 0.2)), at + Vector3(0, (b[3] as float) * f, 0.118), Vector3((b[2] as float) * 0.98, 0.012, 0.012))
	return n

## The back of the lobby: niches between clustered pillars, a robed queen of stone in every other one, fires at their feet.
func _palace() -> Node3D:
	var n := Node3D.new()
	var m := _stone(1.0, 0.45)
	var back := _stone(0.4, 0.45)
	_put(n, BoxMesh.new(), back, Vector3(0, 2.0, -1.3), Vector3(18, 5, 0.1))
	for x in range(-14, 15): _block(n, m, Vector3(x * 0.56, 0.1, -0.15), Vector3(0.57, 0.26, 0.5))
	for x in range(-14, 15): _block(n, m, Vector3(x * 0.56 + 0.2, 3.82, -0.2), Vector3(0.57, 0.3, 0.6))
	for i in 11:
		var x := (i - 5) * 1.6
		for q in [Vector3(0, 0, 0), Vector3(-0.17, 0, -0.12), Vector3(0.17, 0, -0.12)]: _tube(n, m, Vector3(x, 0.2, -0.1) + q, 0.13, 0.12, 3.0, 16)
		for y in [0.3, 1.7, 3.1]: _block(n, m, Vector3(x, y, -0.1), Vector3(0.58, 0.13, 0.44))
		var c := x + 0.8
		for k in 9:      # a pointed arch
			var a := k / 8.0
			for s in [-1.0, 1.0]: _block(n, m, Vector3(c + s * 0.66 * (1.0 - pow(a, 1.7)), 2.5 + 1.0 * sin(a * PI * 0.5), -0.35), Vector3(0.24, 0.19, 0.42), Vector3(0, 0, s * (1.5 - a * 0.75)))
		for y in range(0, 3): for s in [-1.0, 1.0]: _block(n, m, Vector3(c + s * 0.64, 0.6 + y * 0.72, -0.4), Vector3(0.24, 0.72, 0.4))
		if i % 2 == 0 and i != 4 and i != 5:
			_block(n, m, Vector3(c, 0.35, -0.75), Vector3(0.9, 0.4, 0.8))
			_model(n, "gothic_statue", 1.75, Vector3(c, 0.55, -0.8), 0.0, Color(0.75, 0.68, 0.7))
		elif i != 4 and i != 5:
			for k in 6: _tube(n, _metal(Color(0.16, 0.13, 0.12), 0.5), Vector3(c - 0.4 + k * 0.16, 0.2, -0.7), 0.02, 0.02, 2.9, 6)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.36, 0.14)
			l.light_energy = 3.0
			l.omni_range = 2.4
			l.position = Vector3(c, 0.7, -0.95)
			n.add_child(l)
	for i in 4:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.25)
		l.light_energy = 2.0
		l.omni_range = 2.6
		l.position = Vector3([-4.8, -1.7, 1.7, 4.8][i], 0.9, 0.9)
		n.add_child(l)
	return n

# --- stuffs --------------------------------------------------------------------------------------------------------
func _stone(dark: float = 1.0, scale: float = 0.55, tex: String = "") -> StandardMaterial3D:
	var name := tex if tex != "" else ("face_%d" % art if art != 16 else "wood")
	var m := StandardMaterial3D.new()
	m.albedo_texture = _pic("res://art/world/%s.jpg" % name)
	m.normal_enabled = true
	m.normal_texture = _pic("res://art/world/%s_n.jpg" % name)
	m.normal_scale = 1.3
	m.albedo_color = Color(here.tint) * 1.25 * dark
	m.roughness = 0.85
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m

func _pic(path: String) -> Texture2D:
	if not _kept.has(path):
		var im := Image.load_from_file(ProjectSettings.globalize_path(path))
		if im != null: im.generate_mipmaps()
		_kept[path] = ImageTexture.create_from_image(im) if im != null else null
	return _kept[path]

func _metal(c: Color, rough: float = 0.42) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.55
	m.roughness = rough
	return m

func _glow(c: Color, much: float = 1.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c * 0.4
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = much
	m.roughness = 0.2
	return m

func _put(to: Node3D, mesh: Mesh, m: Material, at: Vector3, size := Vector3.ONE, turn := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	mi.rotation = turn
	mi.scale = size
	to.add_child(mi)
	return mi

func _block(to: Node3D, m: Material, at: Vector3, size: Vector3, turn := Vector3.ZERO) -> void:
	_put(to, Terrain._stone("b%d" % (rng.randi() % 4)), m, at, size, turn)

func _tube(to: Node3D, m: Material, at: Vector3, r0: float, r1: float, h: float, sides: int = 28, turn := Vector3.ZERO) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = h
	c.radial_segments = sides
	_put(to, c, m, at + Vector3(0, h * 0.5, 0), Vector3.ONE, turn)

## A scanned model, h high, its foot at `at`; only: just the parts whose names hold this. tint: laid over its own colours.
func _model(to: Node3D, name: String, h: float, at := Vector3.ZERO, turn: float = 0.0, tint := Color.WHITE, only: String = "", tip := Vector3.ZERO, by_width := false) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var hold := Node3D.new()
	to.add_child(hold)
	if doc.append_from_file(ProjectSettings.globalize_path(MODELS % [name, name]), st) != OK:
		printerr("no model ", name)
		return hold
	var n := doc.generate_scene(st) as Node3D
	hold.add_child(n)
	var box := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if only != "" and not only in String(m.name):
			m.free()
			continue
		var x := (m as MeshInstance3D).transform
		var q := m.get_parent()
		while q != n and q is Node3D:
			x = (q as Node3D).transform * x
			q = q.get_parent()
		var b := x * (m as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
		for i in (m as MeshInstance3D).mesh.get_surface_count():
			var mt := ((m as MeshInstance3D).mesh.surface_get_material(i) as BaseMaterial3D)
			if mt == null: continue
			mt = mt.duplicate()
			mt.albedo_color = mt.albedo_color * tint
			mt.cull_mode = BaseMaterial3D.CULL_DISABLED
			(m as MeshInstance3D).set_surface_override_material(i, mt)
	var k := h / (maxf(box.size.x, box.size.z) if by_width else box.size.y)
	n.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * k
	n.scale = Vector3.ONE * k
	hold.position = at
	hold.rotation = Vector3(tip.x, turn, tip.z)
	return hold

func _pedestal(to: Node3D, w: float, h: float) -> void:
	var m := _stone()
	_block(to, m, Vector3(0, h * 0.12, 0), Vector3(w * 1.25, h * 0.26, w * 1.25))
	_block(to, m, Vector3(0, h * 0.55, 0), Vector3(w * 0.98, h * 0.72, w * 0.98))
	_block(to, m, Vector3(0, h * 0.95, 0), Vector3(w * 1.14, h * 0.14, w * 1.14))

func _rubble(to: Node3D, many: int, r: float, s: float = 0.2) -> void:
	for i in many:
		var a := rng.randf() * TAU
		var k := s * rng.randf_range(0.5, 1.3)
		_put(to, Terrain._stone("r%d" % (rng.randi() % Terrain.BOULDERS)), _stone(), Vector3(cos(a), 0, sin(a)) * r * rng.randf_range(0.7, 1.15) - Vector3(0, k * 0.08, 0), Vector3.ONE * k, Vector3(0, rng.randf() * TAU, 0))

# --- things --------------------------------------------------------------------------------------------------------
func _build(kind: String) -> Node3D:
	var n := Node3D.new()
	call("_a_" + kind, n, here.get(kind, ""))
	return n

func _a_column(n: Node3D, how: String) -> void:
	var m := _stone()
	var gold := _metal(Color(0.62, 0.44, 0.2))
	if how.begins_with("kit "):       # a part of the kit (tools/kit.py), in this place's stone
		var k := MeshInstance3D.new()
		k.mesh = load("res://art/models/kit/%s_b.res" % how.substr(4))
		m.vertex_color_use_as_albedo = true
		k.material_override = m
		n.add_child(k)
		return
	match how:
		"round", "fine":
			var r := 0.33 if how == "round" else 0.27
			_block(n, m, Vector3(0, 0.13, 0), Vector3(1.05, 0.28, 1.05))
			_block(n, m, Vector3(0, 0.34, 0), Vector3(0.86, 0.18, 0.86))
			_tube(n, m, Vector3(0, 0.42, 0), r * 1.3, r * 1.08, 0.14)
			_tube(n, m, Vector3(0, 0.55, 0), r, r * 0.9, 1.95)
			if how == "fine":
				for i in 12:
					var a := TAU * i / 12.0
					_tube(n, m, Vector3(cos(a) * r * 0.9, 0.56, sin(a) * r * 0.9), 0.07, 0.062, 1.92, 8)
				for y in [0.62, 2.38]: _tube(n, gold, Vector3(0, y, 0), r * 1.26, r * 1.26, 0.07)
			else: _tube(n, m, Vector3(0, 1.46, 0), r * 1.1, r * 1.1, 0.1)
			_tube(n, m, Vector3(0, 2.48, 0), r * 0.95, r * 1.45, 0.24)
			_block(n, m, Vector3(0, 2.8, 0), Vector3(0.98, 0.2, 0.98))
			_block(n, m, Vector3(0, 2.96, 0), Vector3(1.1, 0.16, 1.1))
		"square", "iron":
			_block(n, m, Vector3(0, 0.15, 0), Vector3(1.12, 0.32, 1.12))
			for i in 5: _block(n, m, Vector3(0, 0.52 + i * 0.44, 0), Vector3(0.72, 0.46, 0.72), Vector3(0, rng.randf_range(-0.03, 0.03), 0))
			var band := _metal(Color(0.2, 0.17, 0.16), 0.6) if how == "iron" else gold
			for y in ([0.42, 1.18, 1.96, 2.44] if how == "iron" else [0.36, 2.5]):
				var b := BoxMesh.new()
				b.size = Vector3(0.8, 0.1, 0.8)
				_put(n, b, band, Vector3(0, y, 0))
				for sx in [-1, 1]: for k in 3:
					var s := SphereMesh.new()
					s.radius = 0.035
					s.height = 0.07
					_put(n, s, band, Vector3((k - 1) * 0.26, y, 0.41 * sx))
			_block(n, m, Vector3(0, 2.66, 0), Vector3(1.0, 0.24, 1.0))
			_block(n, m, Vector3(0, 2.86, 0), Vector3(1.16, 0.18, 1.16))
		"broken":
			_block(n, m, Vector3(0, 0.13, 0), Vector3(1.05, 0.28, 1.05))
			_tube(n, m, Vector3(0, 0.26, 0), 0.42, 0.36, 0.14)
			for i in 3: _tube(n, m, Vector3(rng.randf_range(-0.03, 0.03), 0.4 + i * 0.5, rng.randf_range(-0.03, 0.03)), 0.335 - i * 0.008, 0.33 - i * 0.008, 0.49, 26)
			_put(n, Terrain._stone("r3"), m, Vector3(0.02, 1.84, 0), Vector3(0.68, 0.6, 0.66))
			_tube(n, m, Vector3(0.82, 0.2, 0.4), 0.3, 0.29, 0.5, 26, Vector3(PI * 0.5, 0, 0.7))
			_rubble(n, 7, 0.8)
		"shard":
			for i in 6: _put(n, Terrain._stone("r%d" % [7, 8, 10][i % 3]), m, Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.2, 0.2)), Vector3(0.75, rng.randf_range(2.6, 5.4) * (0.6 if i > 1 else 1.0), 0.65), Vector3(rng.randf_range(-0.12, 0.12), rng.randf() * TAU, rng.randf_range(-0.16, 0.16)))
			_rubble(n, 6, 0.6)
		"lamp":
			_model(n, "street_lamp_01", 3.4, Vector3.ZERO, 0.6, Color(0.8, 0.78, 0.7))
			var s := SphereMesh.new()
			s.radius = 0.13
			s.height = 0.26
			_put(n, s, _glow(here.acc, 3.0), Vector3(0, 3.02, 0))
		"flesh":
			_grown(n, _stone(1.0, 0.8), Vector3.ZERO, Vector3.UP, 0.5, 2.6, 0, 0.2)
			for i in 6: _grown(n, _stone(1.0, 0.8), Vector3(0, 0.1, 0), Vector3(cos(TAU * i / 6.0), 0.5, sin(TAU * i / 6.0)).normalized(), 0.16, 0.8, 0, 0.5)

func _a_brazier(n: Node3D, how: String) -> void:
	var fire := _glow(Color(here.acc).lerp(Color(1.0, 0.4, 0.08), 0.5), 0.9)
	if how == "drum":
		_model(n, "barrel_stove", 0.9, Vector3.ZERO, 0.4, Color(0.8, 0.74, 0.7))
		_tube(n, fire, Vector3(0, 0.84, 0), 0.24, 0.24, 0.02)
		return
	var iron := _metal(Color(0.2, 0.17, 0.155), 0.55)
	if art in [0, 2, 7, 10, 14, 15]:      # a bowl of stone on a stone
		_block(n, _stone(), Vector3(0, 0.14, 0), Vector3(0.7, 0.3, 0.7))
		_tube(n, _stone(), Vector3(0, 0.28, 0), 0.2, 0.15, 0.34, 16)
		_tube(n, _stone(), Vector3(0, 0.6, 0), 0.17, 0.46, 0.26, 20)
		_tube(n, iron, Vector3(0, 0.82, 0), 0.48, 0.48, 0.05, 20)
	else:                             # a bowl of iron on three legs
		for i in 3:
			var a := TAU * i / 3.0 + 0.5
			_tube(n, iron, Vector3(cos(a) * 0.27, 0, sin(a) * 0.27), 0.035, 0.045, 0.72, 8, Vector3(sin(a) * -0.16, 0, cos(a) * 0.16))
		_tube(n, iron, Vector3(0, 0.3, 0), 0.24, 0.24, 0.035, 16)
		_tube(n, iron, Vector3(0, 0.6, 0), 0.15, 0.44, 0.24, 20)
		_tube(n, iron, Vector3(0, 0.82, 0), 0.47, 0.47, 0.05, 20)
		for i in 8: _tube(n, iron, Vector3(cos(TAU * i / 8.0) * 0.46, 0.84, sin(TAU * i / 8.0) * 0.46), 0.03, 0.004, 0.16, 6)
	_tube(n, fire, Vector3(0, 0.862, 0), 0.4, 0.4, 0.02, 20)
	for i in 26: _put(n, Terrain._stone("r%d" % (i % 5)), _stone(0.12) if i % 5 != 0 else fire, Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.33 * sqrt(i / 26.0) + Vector3(0, 0.84, 0), Vector3.ONE * rng.randf_range(0.13, 0.22), Vector3(0, rng.randf() * TAU, 0))

func _a_statue(n: Node3D, how: String) -> void:
	var t: Color = Color(here.tint).lerp(Color.WHITE, 0.25)
	match how:
		"queen":
			_pedestal(n, 1.0, 0.5)
			_model(n, "gothic_statue", 1.9, Vector3(0, 0.5, 0), rng.randf_range(-0.25, 0.25), t * 0.8)
		"horse":
			_pedestal(n, 0.9, 0.6)
			_model(n, "horse_statue_01", 1.75, Vector3(0, 0.6, 0), 0.5, Color(0.62, 0.6, 0.62) * t)
		"bull":
			_pedestal(n, 0.8, 1.0)
			_model(n, "bull_head", 1.15, Vector3(0, 1.0, 0), 0.3, Color(1.5, 1.2, 1.0))
		"lion":
			_pedestal(n, 0.95, 0.85)
			_model(n, "lion_head", 1.3, Vector3(0, 0.85, 0), 0.25, Color(3.2, 2.5, 1.7))
		"bust":
			_pedestal(n, 0.66, 1.0)
			_model(n, "marble_bust_01", 0.95, Vector3(0, 1.0, 0), 0.35, Color(0.7, 0.68, 0.64) * t)
		"shell":
			_rubble(n, 5, 0.5, 0.35)
			_model(n, "lambis_shell", 1.7, Vector3(0, 0.05, 0), 0.7, Color(0.9, 0.42, 0.38), "", Vector3(0.5, 0, 0.2))

func _a_candelabra(n: Node3D, _how: String) -> void:
	var c := _model(n, "brass_candleholders", 1.5, Vector3.ZERO, 0.45, Color(0.62, 0.55, 0.5), "03")
	var top: Dictionary = {}      # a flame on every candle: where the model is highest, piece by piece
	for m in c.find_children("*", "MeshInstance3D", true, false):
		var x := Transform3D.IDENTITY
		var q: Node = m
		while q != n:
			x = (q as Node3D).transform * x
			q = q.get_parent()
		for v in ((m as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var p := x * v
			var key := Vector2i(roundi(p.x / 0.09), roundi(p.z / 0.09))
			if p.y > 0.95 and (not top.has(key) or top[key].y < p.y): top[key] = p
	var lit := []
	var all := top.values()
	all.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y > b.y)
	for p: Vector3 in all:
		if lit.any(func(o: Vector3) -> bool: return Vector2(o.x - p.x, o.z - p.z).length() < 0.13) or lit.size() >= 7: continue
		lit.append(p)
		var s := SphereMesh.new()
		s.radius = 0.022
		s.height = 0.1
		_put(n, s, _glow(Color(1.0, 0.72, 0.3), 4.0), p + Vector3(0, 0.05, 0))

func _a_rune(n: Node3D, how: String) -> void:
	match how:
		"stone":
			var m := _stone()
			_block(n, m, Vector3(0, 0.85, 0), Vector3(0.78, 1.8, 0.36), Vector3(-0.05, 0.2, 0.05))
			_put(n, Terrain._stone("r5"), m, Vector3(0, 1.62, 0), Vector3(0.72, 0.62, 0.38), Vector3(0, 0.3, 0.1))
			for i in 3:
				var l := Label3D.new()
				l.text = "ᚦᛟᛉᚱᛏᛒᚺᛇ"[rng.randi() % 8]
				var f := SystemFont.new()
				f.font_names = PackedStringArray(["Segoe UI Historic"])
				l.font = f
				l.font_size = 96
				l.outline_size = 0
				l.pixel_size = 0.0036
				l.modulate = Color(here.acc).lerp(Color.WHITE, 0.25)
				l.position = Vector3(0.05, 1.42 - i * 0.4, 0.25)
				l.rotation = Vector3(-0.05, 0.2, 0.05)
				n.add_child(l)
			_rubble(n, 8, 0.55)
		"tomb":
			var m := _stone()
			_block(n, m, Vector3(0, 0.1, 0), Vector3(2.3, 0.22, 1.15))
			_block(n, m, Vector3(0, 0.42, 0), Vector3(2.0, 0.56, 0.88))
			for i in 5: _block(n, m, Vector3(-0.8 + i * 0.4, 0.42, 0.45), Vector3(0.11, 0.5, 0.1))
			_block(n, m, Vector3(0.05, 0.78, 0.05), Vector3(2.16, 0.2, 1.0), Vector3(0, 0.09, 0.02))
			_block(n, m, Vector3(0.05, 0.92, 0.05), Vector3(1.7, 0.16, 0.6), Vector3(0, 0.09, 0.02))
			_rubble(n, 4, 1.1, 0.16)
		"gate":
			_model(n, "large_iron_gate", 2.6, Vector3.ZERO, 0.0, Color(0.9, 0.9, 0.85))
			for x in [-1.55, 1.55]:
				for i in 5: _block(n, _stone(), Vector3(x, 0.25 + i * 0.5, 0), Vector3(0.52, 0.52, 0.52), Vector3(0, rng.randf_range(-0.04, 0.04), 0))
				_block(n, _stone(), Vector3(x, 2.66, 0), Vector3(0.7, 0.18, 0.7))
		"flesh_gate":
			for sx in [-1.0, 1.0]:
				for i in 5: _grown(n, _stone(1.0, 0.8), Vector3(sx * (0.9 - i * 0.05), 0, -0.3 + i * 0.16), Vector3(-sx * 0.42, 1.0, 0.0).normalized(), 0.12, 1.5, 0, 0.35)
		"books":
			for k in 4:
				var y := 0.0
				var at := Vector3([-0.34, 0.24, 0.0, 0.62][k], 0, [0.0, -0.12, 0.42, 0.3][k])
				for i in [9, 12, 4, 3][k]:
					var b := BoxMesh.new()
					b.size = Vector3(rng.randf_range(0.36, 0.5), rng.randf_range(0.06, 0.13), rng.randf_range(0.28, 0.38))
					var turn := Vector3(0, rng.randf_range(-0.4, 0.4), 0)
					var m := StandardMaterial3D.new()
					m.albedo_color = [Color(0.15, 0.045, 0.035), Color(0.06, 0.085, 0.07), Color(0.13, 0.09, 0.05), Color(0.06, 0.06, 0.09), Color(0.18, 0.13, 0.07)][rng.randi() % 5]
					m.roughness = 0.7
					_put(n, b, m, at + Vector3(rng.randf_range(-0.04, 0.04), y + b.size.y * 0.5, 0), Vector3.ONE, turn)
					var pg := BoxMesh.new()
					pg.size = b.size * Vector3(0.94, 0.72, 1.02)
					var pm := StandardMaterial3D.new()
					pm.albedo_color = Color(0.42, 0.35, 0.24)
					_put(n, pg, pm, at + Vector3(0.012, y + b.size.y * 0.5, 0.006), Vector3.ONE, turn)
					y += b.size.y

func _a_banner(n: Node3D, _how: String) -> void:
	var iron := _metal(Color(0.24, 0.19, 0.15), 0.5)
	_tube(n, iron, Vector3(-0.75, 2.55, 0), 0.03, 0.03, 1.5, 8, Vector3(0, 0, 0))
	n.get_child(0).rotation.z = PI * 0.5
	n.get_child(0).position = Vector3(0, 2.55, 0)
	for x in [-0.78, 0.78]:
		var s := SphereMesh.new()
		s.radius = 0.06
		s.height = 0.12
		_put(n, s, iron, Vector3(x, 2.55, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := FastNoiseLite.new()
	w.seed = rng.randi()
	var nx := 40
	var ny := 70
	for j in ny + 1: for i in nx + 1:
		var u := float(i) / nx
		var v := float(j) / ny
		var fall := 2.0 + 0.3 * w.get_noise_1d(u * 160.0) + (0.28 if absf(u - 0.5) < 0.22 else 0.0) * (1.0 - absf(u - 0.5) / 0.22)
		st.set_uv(Vector2(u, v))
		st.add_vertex(Vector3((u - 0.5) * 1.2 * (1.0 - v * 0.06), 2.53 - v * fall, sin(u * 19.0 + v * 2.2 + w.get_noise_1d(v * 60.0) * 2.0) * (0.03 + 0.05 * v) + 0.05))
	for j in ny: for i in nx:
		var a := j * (nx + 1) + i
		for q in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]: st.add_index(q)
	st.generate_normals()
	var im := Image.create(240, 440, false, Image.FORMAT_RGB8)      # its cloth: a border, and a sign of rays round an eye
	var base: Color = here.cloth
	var gold := Color(0.62, 0.46, 0.2)
	for y in 440: for x in 240:
		var p := Vector2(x - 120, y - 170)
		var weave := 0.9 + 0.1 * float((x + y) % 2) + 0.16 * w.get_noise_2d(x * 1.2, y * 0.5) - 0.25 * smoothstep(250.0, 440.0, float(y)) * (0.5 + w.get_noise_2d(x * 3.0, y * 3.0))
		var c := base * weave
		var r := p.length()
		var ray := absf(fposmod(p.angle() / TAU * 12.0, 1.0) - 0.5)
		if (absf(x - 120) > 98 and absf(x - 120) < 106) or absf(r - 30.0) < 4.0 or (r > 38.0 and r < 38.0 + 26.0 * (1.0 - ray * 2.0) + 6.0) or (absf(p.y) < 13.0 * (1.0 - absf(p.x) / 26.0) and r > 6.0 and absf(p.x) < 26.0): c = gold * weave
		im.set_pixel(x, y, c)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.albedo_color = Color(0.95, 0.95, 0.95)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.95
	_put(n, st.commit(), m, Vector3.ZERO)

func _a_pot(n: Node3D, how: String) -> void:
	match how:
		"barrel":
			_model(n, "wine_barrel_01", 0.95, Vector3(-0.3, 0, 0), 0.2, Color(0.72, 0.66, 0.62))
			_model(n, "wooden_crate_01", 0.6, Vector3(0.62, 0, 0.25), -0.35, Color(0.62, 0.56, 0.54))
			_model(n, "wooden_bucket_01", 0.36, Vector3(0.1, 0, 0.78), 0.8, Color(0.7, 0.64, 0.6))
		"goods":
			_model(n, "wooden_crate_02", 0.75, Vector3(0.35, 0, -0.1), 0.3, Color(0.58, 0.56, 0.5))
			_model(n, "wine_barrel_01", 0.95, Vector3(-0.55, 0, 0.0), 1.2, Color(0.62, 0.6, 0.54))
			_model(n, "wicker_basket_01", 0.4, Vector3(0.0, 0, 0.72), 0.4, Color(0.72, 0.7, 0.62))
			_model(n, "wooden_bucket_01", 0.36, Vector3(0.86, 0, 0.62), 0.0, Color(0.62, 0.6, 0.55))
		"stump":
			_model(n, "tree_stump_01", 0.8, Vector3.ZERO, 0.4, Color(0.72, 0.76, 0.6))
			for i in 4: _cap(n, Vector3(rng.randf_range(-0.5, 0.5), 0.0, 0.5 + rng.randf_range(0.0, 0.25)), rng.randf_range(0.12, 0.22), rng.randf_range(0.14, 0.3))
		"urns":
			var t: Color = Color(here.tint) * Color(0.62, 0.52, 0.42)
			_model(n, "ceramic_vase_04", 0.85, Vector3(-0.32, 0, 0), 0.4, t)
			_model(n, "ceramic_vase_02", 0.62, Vector3(0.42, 0, 0.12), 0.0, t * 0.85)
			_model(n, "ceramic_pot", 0.4, Vector3(0.05, 0, 0.55), 0.7, Color(0.75, 0.7, 0.62))
		"caps_small":
			for i in 9: _cap(n, Vector3(rng.randf_range(-0.6, 0.6), 0.0, rng.randf_range(-0.35, 0.45)), rng.randf_range(0.14, 0.34), rng.randf_range(0.2, 0.7))
			_rubble(n, 5, 0.6)
		"egg":
			for i in 5:
				var s := SphereMesh.new()
				s.radius = 0.5
				s.height = 1.25
				var k := [1.0, 0.72, 0.6, 0.45, 0.5][i] as float
				_put(n, s, _stone(1.0, 1.3), Vector3([0.0, 0.62, -0.58, 0.3, -0.25][i], 0.52 * k, [0.0, 0.15, 0.2, 0.55, 0.6][i]), Vector3.ONE * k, Vector3(rng.randf_range(-0.15, 0.15), rng.randf() * TAU, rng.randf_range(-0.2, 0.2)))
			for i in 7: _grown(n, _stone(1.0, 0.8), Vector3(rng.randf_range(-0.7, 0.7), 0, rng.randf_range(0.1, 0.7)), Vector3(rng.randf_range(-1, 1), 0.35, rng.randf_range(-0.2, 1)).normalized(), 0.05, 0.5, 0, 0.5)
		"cabinet":
			_model(n, "GothicCabinet_01", 1.9, Vector3.ZERO, 0.0, Color(0.72, 0.62, 0.55))

func _a_tree(n: Node3D, how: String) -> void:
	if how == "quiver":
		_model(n, "dead_quiver_trunk", 2.6, Vector3.ZERO, 0.5, Color(0.85, 0.74, 0.6))
		for i in 6: _model(n, "dead_quiver_branch_01", 0.8, Vector3(0, 2.3, 0), TAU * i / 6.0, Color(0.85, 0.74, 0.6), "", Vector3(0.5, 0, 0.3))
		_rubble(n, 6, 0.4, 0.25)
		return
	if how == "caps_tall":
		_cap(n, Vector3.ZERO, 0.95, 2.4)
		_cap(n, Vector3(0.7, 0, 0.3), 0.5, 1.3)
		_cap(n, Vector3(-0.66, 0, 0.35), 0.4, 0.9)
		_rubble(n, 6, 0.6, 0.3)
		return
	var bark := _stone(1.0, 0.9, "bark")
	for i in 7: _grown(n, bark, Vector3(0, 0.12, 0), Vector3(cos(TAU * i / 7.0), -0.05, sin(TAU * i / 7.0)).normalized(), 0.15, 0.9, 0, 0.45)
	_grown(n, bark, Vector3.ZERO, Vector3(0.05, 1, 0), 0.34, 1.7, 4, 0.3)

func _a_crystal(n: Node3D, how: String) -> void:
	if how == "caps":
		for i in 8: _cap(n, Vector3(rng.randf_range(-0.5, 0.5), 0.0, rng.randf_range(-0.3, 0.4)), rng.randf_range(0.16, 0.36), rng.randf_range(0.25, 0.9))
		_rubble(n, 5, 0.55)
		return
	var c: Color = here.acc
	for i in 11:
		var far := i / 11.0
		var a := rng.randf() * TAU
		var lean := far * 0.75
		var h := (1.7 - far * 1.1) * rng.randf_range(0.8, 1.1)
		var r := h * rng.randf_range(0.1, 0.14)
		var m := StandardMaterial3D.new()
		m.albedo_color = c.darkened(0.62).lerp(Color(0.3, 0.3, 0.4), 0.3)
		m.emission_enabled = true
		m.emission = c.darkened(0.2)
		m.emission_energy_multiplier = rng.randf_range(0.04, 0.3)
		m.roughness = 0.12
		m.metallic_specular = 0.9
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tip := Vector3(r * rng.randf_range(-0.3, 0.3), h, r * rng.randf_range(-0.3, 0.3))
		for k in 6:
			var p := func(q: int, y: float, s: float) -> Vector3: return Vector3(cos(TAU * q / 6.0) * r * s, y, sin(TAU * q / 6.0) * r * s)
			var lo0: Vector3 = p.call(k, 0.0, 0.8)
			var lo1: Vector3 = p.call(k + 1, 0.0, 0.8)
			var hi0: Vector3 = p.call(k, h * (0.76 + 0.05 * (k % 2)), 1.0)
			var hi1: Vector3 = p.call(k + 1, h * (0.76 + 0.05 * ((k + 1) % 6 % 2)), 1.0)
			for q: Vector3 in [lo0, hi0, lo1, lo1, hi0, hi1, hi0, tip, hi1]: st.add_vertex(q)
		st.generate_normals()
		_put(n, st.commit(), m, Vector3(cos(a), 0, sin(a) * 0.6) * far * 0.42 - Vector3(0, 0.08, 0), Vector3.ONE, Vector3(sin(a) * lean, 0, -cos(a) * lean))
	_rubble(n, 9, 0.5, 0.3)

func _a_root(n: Node3D, _how: String) -> void:
	var m := _stone(1.0, 0.8) if art == 15 else _stone(1.0, 0.9, "bark")
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf_range(-0.2, 0.2)
		_grown(n, m, Vector3(cos(a) * 0.12, 0, sin(a) * 0.12), Vector3(cos(a), rng.randf_range(0.5, 2.2), sin(a) * 0.6).normalized(), rng.randf_range(0.07, 0.13), rng.randf_range(0.7, 1.3), 1, 0.75)
	_rubble(n, 5, 0.6)

## A mushroom: a lathe of cap and stem, its underside alight.
func _cap(n: Node3D, at: Vector3, r: float, h: float) -> void:
	var c: Color = here.acc
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := PackedVector2Array([Vector2(0, r * 0.62), Vector2(r * 0.35, r * 0.57), Vector2(r * 0.7, r * 0.38), Vector2(r * 0.94, r * 0.12), Vector2(r, -r * 0.05), Vector2(r * 0.93, -r * 0.1), Vector2(r * 0.4, r * 0.04), Vector2(r * 0.15, r * 0.02)])
	for i in 24: for k in side.size() - 1:
		var p := func(q: int, s: Vector2) -> Vector3: return Vector3(cos(TAU * q / 24.0) * s.x, s.y, sin(TAU * q / 24.0) * s.x)
		for v: Vector3 in [p.call(i, side[k]), p.call(i, side[k + 1]), p.call(i + 1, side[k]), p.call(i + 1, side[k]), p.call(i, side[k + 1]), p.call(i + 1, side[k + 1])]: st.add_vertex(v)
	st.index()
	st.generate_normals()
	var m := _stone(0.8, 1.6, "bark")
	m.albedo_color = m.albedo_color * c.lerp(Color(0.8, 0.7, 0.6), 0.55)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.16
	var lean := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
	_put(n, st.commit(), m, at + Vector3(-lean.z * h, h, lean.x * h), Vector3.ONE, lean)
	_tube(n, _stone(1.1, 1.6, "bark"), at, r * 0.24, r * 0.14, h + r * 0.1, 10, lean)
	_tube(n, _glow(c, 1.1), at + Vector3(-lean.z * h, h - r * 0.1, lean.x * h), r * 0.7, r * 0.86, r * 0.03, 20, lean)

## What grows: a limb that bends as it goes and parts into others. wild: how much it bends.
func _grown(n: Node3D, m: Material, at: Vector3, dir: Vector3, r: float, long: float, parts: int, wild: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 9
	var p := at
	var d := dir
	var rings := []
	for i in steps + 1:
		var f := float(i) / steps
		var side := d.cross(Vector3(0.3, 0.2, 1.0)).normalized()
		var up := side.cross(d).normalized()
		var rr := r * lerpf(1.0, 0.62 if parts > 0 else 0.06, f) * (1.0 + 0.5 * exp(-f * 9.0) * float(parts > 2))
		var ring := PackedVector3Array()
		for k in 9: ring.append(p + (side * cos(TAU * k / 9.0) + up * sin(TAU * k / 9.0)) * rr * (1.0 + 0.16 * sin(k * 2.7 + f * 5.0)))
		rings.append(ring)
		p += d * long / steps
		d = (d + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 0.8), rng.randf_range(-1, 1)) * wild * 0.55).normalized()
	for i in steps: for k in 9:
		var q := (k + 1) % 9
		for v: Vector3 in [rings[i][k], rings[i + 1][k], rings[i][q], rings[i][q], rings[i + 1][k], rings[i + 1][q]]: st.add_vertex(v)
	st.index()
	st.generate_normals()
	_put(n, st.commit(), m, Vector3.ZERO)
	if parts <= 0: return
	for i in (3 if parts > 1 else 2):
		var out := (d + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.1, 0.7), rng.randf_range(-1, 1)) * 0.85).normalized()
		_grown(n, m, p - d * r * 0.3, out, r * 0.6, long * rng.randf_range(0.55, 0.78), parts - 1, wild * 1.2)

# --- what lies flat ------------------------------------------------------------------------------------------------
func _litter(what: String) -> Node3D:
	var n := Node3D.new()
	match what:
		"estoc": _model(n, "antique_estoc", 1.1, Vector3.ZERO, rng.randf() * TAU, Color(0.7, 0.68, 0.66), "", Vector3(PI * 0.5, 0, 0))
		"shield": _model(n, "kite_shield", 0.9, Vector3.ZERO, rng.randf() * TAU, Color(0.55, 0.5, 0.48), "", Vector3(-PI * 0.5, 0, 0))
		"goblet": _model(n, "brass_goblets", 0.3, Vector3.ZERO, rng.randf() * TAU, Color(0.8, 0.75, 0.7), "", Vector3(PI * 0.42, 0, 0))
		"branch": _model(n, "dry_branches_medium_01", 1.1, Vector3.ZERO, rng.randf() * TAU, Color(0.62, 0.56, 0.5) * Color(here.tint), "", Vector3.ZERO, true)
		"planks": _model(n, "wooden_barrels_01", 1.5, Vector3.ZERO, rng.randf() * TAU, Color(0.62, 0.56, 0.5), "", Vector3.ZERO, true)
		"root":
			for i in 3: _grown(n, _stone(1.0, 0.8) if art == 15 else _stone(1.0, 0.9, "bark"), Vector3.ZERO, Vector3(cos(i * 2.1 + rng.randf()), 0.04, sin(i * 2.1)).normalized(), 0.07, 0.8, 1, 0.5)
		"book":
			for i in rng.randi_range(1, 3):
				var b := BoxMesh.new()
				b.size = Vector3(0.36, 0.08, 0.27)
				var m := StandardMaterial3D.new()
				m.albedo_color = [Color(0.15, 0.045, 0.035), Color(0.06, 0.085, 0.07), Color(0.13, 0.09, 0.05), Color(0.06, 0.06, 0.09)][rng.randi() % 4]
				_put(n, b, m, Vector3(rng.randf_range(-0.3, 0.3), 0.04, rng.randf_range(-0.3, 0.3)), Vector3.ONE, Vector3(0, rng.randf() * TAU, 0))
		_:
			for i in rng.randi_range(5, 9): _put(n, Terrain._stone("r%d" % (rng.randi() % Terrain.BOULDERS)), _stone(), Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.4, 0.4)), Vector3.ONE * rng.randf_range(0.08, 0.3), Vector3(0, rng.randf() * TAU, 0))
	return n
