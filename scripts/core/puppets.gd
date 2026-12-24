class_name Puppets
extends SubViewport
## Real 3D bodies for the flat fight. Every creature that has a model (art/models/<id>.glb) stands in a cell of one shared sheet,
## lit and seen from the floor's own angle, moved by its skeleton; CreatureArt draws that cell where it would draw a painting, so
## sorting, outlines, warnings and hit tests know nothing of it. No model, or no screen: the painting is drawn as before.

const DIR := "res://art/models/"
const SIDE := 3072                ## the sheet
const CELL := 384                 ## one body's cell; a boss takes 2 x 2
const TILT := deg_to_rad(38.0)    ## how far down the eye looks. The floor is seen at 52: a little less shows more of the body
const FILL := 0.46                ## a body's height in its cell: the rest is room for arms and blades

static var _one: Puppets
static var _known: Dictionary = {}

var _cam: Camera3D
var _live: Dictionary = {}        ## instance id of whose body it is -> {who, node, anim, cell, span, seen, yaw, clip}
var _free: Array[Vector2i] = []   ## cells of the grid not taken
var _lamp: DirectionalLight3D

static func has(id: String) -> bool:
	if not _known.has(id):
		_known[id] = DisplayServer.get_name() != "headless" and ResourceLoader.exists(DIR + id + ".glb")
	return _known[id]

static func one(from: Node) -> Puppets:
	if not is_instance_valid(_one):
		_one = Puppets.new()
		from.get_tree().root.add_child(_one)
	return _one

func _init() -> void:
	size = Vector2i(SIDE, SIDE)
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	process_mode = Node.PROCESS_MODE_ALWAYS
	for y in SIDE / CELL:
		for x in SIDE / CELL:
			_free.append(Vector2i(x, y))
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = SIDE / float(CELL)          # one unit is one cell
	_cam.rotation.x = -TILT
	_cam.position = _cam.basis.z * 50.0
	_cam.far = 100.0
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.8)
	env.ambient_light_energy = 0.72
	var sky := ProceduralSkyMaterial.new()   # nobody sees it, but steel and wet hide have something to mirror
	sky.sky_top_color = Color(0.75, 0.78, 0.9)
	sky.sky_horizon_color = Color(1.0, 0.82, 0.62)
	sky.ground_bottom_color = Color(0.12, 0.1, 0.12)
	sky.ground_horizon_color = Color(0.6, 0.45, 0.35)
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.22
	env.adjustment_contrast = 1.12
	_cam.environment = env
	add_child(_cam)
	_lamp = _light(Vector3(-38, 38, 0), Color(1.0, 0.93, 0.84), 1.9)   # the upper left, where every painting has its light
	_light(Vector3(-12, -150, 0), Color(0.6, 0.72, 1.0), 1.1)          # and a cold edge from behind

func _light(deg: Vector3, col: Color, e: float) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = deg
	l.light_color = col
	l.light_energy = e
	add_child(l)
	return l

## Where in the sheet cell c's middle lies in the 3D world (on the plane the eye looks at).
func _spot(c: Vector2i, span: int) -> Vector3:
	var p := (Vector2(c) + Vector2.ONE * span * 0.5) - Vector2.ONE * (SIDE / float(CELL)) * 0.5
	return _cam.basis.x * p.x - _cam.basis.y * p.y

func _take(span: int) -> Vector2i:
	for c in _free:
		var all := true
		for i in span * span:
			all = all and _free.has(c + Vector2i(i % span, i / span))
		if all:
			for i in span * span: _free.erase(c + Vector2i(i % span, i / span))
			return c
	return Vector2i(-1, -1)

## The body of `who`, made on the first call. span 2: a boss.
func body(who: Node, id: String, span: int = 1) -> Dictionary:
	var key := who.get_instance_id()
	if _live.has(key):
		return _live[key]
	var made := load(DIR + id + ".glb") as PackedScene
	if made == null:              # a broken model: his painting serves
		_known[id] = false
		return {}
	var c := _take(span)
	if c.x < 0:
		return {}
	var n: Node3D = made.instantiate()
	add_child(n)
	var box := AABB()
	for m in n.find_children("*", "MeshInstance3D", true, false):
		box = box.merge((m as MeshInstance3D).get_aabb())
	var k := FILL * span / maxf(box.size.y, 0.01)
	n.scale = Vector3.ONE * k
	var ap := n.find_children("*", "AnimationPlayer", true, false)
	var anim: AnimationPlayer = ap[0] if not ap.is_empty() else AnimationPlayer.new()
	if ap.is_empty():
		n.add_child(anim)
		anim.root_node = anim.get_path_to(n)
	var own := anim.has_animation("Blow")   # not shaped like a man: it brings its own few clips
	if not anim.has_animation("Walk"):
		anim.add_animation_library("", _library())
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_live[key] = {"who": who, "node": n, "anim": anim, "cell": c, "span": span, "seen": 0, "yaw": 0.0, "clip": "", "was": "", "mix": 0.0, "k": k, "own": own}
	who.tree_exited.connect(_drop.bind(key))
	return _live[key]

static var _lib: AnimationLibrary
static func _library() -> AnimationLibrary:
	if _lib == null:
		var s: Node = (load(DIR + "clips.glb") as PackedScene).instantiate()
		_lib = (s.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_library("")
		s.free()
	return _lib

## Weapon id -> what each fist holds (art/models/w_*.glb: grip at the origin, its point along +z) as [model, bone, turn (degrees), px it is
## moved along the fingers]. A fist's own axes: y the fingers, z the thumb's side.
const HOLDS: Dictionary = {
	"sword": [["w_sword", "R", Vector3.ZERO]], "hammer": [["w_hammer", "R", Vector3.ZERO]], "spear": [["w_spear", "R", Vector3.ZERO]], "bow": [["w_bow", "L", Vector3.ZERO]], "gun": [["w_gun", "R", Vector3(-90, 0, 0)]],
	"daggers": [["w_dagger", "R", Vector3.ZERO], ["w_dagger", "L", Vector3.ZERO]], "claws": [["w_claw", "R", Vector3(-90, 0, 0)], ["w_claw", "L", Vector3(-90, 0, 0)]]}

## Puts a weapon in his hands (once; a call with the same one does nothing). glow: the colour of a better form, white for none.
func arm(b: Dictionary, weapon: String, glow: Color = Color.WHITE) -> void:
	var key := weapon + glow.to_html()
	if b.is_empty() or b.get("armed", "") == key:
		return
	b["armed"] = key
	for n in b.get("held", []): (n as Node).queue_free()
	var held: Array = []
	var sk := (b.node as Node).find_children("*", "Skeleton3D", true, false)
	if sk.is_empty():
		return
	for h in HOLDS.get(weapon, []):
		if not ResourceLoader.exists(DIR + h[0] + ".glb"):
			continue
		var at := BoneAttachment3D.new()
		at.bone_name = "DEF-hand." + (h[1] as String)
		sk[0].add_child(at)
		var w: Node3D = (load(DIR + h[0] + ".glb") as PackedScene).instantiate()
		w.position = Vector3(0, 0.085, 0)
		w.rotation_degrees = h[2]
		at.add_child(w)
		if glow != Color.WHITE:
			for m in w.find_children("*", "MeshInstance3D", true, false):
				var mt := StandardMaterial3D.new()      # a thin skin of light over the steel
				mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mt.albedo_color = Color(glow.r, glow.g, glow.b, 0.22)
				(m as MeshInstance3D).material_overlay = mt
		held.append(at)
	b["held"] = held

## His armour takes on the light of the set he wears (Color.BLACK: none).
func dye(b: Dictionary, col: Color) -> void:
	if b.is_empty() or b.get("dyed", Color.BLACK) == col:
		return
	b["dyed"] = col
	for m in (b.node as Node).find_children("Body", "MeshInstance3D", true, false):
		if (m as Node).get_parent() is Skeleton3D:
			var mt: StandardMaterial3D = null
			if col != Color.BLACK:
				mt = StandardMaterial3D.new()
				mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mt.albedo_color = Color(col.r, col.g, col.b, 0.045)
			(m as MeshInstance3D).material_overlay = mt

## The body goes over to another node (from the foe to what is left of it).
func pass_on(from: Node, to: Node) -> Dictionary:
	var key := from.get_instance_id()
	if not _live.has(key):
		return {}
	var b: Dictionary = _live[key]
	_live.erase(key)
	b.who = to
	_live[to.get_instance_id()] = b
	to.tree_exited.connect(_drop.bind(to.get_instance_id()))
	return b

func _drop(key: int) -> void:
	if not _live.has(key):
		return
	var b: Dictionary = _live[key]
	_live.erase(key)
	for i in (b.span as int) * (b.span as int):
		_free.append((b.cell as Vector2i) + Vector2i(i % (b.span as int), i / (b.span as int)))
	if is_instance_valid(b.node):
		(b.node as Node).queue_free()

## Poses the body: clip at time t (seconds, looped or held as the clip is), turned to face `to` on the floor.
func pose(b: Dictionary, clip: String, t: float, to: Vector2, dt: float) -> void:
	var n: Node3D = b.node
	var want := atan2(to.x, to.y / sin(TILT)) if to != Vector2.ZERO else b.yaw as float
	b.yaw = lerp_angle(b.yaw as float, want, 1.0 - exp(-14.0 * dt))
	n.rotation = Vector3(0, b.yaw as float, 0)
	n.position = _spot(b.cell as Vector2i, b.span as int) - Vector3.UP * FILL * (b.span as int) * 0.5
	var a: AnimationPlayer = b.anim
	if b.clip != clip:
		a.play(clip, 0.12 if b.clip != "" else 0.0)   # one pose melts into the next
		b.clip = clip
	var len := a.get_animation(clip).length
	a.advance(dt)                                      # carries the blend
	a.seek(fposmod(t, len) if a.get_animation(clip).loop_mode != Animation.LOOP_NONE else clampf(t, 0.0, len - 0.001), true)

## All of it in one: who's body, posed and drawn on ci, h px tall with its feet at `feet`. {} when it has none.
static func show_on(ci: CanvasItem, who: Node, id: String, clip: String, t: float, to: Vector2, h: float, feet_at: Vector2, now: float, col: Color = Color.WHITE, span: int = 1) -> Dictionary:
	if not has(id):
		return {}
	var pp := one(who)
	var b := pp.body(who, id, span)
	if b.is_empty():
		return {}
	var dt := clampf(now - (b.mix as float), 0.0, 0.1)
	pp.pose(b, clip, t, to, dt)
	pp.sway(b, b.get("wind", 0.0) as float, dt)
	b.mix = now
	var s := h / pp.tall(b)
	var r := pp.region(b)
	ci.draw_set_transform(feet_at, 0.0, Vector2.ONE)
	ci.draw_texture_rect_region(pp.get_texture(), Rect2(-pp.feet(b) * s, r.size * s), r, col)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	b.scale = s
	return b

## The cloth that hangs from him: it stands off his back with his speed, trails behind his turns and never quite rests.
## wind: 0 standing .. 1 at a run.
func sway(b: Dictionary, wind: float, dt: float) -> void:
	if b.is_empty():
		return
	if not b.has("cape"):
		var found: Array = []
		var sks := (b.node as Node).find_children("*", "Skeleton3D", true, false)
		if not sks.is_empty():
			b["bones"] = sks[0]
			for c in 5:
				var line: Array = []
				while (sks[0] as Skeleton3D).find_bone("cape%d_%d" % [c, line.size()]) >= 0: line.append((sks[0] as Skeleton3D).find_bone("cape%d_%d" % [c, line.size()]))
				if not line.is_empty(): found.append(line)
		b["cape"] = found
		b["blow"] = 0.0
		b["swing"] = 0.0
		b["yaw0"] = b.yaw
		b["ct"] = 0.0
	if (b.cape as Array).is_empty():
		return
	b.ct += dt
	b.blow = lerpf(b.blow as float, wind, 1.0 - exp(-5.0 * dt))
	b.swing = lerpf(b.swing as float, clampf(angle_difference(b.yaw0 as float, b.yaw as float) / maxf(dt, 0.004) * 0.09, -1.0, 1.0), 1.0 - exp(-7.0 * dt))
	b.yaw0 = b.yaw
	var sk: Skeleton3D = b.bones
	var t: float = b.ct
	for c in (b.cape as Array).size():
		var side := c - ((b.cape as Array).size() - 1) * 0.5
		var above := sk.get_bone_global_pose(sk.get_bone_parent(b.cape[c][0])).basis.orthonormalized()
		for q in (b.cape[c] as Array).size():
			var f := (q + 1.0) / (b.cape[c] as Array).size()
			var ripple := sin(t * (2.0 + 9.0 * (b.blow as float)) - q * 1.3 + c * 0.8) * (0.03 + 0.17 * (b.blow as float)) * f
			var want := Basis.from_euler(Vector3(0.12 + 1.05 * (b.blow as float) * (0.55 + 0.45 * f) + absf(b.swing) * 0.5 * f + ripple, 0.0, -(b.swing as float) * 0.75 * f + side * (0.05 + 0.12 * absf(b.swing))))
			sk.set_bone_pose_rotation(b.cape[c][q], (above.inverse() * want).get_rotation_quaternion())
			above = want

## What of the sheet shows it, where its feet are in there and how many pixels tall it stands.
func region(b: Dictionary) -> Rect2:
	return Rect2(Vector2(b.cell as Vector2i) * CELL, Vector2.ONE * CELL * (b.span as int))

func feet(b: Dictionary) -> Vector2:
	var p := _cam.unproject_position((b.node as Node3D).position)
	return p - region(b).position

func tall(b: Dictionary) -> float:
	return FILL * (b.span as int) * CELL * cos(TILT)
