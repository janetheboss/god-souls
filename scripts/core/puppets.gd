class_name Puppets
extends SubViewport
## Real 3D bodies for the flat fight. Every creature that has a model (art/models/<id>.glb) stands in a cell of one shared sheet,
## lit and seen from the floor's own angle, moved by its skeleton; CreatureArt draws that cell where it would draw a painting, so
## sorting, outlines, warnings and hit tests know nothing of it. No model, or no screen: the painting is drawn as before.

const DIR := "res://art/models/"
const CELL := 384                 ## one body's cell; a boss takes 2 x 2
const WIDE := 6                   ## cells to a side: room for 36, and every pixel of it is painted again with every picture
const MORE := Vector2i(10, 6)     ## a second sheet for whoever comes on top of them, the hordes: it is painted only while somebody stands in it,
const SMALL := 256                ## and less finely, a cell so many px
const THERE := 100                ## its cells are counted from this row on
const TILT := deg_to_rad(38.0)    ## how far down the eye looks. The floor is seen at 52: a little less shows more of the body
const FILL := 0.46                ## a body's height in its cell: the rest is room for arms and blades

static var _one: Puppets
static var _known: Dictionary = {}

var _cam: Camera3D
var _live: Dictionary = {}        ## instance id of whose body it is -> {who, node, anim, cell, span, seen, yaw, clip}
var _free: Array[Vector2i] = []   ## cells of the grid not taken, the second sheet's last
var _more: SubViewport
var _cam_more: Camera3D
var _lamp: DirectionalLight3D

static func has(id: String) -> bool:
	if not _known.has(id):
		_known[id] = DisplayServer.get_name() != "headless" and ResourceLoader.exists(DIR + id + ".glb")
	return _known[id]

static var _kept: Dictionary = {}  ## id -> its model, held while it may be met (null: still on its way)
## Who may be met from now on: their models are fetched beside the game, those of nobody expected are let go.
static func expect(ids: Array) -> void:
	for id: String in _kept.keys():
		if not id in ids:
			if _kept[id] == null and not Cores.drop(DIR + id + ".glb"):
				if Cores.busy(DIR + id + ".glb"): continue      # let go next time: to wait for it here once brought the engine down
				_model(id)
			_kept.erase(id)
	for id: String in ids:
		if has(id) and not _kept.has(id):
			Cores.want(DIR + id + ".glb")
			_kept[id] = null

## Those who live on the floor he comes to: it stays dark until they have been read (Game.behind), or the first pack he meets would be waited for in the open.
static var near: Array = []
static func ready() -> bool:
	return near.all(func(id: String) -> bool: return _kept.get(id, 0) != null or not Cores.busy(DIR + id + ".glb"))

static var _his: Dictionary = {}   ## what he, his shapes and his helpers are made of and hold: read once, or every spirit he calls would stop the game to read it again
static func _of_his(name: String) -> PackedScene:
	if _his.get(name) == null: _his[name] = Cores.take(DIR + name + ".glb")
	return _his[name] as PackedScene
## What the spells on his bar will need: fetched beside the game, before he calls for it.
static func soon(ids: Array) -> void:
	for id: String in ids:
		if has(id) and not _his.has(id):
			Cores.want(DIR + id + ".glb")
			_his[id] = null

static func _model(id: String) -> PackedScene:
	if not _kept.has(id): return _of_his(id) if id in BY_THE_HERO or ClassData.FORMS.has(id) or HelpersData.ALLIES.has(id) or id == "horse" else load(DIR + id + ".glb") as PackedScene
	if _kept[id] == null: _kept[id] = Cores.take(DIR + id + ".glb")
	return _kept[id] as PackedScene

static func one(from: Node) -> Puppets:
	if not is_instance_valid(_one):
		_one = Puppets.new()
		from.get_tree().root.add_child(_one)
	return _one

func _init() -> void:
	if _foe == null:      # here, while the town is made ready, and not when the first foe comes: it took a tenth of a second
		_foe = Shader.new()
		_foe.code = FOE
	transparent_bg = true
	own_world_3d = true
	Looks.fit(self, Viewport.MSAA_4X)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.rotation.x = -TILT
	_cam.position = _cam.basis.z * 50.0
	_cam.far = 100.0
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.66, 0.68, 0.8)
	env.ambient_light_energy = 0.7
	var sky := ProceduralSkyMaterial.new()   # nobody sees it, but steel and wet hide have something to mirror
	sky.sky_top_color = Color(0.75, 0.78, 0.9)
	sky.sky_horizon_color = Color(1.0, 0.82, 0.62)
	sky.ground_bottom_color = Color(0.12, 0.1, 0.12)
	sky.ground_horizon_color = Color(0.6, 0.45, 0.35)
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.2
	_cam.environment = env
	add_child(_cam)
	size = Vector2i.ONE * CELL * WIDE
	_cam.size = WIDE          # one unit is one cell
	_more = SubViewport.new()      # it looks at another part of the same world
	_more.transparent_bg = true
	Looks.fit(_more, Viewport.MSAA_4X)
	_more.size = MORE * SMALL
	_more.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_cam_more = Camera3D.new()
	_cam_more.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam_more.rotation = _cam.rotation
	_cam_more.position = _cam.position + _cam.basis.x * AWAY
	_cam_more.far = _cam.far
	_cam_more.size = MORE.y
	_cam_more.environment = env
	_more.add_child(_cam_more)
	add_child(_more)
	for y in WIDE: for x in WIDE: _free.append(Vector2i(x, y))
	for y in MORE.y: for x in MORE.x: _free.append(Vector2i(x, THERE + y))
	_lamp = _light(Vector3(-38, 38, 0), Color(1.0, 0.93, 0.84), 1.9)   # the upper left, where every painting has its light
	_light(Vector3(-24, -152, 0), Color(0.55, 0.72, 1.0), 2.4)         # and a cold edge from behind
	_light(Vector3(-20, -30, 0), Color(1.0, 0.62, 0.36), 0.5)          # what the fires throw back from the right

func _light(deg: Vector3, col: Color, e: float) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = deg
	l.light_color = col
	l.light_energy = e
	add_child(l)
	return l

const AWAY := 60.0      ## units between what the one eye sees and the other

## The sheet he stands in.
func sheet(b: Dictionary) -> Texture2D:
	return (_more if (b.cell as Vector2i).y >= THERE else self as SubViewport).get_texture()

## Past a hundred pictures a second the bodies are painted for every other one: they glide on with each, and their limbs still move some seventy times.
## This sheet is half of what the graphics card has to do.
var _rests: bool = false
func _process(_d: float) -> void:
	_rests = Engine.get_frames_per_second() > 100.0 and Engine.get_process_frames() % 2 == 1
	render_target_update_mode = SubViewport.UPDATE_DISABLED if _rests or _live.is_empty() else SubViewport.UPDATE_ONCE      # (nobody stands in it on the title)
	_more.render_target_update_mode = render_target_update_mode if _live.values().any(func(b: Dictionary) -> bool: return (b.cell as Vector2i).y >= THERE) else SubViewport.UPDATE_DISABLED

## Where in the sheet cell c's middle lies in the 3D world (on the plane the eye looks at).
func _spot(c: Vector2i, span: int) -> Vector3:
	var there := c.y >= THERE
	var p := Vector2(c.x, c.y - THERE if there else c.y) + Vector2.ONE * span * 0.5 - (Vector2(MORE) if there else Vector2.ONE * WIDE) * 0.5
	return _cam.basis.x * (p.x + (AWAY if there else 0.0)) - _cam.basis.y * p.y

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
	var was: Dictionary = _live.get(key, {})
	if not was.is_empty():
		if was.id == id: return was
		if was.others.has(id):
			var b: Dictionary = was.others[id]
			_aside(was)
			was.others.erase(id)
			b.cell = was.cell
			b.yaw = was.yaw
			b.clip = ""               # no movement of long ago melts into the next
			if b.has("off_d"): b.off_t = b.off_d
			(b.node as Node3D).visible = true
			_live[key] = b
			return b
		if was.span != span:
			_drop(key)
			was = {}
	var made := _model(id)
	if made == null:              # a broken model: his painting serves
		_known[id] = false
		return {}
	var c: Vector2i = _take(span) if was.is_empty() else was.cell
	if c.x < 0:
		return {}
	if not was.is_empty(): _aside(was)
	var n: Node3D = made.instantiate()
	add_child(n)
	(_more if c.y >= THERE else self as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE      # painted with this very picture (_process), or he would be seen in the shape of who stood there before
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
		anim.add_animation_library("", _library() if id in BY_THE_HERO and not who is Ally else _plain())
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_live[key] = {"id": id, "who": who, "node": n, "anim": anim, "cell": c, "span": span, "seen": 0, "yaw": was.get("yaw", 0.0), "clip": "", "was": "", "mix": 0.0, "k": k, "own": own, "others": was.get("others", {})}
	if not who.tree_exited.is_connected(_drop.bind(key)):   # let go while out of sight, and made again
		who.tree_exited.connect(_drop.bind(key))
	return _live[key]

## Another body from now on: another class, or the beast. This one waits in the same place, unseen and dressed as it is: made anew at each change of shape,
## which is each time a druid claws at someone, it stopped the game for two or three pictures.
func _aside(b: Dictionary) -> void:
	(b.node as Node3D).visible = false
	b.others[b.id] = b

## The same without the fingers: more than half of all bones, and on a foe a few px high nobody sees them move.
static var _bare: AnimationLibrary
static func _plain() -> AnimationLibrary:
	if _bare == null:
		_bare = AnimationLibrary.new()
		for n in _library().get_animation_list():
			var a: Animation = _library().get_animation(n).duplicate()
			for i in range(a.get_track_count() - 1, -1, -1):
				var path := str(a.track_get_path(i))
				if path.contains("DEF-f_") or path.contains("DEF-thumb"): a.remove_track(i)
			_bare.add_animation(n, a)
	return _bare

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
	"sword": [["w_sword", "R", Vector3.ZERO]], "hammer": [["w_hammer", "R", Vector3.ZERO]], "spear": [["w_spear", "R", Vector3.ZERO]], "trident": [["w_trident", "R", Vector3.ZERO]], "bow": [["w_bow", "L", Vector3.ZERO]], "crossbow": [["w_crossbow", "R", Vector3(-90, 0, 90)]], "knife": [["w_dagger", "R", Vector3.ZERO]], "shield": [["w_shield", "L", Vector3.ZERO]], "book": [["w_book", "L", Vector3.ZERO]],
	"daggers": [["w_dagger", "R", Vector3.ZERO], ["w_dagger", "L", Vector3.ZERO]], "claws": [["w_claw", "R", Vector3(-90, 0, 0)], ["w_claw", "L", Vector3(-90, 0, 0)]],
	"staff": [["w_staff", "R", Vector3.ZERO]], "axe": [["w_axe", "R", Vector3.ZERO]], "orb": [], "none": []}
## Some have a shape of their own (tools/slab.py): item -> as HOLDS.
const GREAT: Dictionary = {"w_sword_ascalon": [["w_slab", "R", Vector3.ZERO]], "w_sword_hrotti": [["w_slab_gold", "R", Vector3.ZERO]]}
const BY_THE_HERO: Array[String] = ["hero", "hunter", "druid", "monk", "mage"]      ## bodies whose fingers close round what they hold

## The war horse in its own colours: the lamps the bodies stand in are warm and strong, and would bleach polished steel and grey hair into gold.
func steel(b: Dictionary) -> void:
	if b.is_empty() or b.has("steel"): return
	b["steel"] = true
	for m in (b.node as Node).find_children("*", "MeshInstance3D", true, false):
		for i in (m as MeshInstance3D).mesh.get_surface_count():
			var skin := (m as MeshInstance3D).get_active_material(i).duplicate() as BaseMaterial3D
			skin.albedo_color = skin.albedo_color * Color(0.45, 0.53, 0.67)
			skin.metallic_specular = 0.35
			(m as MeshInstance3D).set_surface_override_material(i, skin)

## Puts a weapon in his hands (once; a call with the same one does nothing). glow: the colour of a better form, white for none; id: which one it is (of the orbs
## each has its own shape).
func arm(b: Dictionary, weapon: String, glow: Color = Color.WHITE, id: String = "") -> void:
	var key := weapon + glow.to_html() + (id if weapon == "orb" or GREAT.has(id) else "")
	if b.is_empty() or b.get("armed", "") == key:
		return
	b["armed"] = key
	for n in b.get("held", []): (n as Node).queue_free()
	var held: Array = []
	var sk := (b.node as Node).find_children("*", "Skeleton3D", true, false)
	if sk.is_empty():
		return
	for h in (GREAT.get(id, HOLDS.get(weapon, [])) as Array):
		if not ResourceLoader.exists(DIR + h[0] + ".glb"):
			continue
		var at := BoneAttachment3D.new()
		at.bone_name = "DEF-hand." + (h[1] as String)
		sk[0].add_child(at)
		var w: Node3D = _of_his(h[0] as String).instantiate()
		w.position = Vector3(0, 0.085, 0)
		w.rotation_degrees = h[2]
		at.add_child(w)
		if GREAT.has(id): w.scale = Vector3.ONE * 1.14
		if h[0] == "w_shield" or GREAT.has(id):      # its white enamel, or bare iron, would burn out under the lamps he is painted in
			for m in w.find_children("*", "MeshInstance3D", true, false):
				for i in (m as MeshInstance3D).mesh.get_surface_count():
					var skin := (m as MeshInstance3D).get_active_material(i).duplicate() as BaseMaterial3D
					skin.albedo_color = skin.albedo_color * (Color(0.42, 0.42, 0.42) if not GREAT.has(id) else Color(0.42, 0.44, 0.49))
					if GREAT.has(id):      # polished it would show nothing but his lamps
						skin.metallic = 0.0
						skin.metallic_specular = 0.3
					(m as MeshInstance3D).set_surface_override_material(i, skin)
		if glow != Color.WHITE and not GREAT.has(id):
			for m in w.find_children("*", "MeshInstance3D", true, false):
				var mt := StandardMaterial3D.new()      # a thin skin of light over the steel
				mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mt.albedo_color = Color(glow.r, glow.g, glow.b, 0.07 if weapon in ["staff", "axe", "claws", "book", "shield", "trident", "crossbow"] else 0.22)      # wood would drown in it
				(m as MeshInstance3D).material_overlay = mt
		held.append(at)
	if weapon == "orb":          # it hangs over his open hand and burns in its own colour
		var ba := BoneAttachment3D.new()
		ba.bone_name = "DEF-hand.L"
		sk[0].add_child(ba)
		var mi: Node3D = Auras.thing(id) if id != "" else null
		if mi == null: mi = ball(glow if glow != Color.WHITE else Color(0.45, 0.65, 1.0))
		mi.scale = Vector3.ONE * (0.22 if id == "" else 0.3)
		for m in mi.find_children("*", "MeshInstance3D", true, false):      # the light he is painted in is stronger than the town's: it would bleach it
			for i in (m as MeshInstance3D).mesh.get_surface_count():
				var skin := (m as MeshInstance3D).get_active_material(i).duplicate() as StandardMaterial3D
				skin.albedo_color = skin.albedo_color * Color(0.4, 0.4, 0.4)
				skin.emission_energy_multiplier *= 0.5
				(m as MeshInstance3D).set_surface_override_material(i, skin)
		mi.position = Vector3(0.0, 0.16, 0.1)
		ba.add_child(mi)
		held.append(ba)
	if weapon == "chains":      # wound about both fists, their ends hanging straight down however he holds his hands
		for side in ["R", "L"]:
			var ba := BoneAttachment3D.new()
			ba.bone_name = "DEF-hand." + side
			sk[0].add_child(ba)
			var hang := Hanging.new()
			hang.position = Vector3(0.0, 0.06, 0.0)
			ba.add_child(hang)
			held.append(ba)
	b["held"] = held

## A chain that hangs from a fist, and swings after it.
class Hanging extends Node3D:
	var _was := Vector3.ZERO
	var _swing := Vector3.ZERO
	func _ready() -> void:
		var iron := ChainFx.iron(Color(1.0, 0.36, 0.08))
		for i in 3:      # round the fist
			var w := MeshInstance3D.new()
			w.mesh = ChainFx.link()
			w.material_override = iron
			w.scale = Vector3(0.17, 0.12, 0.26)
			w.set_instance_shader_parameter("warm", 0.25)
			w.position = Vector3(0, 0.03 - 0.035 * i, 0)
			w.rotation = Vector3(0.15 * i, 0.5 * i, 0.1)
			add_child(w)
		for i in 6:
			var l := MeshInstance3D.new()
			l.mesh = ChainFx.link() if i < 5 else ChainFx.blade()
			l.material_override = iron
			l.set_instance_shader_parameter("warm", 0.1 + 0.13 * i)
			l.scale = Vector3(0.105, 0.085, 0.085)
			add_child(l)
	func _process(delta: float) -> void:
		var at := global_position
		var v := (at - _was) / maxf(delta, 0.001)
		_was = at
		_swing = _swing.lerp((-v * 0.05).limit_length(0.8), minf(delta * 9.0, 1.0))
		var big := global_basis.get_scale().x
		var p := Vector3.ZERO
		for i in 6:
			var way := (Vector3.DOWN + _swing * (0.35 + 0.16 * i)).normalized()
			var l := get_child(3 + i) as Node3D
			var x := way
			var z := x.cross(Vector3.FORWARD if absf(x.z) < 0.9 else Vector3.RIGHT).normalized()
			var y := z.cross(x)
			var s := l.scale
			p += way * (0.074 if i < 5 else 0.09) * big
			l.global_transform = Transform3D((Basis(x, y, z) if i % 2 == 0 else Basis(x, z, -y)) * Basis.from_scale(Vector3(0.095, 0.075, 0.075) * big if i < 5 else Vector3(0.3, 0.42, 0.3) * big), at + p - way * (0.03 if i < 5 else 0.07) * big)

## A seer's stone, one unit through.
static func ball(c: Color) -> MeshInstance3D:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c.darkened(0.6)
	mt.roughness = 0.08
	mt.emission_enabled = true
	mt.emission = c
	mt.emission_energy_multiplier = 0.55
	mt.rim_enabled = true
	var mesh := SphereMesh.new()
	mesh.material = mt
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return mi

## His cloth and steel in the colours of the set that dresses him (a LookData.SETS row, {} for his own); bare: his own head makes way for a helm.
func dye(b: Dictionary, look: Dictionary, bare: bool = false) -> void:
	var key := str(look.hash()) + str(bare)
	if b.is_empty() or b.get("dyed", "") == key:
		return
	b["dyed"] = key
	for m in (b.node as Node).find_children("Body", "MeshInstance3D", true, false):
		if not (m as Node).get_parent() is Skeleton3D:
			continue
		var mi := m as MeshInstance3D
		var own := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var mt := ShaderMaterial.new()
		mt.shader = _dress_shader()
		mt.set_shader_parameter("skin", own.albedo_texture)
		mt.set_shader_parameter("orm", own.metallic_texture)
		mt.set_shader_parameter("bumps", own.normal_texture)
		mt.set_shader_parameter("bare", bare)
		mt.set_shader_parameter("face", b.id != "hero")       # skin, beard and hood stay as they are
		mt.set_shader_parameter("gloss", MATT.get(b.id, [0.5])[0])
		mt.set_shader_parameter("deep", MATT.get(b.id, [0.5, 1.0])[1])
		if not look.is_empty():
			var c: Color = look.cloth
			var s: Color = look.metal
			mt.set_shader_parameter("cloth", Vector3(c.r, c.g, c.b))
			mt.set_shader_parameter("metal", Vector3(s.r, s.g, s.b))
			mt.set_shader_parameter("metal_mix", look.mix)
			mt.set_shader_parameter("cloth_mix", 1.0)
		mi.set_surface_override_material(0, mt)

## The skin of a creature: its own paint, lifted out of the black; what glows on it glows; and what has been done to it shows on the body itself:
## frost creeps over it, fire eats into it, venom runs in its veins, rage and an elite's power burn along its edge.
const FOE := """shader_type spatial;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D orm : filter_linear_mipmap; uniform sampler2D bumps : hint_normal, filter_linear_mipmap; uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0); uniform vec4 ember : source_color = vec4(0.0); uniform vec4 edge : source_color = vec4(0.0); uniform vec4 ills = vec4(0.0);      // frost, fire, venom, rage
uniform float gone = 0.0;
uniform vec4 force_a : source_color = vec4(0.0); uniform vec4 force_b : source_color = vec4(0.0);      // an elite: what its first two powers are
void fragment() {
	vec3 c = texture(skin, UV).rgb; vec3 o = texture(orm, UV).rgb; float n = texture(noise, UV * 5.0).r; float n2 = texture(noise, UV * 13.0 + 0.4).r; float l = dot(c, vec3(0.3, 0.59, 0.11));
	float hi = max(c.r, max(c.g, c.b)); float lit = ember.a * smoothstep(0.92, 0.985, dot(normalize(c + 0.002), normalize(ember.rgb + 0.002))) * smoothstep(0.1, 0.45, hi);
	c = c * tint * mix(1.3, 0.8, smoothstep(0.0, 0.3, l)); float rough = o.g; float metal = o.b; vec3 shine = c * lit * 3.2 * (0.85 + 0.15 * sin(TIME * 2.3));
	float f = smoothstep(1.0 - ills.x * 1.05, 1.15 - ills.x * 0.95, n * 0.7 + n2 * 0.4 + 0.1); c = mix(c, vec3(0.17, 0.36, 0.58) * (0.3 + l * 1.7) + smoothstep(0.62, 0.75, n2) * 0.12, f * 0.8); rough = mix(rough, 0.16, f); metal *= 1.0 - f; shine *= 1.0 - f; shine += vec3(0.05, 0.11, 0.2) * f;
	float char_ = ills.y * smoothstep(0.3, 0.6, n + 0.15); c *= 1.0 - char_ * 0.45; shine += vec3(1.0, 0.3, 0.05) * ills.y * (smoothstep(0.03, 0.0, abs(n - 0.5 - 0.02 * sin(TIME * 5.0 + UV.x * 30.0))) * 0.5 + 0.03);
	c = mix(c, c * vec3(0.55, 1.15, 0.4), ills.z * 0.8); shine += vec3(0.28, 0.95, 0.12) * ills.z * smoothstep(0.05, 0.0, abs(n2 - 0.52)) * 0.6;
	NORMAL_MAP = texture(bumps, UV).rgb;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6); shine += edge.rgb * edge.a * rim * 1.3 + vec3(1.0, 0.13, 0.05) * ills.w * (rim * 1.4 + 0.025) * (0.8 + 0.2 * sin(TIME * 11.0));
	if (force_a.a > 0.0) {      // it runs in its veins, and beats
		float m = texture(noise, UV * 2.6 + vec2(TIME * 0.05, -TIME * 0.11)).r; float m2 = texture(noise, UV * 4.1 - vec2(TIME * 0.07, TIME * 0.05) + 0.6).r; float beat = 0.7 + 0.3 * sin(TIME * 3.4 + UV.y * 9.0);
		shine += force_a.rgb * force_a.a * (smoothstep(0.045, 0.0, abs(m - 0.5)) * 0.6 + smoothstep(0.62, 0.8, m) * 0.08) * beat + force_b.rgb * force_b.a * smoothstep(0.035, 0.0, abs(m2 - 0.47)) * 0.5 * (1.7 - beat) + mix(force_a.rgb, force_b.rgb, 0.5 + 0.5 * sin(TIME * 1.3)) * rim * 0.6 * force_a.a;
	}
	if (gone > 0.0) { float e = n * 0.6 + n2 * 0.4 - gone * 1.1 + 0.1; if (e < 0.0) discard; shine += vec3(1.0, 0.4, 0.1) * smoothstep(0.07, 0.0, e) * 2.0; c *= smoothstep(0.0, 0.2, e); }
	ALBEDO = c; ROUGHNESS = rough; METALLIC = metal; SPECULAR = 0.45; EMISSION = shine;
}"""
## What glows on them: a colour in their own paint
const EMBER: Dictionary = {"gravemaker": "ff6a18", "mountain_smith": "ff5a18", "reed_wicker": "ff7a20", "ash_drake": "ff5a20", "salamander_queen": "ff7a20", "obsidian_guard": "ff4020", "boiler_brute": "ff9030", "spring_spider": "ff2818", "cinder_hulk": "ff4a22", "ash_thrall": "ff7a20", "gate_hound": "ff5a18", "lava_hound": "ff7a18", "infernal_slime": "ff8a20", "spawnling": "ffc030", "seraph_knight": "50a8ff", "forge_cultist": "ff8020", "bramble_brute": "60ff50", "storm_wisp": "60b0ff",
	"soul_leaper": "a040ff", "stitched_ogre": "ff2a18", "root_stalker": "60ff60", "tome_mimic": "ff8a28", "prism_watcher": "b060ff", "geode_golem": "a040f0", "lantern_ghoul": "e0f060", "plague_doctor": "80f030", "void_acolyte": "8030ff", "cursed_sentinel": "40ff60", "candle_monk": "ffc060",
	"iron_scribe": "ff8a30", "soulforge_mage": "ffa040", "brood_bearer": "ff3020", "shade_stalker": "ff3030", "forge_titan": "ff7a20", "rime_colossus": "50b8ff", "thousand_eye": "c040ff", "sirocco": "ffb040", "geode_queen": "40e0f0", "lantern_jaw": "50f0ff",
	"stitched_king": "ff2020", "bell_tyrant": "70ff70", "grand_organist": "ff3020", "heart_tree": "a0ff50", "god_king": "a050ff", "ossuary_giant": "ffb040"}
## A colour laid over the paint of some, to part them from each other at a glance
const DYE: Dictionary = {"old_barnacle": Color(0.78, 0.66, 0.6), "last_ferryman": Color(0.72, 0.66, 0.56), "iron_regent": Color(0.62, 0.56, 0.5), "brass_soldier": Color(1.3, 1.15, 0.9), "step_colossus": Color(0.95, 1.06, 1.12), "stone_lion": Color(0.9, 0.95, 1.02), "step_pilgrim": Color(1.4, 1.28, 1.1), "ash_drake": Color(0.3, 0.2, 0.18), "obsidian_guard": Color(0.5, 0.46, 0.5), "cinder_shaman": Color(0.5, 0.42, 0.4), "drowned_mate": Color(0.62, 0.9, 0.95), "bog_toad": Color(0.52, 0.45, 0.33), "bog_mother": Color(0.9, 0.85, 0.7), "spawnling": Color(1.35, 0.55, 0.45), "root_stalker": Color(0.85, 1.05, 0.8), "carrion_rat": Color(0.95, 0.9, 0.75), "ash_thrall": Color(1.55, 1.28, 1.1), "forge_titan": Color(0.6, 0.52, 0.5), "ossuary_giant": Color(0.84, 0.86, 0.72), "bell_tyrant": Color(1.45, 1.6, 1.3), "rift_walker": Color(0.72, 0.42, 1.05), "infernal_slime": Color(1.1, 0.9, 0.8)}
## What some carry: [weapon (HOLDS), a shield as well]
const ARMED: Dictionary[String, String] = {"trench_dead": "sword", "dead_bowman": "bow", "brass_soldier": "spear", "iron_regent": "hammer", "astral_sentinel": "spear", "fallen_champion": "hammer", "stitched_ogre": "axe", "gate_warden": "hammer", "god_king": "sword", "storm_archon": "sword"}
static var _foe: Shader
func skin(b: Dictionary, e: Enemy) -> void:
	if not b.has("skins"):
		b["skins"] = []
		b["ills"] = Vector4.ZERO
		var rm := e.get_parent() as Room
		var air := Color(rm.fd.get("sky", "ffffff")) if rm != null else Color.WHITE
		if ARMED.has(e.def_id) and not b.own: arm(b, ARMED[e.def_id])
		var tint := Color.WHITE.lerp(air / maxf(air.get_luminance(), 0.1), 0.16) * (DYE.get(e.def_id, Color.WHITE) as Color)
		if rm != null and not e is Boss and not e.def_id in (rm.fd.enemies as Array): tint = tint.lerp((rm.fd.accent as Color) / maxf((rm.fd.accent as Color).get_luminance(), 0.45), 0.13)       # far from home it takes on the colours of the place
		for m in (b.node as Node).find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var own := mi.mesh.surface_get_material(i) as BaseMaterial3D
				if own == null or own.albedo_texture == null or own.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: continue
				var mt := ShaderMaterial.new()
				mt.shader = _foe
				for q: Array in [["skin", own.albedo_texture], ["orm", own.metallic_texture], ["bumps", own.normal_texture], ["noise", Spells.noise()], ["tint", Vector3(tint.r, tint.g, tint.b)], ["ember", Color(EMBER[e.def_id]) if EMBER.has(e.def_id) else Color(0, 0, 0, 0)],
					["edge", {"champion": Color(0.35, 0.6, 1.0, 0.9), "leader": Color(1.0, 0.72, 0.2, 0.9), "guard": Color(0.85, 0.5, 0.2, 0.5)}.get(e.kind, Color(0, 0, 0, 0))]]: mt.set_shader_parameter(q[0], q[1])
				if e.kit != null and not e is Boss:
					var much := 0.9 if e.elite else 0.45
					mt.set_shader_parameter("force_a", Color(e.kit._col(e.kit.powers[0]), much))
					mt.set_shader_parameter("force_b", Color(e.kit._col(e.kit.powers[1 % e.kit.powers.size()]), much))
				mi.set_surface_override_material(i, mt)
				b.skins.append(mt)
	var want := Vector4(1.0 if e.chill_t > 0.0 else 0.0, 1.0 if e._burn_t > 0.0 else 0.0, 1.0 if e.status.has("poison") else 0.0, (0.3 if e is Boss else 0.8) if e.mad or e.haste_t > 0.0 else 0.0)
	var now: Vector4 = b.ills
	if now != want:
		b.ills = now.lerp(want, 0.14) if now.distance_to(want) > 0.03 else want
		for mt: ShaderMaterial in b.skins: mt.set_shader_parameter("ills", b.ills)

const MATT: Dictionary = {"bear": [0.12, 1.25], "wolf": [0.14, 1.3], "stag": [0.2, 1.6], "druid": [0.14, 1.0], "monk": [0.2, 1.1], "mage": [0.3, 1.1], "hunter": [0.25, 1.05]}      ## fur and linen: how little they shine, how much deeper they are under these lamps
static var _dress: Shader
static func _dress_shader() -> Shader:
	if _dress == null:
		_dress = Shader.new()
		_dress.code = """shader_type spatial;
uniform sampler2D skin; uniform sampler2D orm; uniform sampler2D bumps : hint_normal;
uniform vec3 cloth = vec3(1.0); uniform vec3 metal = vec3(1.0); uniform float cloth_mix = 0.0; uniform float metal_mix = 0.0; uniform bool bare = false; uniform bool face = false; uniform float gloss = 0.5; uniform float deep = 1.0;
void fragment() {
	if (bare && UV2.x > 0.5) discard;
	vec3 c = texture(skin, UV).rgb;
	float mx = max(c.r, max(c.g, c.b));
	float dyed = face ? 1.0 - smoothstep(0.3, 0.6, UV2.x) : 1.0;
	float red = smoothstep(0.07, 0.17, c.r - max(c.g, c.b)) * cloth_mix * dyed;
	vec3 iron = mix(vec3(dot(metal, vec3(0.333))), metal, 0.65) * dot(c, vec3(0.333)) * 1.1;
	c = mix(mix(c, iron, metal_mix * dyed), min(cloth * (pow(mx, 0.9) * 1.05), vec3(0.85)), red);
	float cape = smoothstep(0.07, 0.17, c.r - max(c.g, c.b)) * (1.0 - cloth_mix);      // his own red: under these lights it burnt out to one flat colour
	c *= mix(mix(0.82, 0.6, cape), 1.0, cloth_mix);
	ALBEDO = pow(c * deep, vec3(2.2));
	vec3 o = texture(orm, UV).rgb;
	ROUGHNESS = mix(o.g, 0.95, cape); METALLIC = o.b * (1.0 - max(red, cape)); SPECULAR = mix(gloss, 0.15, cape);
	NORMAL_MAP = texture(bumps, UV).rgb;
}"""
	return _dress

## What he wears over it: a helm or crown, both shoulders (art/models/wr_<id>.glb: centred, one high, looking along +z), and on his back
## the emblem of his set. "" for none. True when a closed helm hides his head.
func wear(b: Dictionary, head: String, pads: String, back: Texture2D) -> bool:
	var shut := has("wr_" + head) and not LookData.CROWNS.has(head)
	var key := head + pads + (back.resource_path if back != null else "")
	if b.is_empty() or b.get("worn", "") == key:
		return shut
	b["worn"] = key
	for n in b.get("wearing", []): (n as Node).queue_free()
	var on: Array = []
	var sk := (b.node as Node).find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var hang := func(bone: String, what: Node3D, at: Vector3, size: Vector3) -> void:      # upright and looking ahead when he stands straight
		var ba := BoneAttachment3D.new()
		ba.bone_name = bone
		sk.add_child(ba)
		var rest := sk.get_bone_global_rest(sk.find_bone(bone))
		what.transform = rest.affine_inverse() * Transform3D(Basis.from_scale(size), rest.origin + at)
		ba.add_child(what)
		on.append(ba)
	if LookData.CROWNS.has(head):      # crowns are a few px high: one ring, each in its own metal
		if has("wr_h_laurel"):
			var ring: Node3D = _of_his("wr_h_laurel").instantiate()
			var sid := RelicsData.get_def(head).set as String
			if sid != "" or LookData.CROWN_METAL.has(head):
				var m: Color = LookData.SETS[sid].metal if sid != "" else LookData.CROWN_METAL[head]
				for mi in ring.find_children("*", "MeshInstance3D", true, false):
					var mt := ((mi as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
					mt.albedo_texture = null
					mt.albedo_color = Color(m.r, m.g, m.b) * 0.5
					(mi as MeshInstance3D).set_surface_override_material(0, mt)
			hang.call("DEF-head", ring, Vector3(0, 0.23, 0.0), Vector3.ONE * 0.29)
	elif has("wr_" + head):
		hang.call("DEF-head", _of_his("wr_" + head).instantiate(), Vector3(0, 0.12, 0.02), Vector3.ONE * 0.4)
	if has("wr_" + pads):
		for side in ["R", "L"]:
			hang.call("DEF-shoulder." + side, _of_his("wr_" + pads).instantiate(), Vector3(-0.18 if side == "R" else 0.18, -0.05, -0.1), Vector3(1 if side == "R" else -1, 1, 1) * (0.6 if pads == "g_jade_shoulders" else 0.43))      # on the shoulder, not on the arm: it would turn over with every blow
	if back != null:
		var q := QuadMesh.new()
		q.size = Vector2(back.get_size()) / maxf(back.get_width(), back.get_height()) * 0.95
		var mt := StandardMaterial3D.new()
		mt.albedo_texture = back
		mt.albedo_color = Color(0.36, 0.37, 0.4)       # it faces the lamp squarely: at its own brightness it burns out
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mt.roughness = 0.7
		q.material = mt
		var mi := MeshInstance3D.new()
		mi.mesh = q
		hang.call("DEF-spine.003", mi, Vector3(0, 0.12, -0.26), Vector3.ONE)
	b["wearing"] = on
	return shut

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
	for o in [b] + b.others.values():
		if is_instance_valid(o.node): (o.node as Node).queue_free()
	b.others.clear()

## Out of sight: his place is free for another. He is made again when he is back.
static func leave(who: Node) -> void:
	if is_instance_valid(_one): _one._drop(who.get_instance_id())

const MELT := 0.17          ## seconds one movement takes to melt into the next (b["melt"] for once)

## The bones of it that matter for that: all but fingers and cloth.
func _rig(b: Dictionary) -> void:
	var found := (b.node as Node).find_children("*", "Skeleton3D", true, false)
	var ids := PackedInt32Array()
	var back: Array = []        # [bone, its share of a push]
	var arms := {}              # bone -> its name: what a blow's end is played on while he already runs
	if not found.is_empty():
		var sk: Skeleton3D = found[0]
		b["sk"] = sk
		for i in sk.get_bone_count():
			var name := sk.get_bone_name(i)
			if name.begins_with("cape") or name.contains("f_") or name.contains("thumb"): continue
			ids.append(i)
			var share: float = {"DEF-spine.001": 0.4, "DEF-spine.003": 0.4, "DEF-head": 0.3, "spine0": 0.4, "spine1": 0.3, "body0": 0.5, "body1": 0.3, "head0": 0.3}.get(name, 0.0)
			if share > 0.0:
				var line := PackedInt32Array()      # all it hangs from, the root first
				var up := sk.get_bone_parent(i)
				while up >= 0:
					line.insert(0, up)
					up = sk.get_bone_parent(up)
				back.append([i, share, line])
			for part in ["spine.002", "spine.003", "neck", "head", "shoulder", "arm", "hand"]:
				if name.begins_with("DEF-") and name.contains(part): arms[i] = name
	b["ids"] = ids
	b["back"] = back
	b["arms"] = arms
	b["off"] = []               # what is left of the pose before: turns, and where the hips were
	b["off_p"] = Vector3.ZERO
	b["off_t"] = 1.0
	b["off_d"] = 0.01
	b["at"] = 0.0
	b["push"] = Vector3.ZERO    # how far it is bent by blows and its own haste, and how fast that goes
	b["push_v"] = Vector3.ZERO
	b["slow_v"] = Vector2.ZERO
	b["hips"] = maxi((found[0] as Skeleton3D).find_bone("DEF-hips"), 0) if not found.is_empty() else -1

static var _tracks: Dictionary = {}      ## a clip's id -> bone's name -> its turning track
func _turn_at(a: Animation, bone: String, t: float) -> Variant:
	var clip := a.get_instance_id()
	if not _tracks.has(clip):
		var m := {}
		for i in a.get_track_count():
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D: m[str(a.track_get_path(i)).get_slice(":", 1)] = i
		_tracks[clip] = m
	var k: int = (_tracks[clip] as Dictionary).get(bone, -1)
	return a.rotation_track_interpolate(k, t) if k >= 0 else null

## Struck: who's body bends the way d points and swings back. power 1: a plain blow.
static func struck(who: Node, d: Vector2, power: float) -> void:
	if not is_instance_valid(_one) or not _one._live.has(who.get_instance_id()): return
	var b: Dictionary = _one._live[who.get_instance_id()]
	if not b.has("push_v"): return
	b.push_v = ((b.push_v as Vector3) + _over(d) * 7.5 * power).limit_length(10.0)

## The axis that tips what stands upright towards d on the floor.
static func _over(d: Vector2) -> Vector3:
	return Vector3.UP.cross(Vector3(d.x, 0, d.y / sin(TILT)).normalized()) if d.length() > 0.01 else Vector3.ZERO

## Poses the body: clip at time t (seconds, looped or held as the clip is), turned to face `to` on the floor. b may say: "melt", how long the
## change takes; "turn", how fast it faces about; "go", its speed over the floor (it leans into it); "over": [clip, time, how much] for the arms.
func pose(b: Dictionary, clip: String, t: float, to: Vector2, dt: float) -> void:
	if not b.has("ids"): _rig(b)
	var n: Node3D = b.node
	var want := atan2(to.x, to.y / sin(TILT)) if to != Vector2.ZERO else b.yaw as float
	if b.has("bank"): b["lean"] = lerpf(b.get("lean", 0.0) as float, -clampf(angle_difference(b.yaw as float, want), -1.0, 1.0) * (b.bank as float), 1.0 - exp(-9.0 * dt))      # it lies into its turns
	b.yaw = lerp_angle(b.yaw as float, want, 1.0 - exp(-(b.get("turn", 14.0) as float) * dt))
	n.rotation = Vector3(0, b.yaw as float, b.get("lean", 0.0) as float)
	n.position = _spot(b.cell as Vector2i, b.span as int) - Vector3.UP * FILL * (b.span as int) * 0.5
	var a: AnimationPlayer = b.anim
	var an := a.get_animation(clip)
	var loops := an.loop_mode != Animation.LOOP_NONE
	var at := fposmod(t, an.length) if loops else clampf(t, 0.0, an.length - 0.001)
	var sk: Skeleton3D = b.get("sk")
	var ids: PackedInt32Array = b.ids
	var hips: int = b.hips
	var was: Array = []
	var was_p := Vector3.ZERO
	if sk != null and b.clip != "" and (b.clip != clip or not loops and at < (b.at as float) - 0.04):   # another movement, or the same one begun again
		for i in ids: was.append(sk.get_bone_pose_rotation(i))
		was_p = sk.get_bone_pose_position(hips)
	if b.clip != clip:
		a.play(clip)
		b.clip = clip
	a.seek(at, true)
	b.at = at
	if sk == null: return
	var over: Array = b.get("over", [])
	if not over.is_empty():      # the arms are still ending the blow
		var o := a.get_animation(over[0])
		for i in b.arms:
			var q: Variant = _turn_at(o, b.arms[i], over[1])
			if q != null: sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).normalized().slerp((q as Quaternion).normalized(), over[2]))
		b["over"] = []
	if not was.is_empty():       # what was shown a moment ago, as a turn on top of what comes now: it fades, and nothing ever jumps
		var off: Array = []
		for k in ids.size(): off.append(((was[k] as Quaternion).normalized() * sk.get_bone_pose_rotation(ids[k]).normalized().inverse()).normalized())
		b.off = off
		b.off_p = was_p - sk.get_bone_pose_position(hips)
		b.off_t = 0.0
		b.off_d = b.get("melt", MELT)
		b.erase("melt")
	if (b.off_t as float) < (b.off_d as float):
		b.off_t += dt
		var k := 1.0 - smoothstep(0.0, 1.0, (b.off_t as float) / (b.off_d as float))
		if not was.is_empty(): k = maxf(k, 0.9)
		for j in ids.size(): sk.set_bone_pose_rotation(ids[j], (Quaternion.IDENTITY.slerp(b.off[j], k) * sk.get_bone_pose_rotation(ids[j])).normalized())
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + (b.off_p as Vector3) * k)
	_bend(b, sk, dt)

## Weight: it leans into its own haste and out of it when it stops, and swings back from blows.
func _bend(b: Dictionary, sk: Skeleton3D, dt: float) -> void:
	var go: Vector2 = b.get("go", Vector2.ZERO)
	b.slow_v = (b.slow_v as Vector2).lerp(go, 1.0 - exp(-7.0 * dt))
	var haste := (go - (b.slow_v as Vector2)) / 900.0
	var p: Vector3 = b.push
	var v: Vector3 = b.push_v
	if p.length_squared() + v.length_squared() > 0.00001:
		var steps := maxi(ceili(dt / 0.01), 1)
		for i in steps:
			v += (p * -230.0 - v * 17.0) * dt / steps
			p += v * dt / steps
		p = p.limit_length(0.75)
		b.push = p
		b.push_v = v
	var tip := p + _over(haste) * minf(haste.length(), 0.4)
	var angle := tip.length()
	if angle < 0.004: return
	var axis := (Basis(Vector3.UP, -(b.yaw as float)) * (tip / angle)).normalized()
	for r in b.back:
		var g := Quaternion.IDENTITY            # asking the skeleton for this would make it work itself out anew each time
		for up in r[2]: g = g * sk.get_bone_pose_rotation(up)
		g = g.normalized()
		sk.set_bone_pose_rotation(r[0], (g.inverse() * Quaternion(axis, angle * (r[1] as float)) * g * sk.get_bone_pose_rotation(r[0])).normalized())

## All of it in one: who's body, posed and drawn on ci, h px tall with its feet at `feet`. {} when it has none.
static func show_on(ci: CanvasItem, who: Node, id: String, clip: String, t: float, to: Vector2, h: float, feet_at: Vector2, now: float, col: Color = Color.WHITE, span: int = 1, hold: bool = false) -> Dictionary:
	if not has(id):
		return {}
	var pp := one(who)
	var b := pp.body(who, id, span)
	if b.is_empty():
		return {}
	if not (hold or pp._rests) or b.clip == "":      # hold: drawn as it last stood
		var dt := clampf(now - (b.mix as float), 0.0, 0.1)
		pp.pose(b, clip, t, to, dt)
		pp.sway(b, b.get("wind", 0.0) as float, dt)
		pp.flap(b, now)
		b.mix = now
	var s := h / pp.tall(b)
	var r := pp.region(b)
	ci.draw_set_transform(feet_at, 0.0, Vector2.ONE)
	ci.draw_texture_rect_region(pp.sheet(b), Rect2(-pp.feet(b) * s, r.size * s), r, col)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	b.scale = s
	return b

## The Grand Organist's instrument: brass pipes standing on his back, the tallest in the middle. play: how loud (0-1); each sounds in its turn.
func pipes(b: Dictionary, now: float, play: float) -> void:
	if not b.has("pipes"):
		b["pipes"] = []
		var sk := (b.node as Node).find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var ba := BoneAttachment3D.new()
		ba.bone_name = "DEF-spine.003"
		sk.add_child(ba)
		var rest := sk.get_bone_global_rest(sk.find_bone("DEF-spine.003"))
		var hub := Node3D.new()
		hub.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, rest.origin + Vector3(0, -0.24, -0.2))
		ba.add_child(hub)
		var add := func(m: Mesh, mat: Material, at: Vector3) -> void:
			var n := MeshInstance3D.new()
			n.mesh = m
			n.material_override = mat
			n.position = at
			hub.add_child(n)
		for i in 9:
			var s := (i - 4) / 4.0
			var tall := 1.35 - 0.62 * pow(absf(s), 1.25)
			var w := 0.062 - 0.012 * absf(s)
			var brass := StandardMaterial3D.new()
			brass.albedo_color = Color(0.37, 0.265, 0.12).darkened(0.22 * (i % 2))
			brass.metallic = 0.68
			brass.roughness = 0.33
			var rim := brass.duplicate() as StandardMaterial3D
			rim.albedo_color = Color(0.6, 0.45, 0.21)
			var fire := StandardMaterial3D.new()      # what burns in its throat
			fire.albedo_color = Color(0.03, 0.02, 0.02)
			fire.emission_enabled = true
			fire.emission = Color(1.0, 0.3, 0.08)
			fire.emission_energy_multiplier = 0.0
			var at := Vector3(s * 0.56, 0.0, -0.1 * (1.0 - s * s))
			var body_ := CylinderMesh.new()
			body_.top_radius = w; body_.bottom_radius = w; body_.height = tall; body_.radial_segments = 16
			add.call(body_, brass, at + Vector3(0, 0.22 + tall * 0.5, 0))
			var foot := CylinderMesh.new()
			foot.top_radius = w; foot.bottom_radius = 0.012; foot.height = 0.22; foot.radial_segments = 16
			add.call(foot, brass, at + Vector3(0, 0.11, 0))
			for y in [0.24, 0.22 + tall - 0.015, 0.22 + tall * 0.55]:
				var band := CylinderMesh.new()
				band.top_radius = w * 1.16; band.bottom_radius = w * 1.16; band.height = 0.03; band.radial_segments = 16
				add.call(band, rim, at + Vector3(0, y, 0))
			var mouth := BoxMesh.new()
			mouth.size = Vector3(w * 1.1, 0.075, w * 0.5)
			for z in [-1.0, 1.0]: add.call(mouth, fire, at + Vector3(0, 0.36, z * w * 0.82))      # seen from behind as well
			b.pipes.append(fire)
		for i in 2:      # and his eyes, deep in the hood
			var eye := BoneAttachment3D.new()
			eye.bone_name = "glow%d" % i
			sk.add_child(eye)
			var ember := StandardMaterial3D.new()
			ember.albedo_color = Color(1.0, 0.2, 0.08)
			ember.emission_enabled = true
			ember.emission = Color(1.0, 0.22, 0.06)
			ember.emission_energy_multiplier = 3.0
			var ball := SphereMesh.new()
			ball.radius = 0.026
			ball.height = 0.034
			var n := MeshInstance3D.new()
			n.mesh = ball
			n.material_override = ember
			eye.add_child(n)
	for i in b.pipes.size():
		(b.pipes[i] as StandardMaterial3D).emission_energy_multiplier = play * 3.0 * pow(maxf(sin(now * 7.5 + i * 2.2), 0.0), 3.0)

## Wings that are bones of the model (rig3d: "wing"): they open and shut about his back, the lower pair a little after the upper.
func flap(b: Dictionary, now: float) -> void:
	if not b.has("wings"):
		b["wings"] = []
		var sks := (b.node as Node).find_children("*", "Skeleton3D", true, false)
		for i in 4 if not sks.is_empty() else 0:
			var n := (sks[0] as Skeleton3D).find_bone("wing%d" % i)
			if n >= 0: b.wings.append([sks[0], n, (sks[0] as Skeleton3D).get_bone_rest(n).basis.get_rotation_quaternion(), signf((sks[0] as Skeleton3D).get_bone_global_rest(n).origin.x), i / 2 * 0.7])
	for w in b.wings:
		var beat := sin(now * 4.6 - (w[4] as float))
		(w[0] as Skeleton3D).set_bone_pose_rotation(w[1], (w[2] as Quaternion) * Quaternion(Vector3.UP, (w[3] as float) * (0.28 + 0.42 * beat)))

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
	b.blow = lerpf(b.blow as float, wind, 1.0 - exp(-5.0 * dt))
	b.ct += dt * (2.0 + 9.0 * (b.blow as float))      # summed up: the time he has been about, times a speed that changes, made it flutter whenever he set off
	b.swing = lerpf(b.swing as float, clampf(angle_difference(b.yaw0 as float, b.yaw as float) / maxf(dt, 0.004) * 0.09, -1.0, 1.0), 1.0 - exp(-7.0 * dt))
	b.yaw0 = b.yaw
	var sk: Skeleton3D = b.bones
	var t: float = b.ct
	for c in (b.cape as Array).size():
		var side := c - ((b.cape as Array).size() - 1) * 0.5
		var above := sk.get_bone_global_pose(sk.get_bone_parent(b.cape[c][0])).basis.orthonormalized()
		for q in (b.cape[c] as Array).size():
			var f := (q + 1.0) / (b.cape[c] as Array).size()
			var ripple := sin(t - q * 1.3 + c * 0.8) * (0.03 + 0.17 * (b.blow as float)) * f
			var want := Basis.from_euler(Vector3(0.12 + 1.05 * (b.blow as float) * (0.55 + 0.45 * f) + absf(b.swing) * 0.5 * f + ripple, 0.0, -(b.swing as float) * 0.75 * f + side * (0.05 + 0.12 * absf(b.swing))))
			sk.set_bone_pose_rotation(b.cape[c][q], (above.inverse() * want).get_rotation_quaternion())
			above = want

## What of the sheet shows it, where its feet are in there and how many pixels tall it stands.
func region(b: Dictionary) -> Rect2:
	var c: Vector2i = b.cell
	return Rect2(Vector2(c.x, c.y - THERE if c.y >= THERE else c.y) * fine(b), Vector2.ONE * fine(b) * (b.span as int))

static func fine(b: Dictionary) -> int: return SMALL if (b.cell as Vector2i).y >= THERE else CELL

func feet(b: Dictionary) -> Vector2:
	var p := (_cam_more if (b.cell as Vector2i).y >= THERE else _cam).unproject_position((b.node as Node3D).position)
	return p - region(b).position

## Where a bone of it is on the screen, in px from its feet.
func spot(b: Dictionary, bone: String) -> Vector2:
	var sk := (b.node as Node).find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var at := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin
	return (_cam.unproject_position(at) - _cam.unproject_position((b.node as Node3D).position)) * (b.scale as float) * fine(b) / CELL

func tall(b: Dictionary) -> float:
	return FILL * (b.span as int) * fine(b) * cos(TILT)
