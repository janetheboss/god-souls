class_name Shrines
extends Node3D
## What stands in the lobby, solid and alive: the Altar of Powers (a saint of bones, the three chosen powers hanging over it), the Altar of Paths (a dead
## tree with a beating heart, a crystal for each class), the Paragon Stone (his level over it, a stone for each group of stats), the great chest (its lid opens for whoever comes near), the wager table (its dice never rest),
## the rift gate, columns and braziers. The models are art/models/p_*.glb (tools/comfy/gen_lobby.py), everything that moves is made here.
## A place wakes as he comes near (Hub.near): the gold of its round stone glows, and it does what it does.

const U := Stage.U
const REACH: Dictionary = {"cube": 122.0, "altar": 128.0, "paragon": 106.0, "chest": 78.0, "table": 80.0, "ferryman": 58.0, "veteran": 58.0, "keeper": 58.0, "fire": 74.0}      ## a place -> how far its round stone reaches, px (where: Hub.AT)
const TALL: Dictionary = {"powers": 150.0, "paths": 188.0, "paragon": 172.0, "chest": 74.0, "wager": 66.0, "gate": 192.0, "pillar": 158.0, "brazier": 40.0}      ## px each stands above the floor

var hub: Hub
var stage: Stage
var _t: float = 0.0
var _awake: Dictionary = {}          ## a place -> 0-1
var _gold: Dictionary = {}           ## a place -> the skin of its stone
var _hang: Array = []                ## what hangs over the Altar of Powers: [node, what it is]
var _gems: Dictionary = {}           ## class -> [crystal, its skin]
var _gems_glow: MeshInstance3D
var _heart: Array = []
var _points: Array = []              ## the Paragon Stone: [its burning skins, its light, the four stones, the number, the level it says]
var _lid: Node3D
var _loot: Array = []                ## what shines out of the chest: [light, its fire]
var _dice: Array = []
var _rift: Array = []
var _eyes: StandardMaterial3D
var _seen: String = "?"

func _init(on: Hub) -> void:
	hub = on
	stage = on.stage

func _ready() -> void:
	for id in REACH: _stone(id as String, Hub.AT[id] as Vector2, REACH[id] as float)
	var gate: Vector2 = Hub.AT.gate
	for x in [-1.0, 1.0]:
		_shade(_put("pillar", gate + Vector2(262.0 * x, 16.0), 0.0 if x < 0.0 else PI), Color(0.6, 0.55, 0.55))
		var p := gate + Vector2(188.0 * x, 30.0)
		_shade(_put("brazier", p), Color(0.42, 0.3, 0.26), Color(1.0, 0.25, 0.05))
		_flame(Stage.at(p, 40.0), 62.0)
		_flame(Stage.at(p + Vector2(9.0, 4.0), 36.0), 40.0)
		stage.torch(p, 96.0, Hub.FIRE, 300.0, 1.4)
	_hearth()
	_powers()
	_paths()
	_paragon()
	_chest()
	_wager()
	_gate()

# --- building ------------------------------------------------------------------------------------------------------
## One of the models, its foot at p, turned by a (radians).
func _put(id: String, p: Vector2, a: float = 0.0) -> Node3D:
	var n := Spells.now.statue(id, Spells.high(TALL[id] as float))
	n.position = Stage.at(p)
	n.rotation.y = a
	add_child(n)
	return n

func _own(m: Material) -> StandardMaterial3D:
	return m.duplicate() as StandardMaterial3D

## The same model in another light: darker, or glowing of itself.
func _shade(n: Node3D, c: Color, glow: Color = Color.BLACK) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var skin := _own((m as MeshInstance3D).mesh.surface_get_material(0))
		skin.albedo_color = c
		if glow != Color.BLACK:
			skin.emission_enabled = true
			skin.emission = glow
			skin.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			skin.emission_texture = skin.albedo_texture
			skin.emission_energy_multiplier = 1.6
		(m as MeshInstance3D).set_surface_override_material(0, skin)

static func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c.darkened(0.35)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	m.roughness = 0.08
	m.metallic_specular = 0.9
	m.rim_enabled = true
	m.rim = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true      # white where a shape has none
	return m

func _part(m: Mesh, mat: Material, at: Vector3, size: Vector3, on: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.position = at
	n.scale = size
	on.add_child(n)
	return n

func _flame(at: Vector3, px: float) -> void:
	Dressing._fire(stage, Vector2(at.x / U, at.z * sin(Stage.PITCH) / U), at.y * cos(Stage.PITCH) / U + px * 0.36, Vector2(px * 0.72, px), Hub.FIRE)

## A cut stone: points round about it, sharpened to a tip before and behind (a heart) or above and below (a crystal).
static func _cut(rim: PackedVector3Array, a: Vector3, b: Vector3, belt: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var n := rim.size()
	var rng := RandomNumberGenerator.new()      # each facet throws the light its own way
	rng.seed = n
	for tip: Vector3 in [a, b]:
		for i in n:
			var p := rim[i]
			var q := rim[(i + 1) % n]
			var pi_ := p.lerp(tip, belt)
			var qi := q.lerp(tip, belt)
			var tri: Array = [p, q, qi, p, qi, pi_, pi_, qi, tip] if tip == a else [q, p, qi, p, pi_, qi, qi, pi_, tip]
			for k in 9:
				if k == 0 or k == 6: st.set_color(Color.WHITE * rng.randf_range(0.25, 1.35))
				st.add_vertex(tri[k])
	st.generate_normals()
	return st.commit()

static func _crystal() -> ArrayMesh:
	var rim := PackedVector3Array()
	for i in 6: rim.append(Vector3(cos(TAU * i / 6.0) * 0.3, 0.2 + 0.08 * (i % 2), sin(TAU * i / 6.0) * 0.3))
	return _cut(rim, Vector3(0, 0.95, 0), Vector3(0, -0.95, 0), 0.3)

static func _heart_shape() -> ArrayMesh:
	var rim := PackedVector3Array()
	for i in 26:
		var a := TAU * i / 26.0
		rim.append(Vector3(16.0 * pow(sin(a), 3.0), 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a) + 2.5, 0) / 34.0)
	return _cut(rim, Vector3(0, 0, -0.26), Vector3(0, 0, 0.26), 0.42)

## A round stone in two steps, the painted medallion on it. Its gold is lit from within when he comes near.
func _stone(id: String, p: Vector2, r: float) -> void:
	var u := r * U
	var a := Spells.high(5.0)
	var b := Spells.high(9.0)
	var rock := StandardMaterial3D.new()
	rock.albedo_texture = WeaponArt.world("face_0")
	rock.albedo_color = Color(0.62, 0.58, 0.58)
	rock.normal_enabled = true
	rock.normal_texture = WeaponArt.world("face_0_n")
	rock.uv1_triplanar = true
	rock.uv1_scale = Vector3.ONE * 0.6
	rock.roughness = 0.85
	rock.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ring := Spells._turned(PackedVector2Array([Vector2(1.14, 0), Vector2(1.13, a), Vector2(1.10, a * 1.05), Vector2(1.02, a * 1.05), Vector2(1.01, b), Vector2(0.985, b * 1.02), Vector2(0.0, b * 1.02)]), 72)
	var s := _part(ring, rock, Stage.at(p), Vector3(u, 1, u), self)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var top := StandardMaterial3D.new()
	top.albedo_texture = WeaponArt.world("dais")
	top.albedo_color = Color(0.95, 0.92, 0.9)
	top.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	top.roughness = 0.55
	top.metallic_specular = 0.6
	top.emission_enabled = true
	top.emission_texture = WeaponArt.world("dais_glow")
	top.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY      # its gold alone
	top.emission = _colour(id)
	top.emission_energy_multiplier = 0.0
	_part(Spells.mesh("disc"), top, Stage.at(p) + Vector3(0, b * 1.02 + 0.012, 0), Vector3(u * 0.985, 1, u * 0.985), self)
	_gold[id] = top
	_awake[id] = 0.0

func _colour(id: String) -> Color:
	for s in hub.spots: if s.id == id: return s.color
	return Hub.FIRE

## The fire in the middle of the square: logs leaning together on a round stone.
func _hearth() -> void:
	var p: Vector2 = Hub.AT.fire
	var bark := StandardMaterial3D.new()
	bark.albedo_texture = WeaponArt.world("bark")
	bark.roughness = 0.95
	bark.emission_enabled = true      # their undersides glow
	bark.emission = Color(0.7, 0.16, 0.03)
	bark.emission_energy_multiplier = 0.35
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		var log := _part(Spells.mesh("rod"), bark, Stage.at(p, 17.0) + Vector3(cos(a), 0, sin(a)) * 0.17, Vector3(0.055, 0.52, 0.055), self)
		log.rotation = Vector3(-sin(a) * 0.85, 0, cos(a) * 0.85)
	for q in [[Vector2(0, 0), 26.0, 104.0], [Vector2(-17, 5), 20.0, 62.0], [Vector2(18, 7), 18.0, 56.0]]: _flame(Stage.at(p + (q[0] as Vector2), q[1] as float), q[2] as float)
	stage.torch(p + Vector2(0, 8), 74.0, Hub.FIRE, 520.0, 2.6)
	var sparks := Auras.breath(Spells.now, "spark", Color(1.0, 0.55, 0.2), 40.0, 16, 1.8)
	sparks.position = Stage.at(p, 50.0)
	add_child(sparks)

func _powers() -> void:
	var p: Vector2 = Hub.AT.cube
	var n := _put("powers", p)
	var tall := Spells.high(TALL.powers as float)
	for q: Vector3 in [Vector3(-0.35, 0.345, 0.17), Vector3(-0.285, 0.36, 0.15), Vector3(0.34, 0.40, 0.16)]: _flame(n.position + q * tall, 17.0)
	stage.torch(p + Vector2(-52, 34), 74.0, Color(1.0, 0.62, 0.3), 230.0, 1.2)
	stage.torch(p + Vector2(54, 34), 84.0, Color(1.0, 0.62, 0.3), 230.0, 1.0)
	_eyes = _glow(Color(1.0, 0.5, 0.12), 2.0)
	for x in [-0.016, 0.03]: _part(Spells.mesh("ball"), _eyes, n.position + Vector3(x, 0.688, 0.037) * tall, Vector3.ONE * 0.02, self)

func _paths() -> void:
	var p: Vector2 = Hub.AT.altar
	var n := _put("paths", p)
	var tall := Spells.high(TALL.paths as float)
	_shade(n, Color(0.6, 0.5, 0.5))      # a black tree: the painter's light had bleached it
	var red := _glow(Color(1.0, 0.07, 0.05), 1.6)
	var at := n.position + Vector3(0.012, 0.315, 0.135) * tall
	_heart = [_part(_heart_shape(), red, at, Vector3.ONE * 0.44, self), red, stage.torch(p + Vector2(0, 74), 60.0, Color(1.0, 0.16, 0.1), 250.0, 1.6)]
	for c in ClassData.ORDER:
		var skin := _glow(ClassData.get_def(c).color as Color, 0.5)
		_gems[c] = [_part(_crystal(), skin, Vector3.ZERO, Vector3.ONE * 0.4, self), skin]
	var burns := Spells.now._halo(0.3, Color(0.3, 0.3, 0.3))      # about the chosen one
	add_child(burns)
	_gems_glow = burns

const GROUP: Dictionary = {"Core": Color(1.0, 0.86, 0.5), "Offence": Color(1.0, 0.16, 0.08), "Defence": Color(0.25, 0.55, 1.0), "Utility": Color(0.3, 1.0, 0.42)}
func _paragon() -> void:
	var p: Vector2 = Hub.AT.paragon
	var n := _put("paragon", p, 0.32)
	var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	var burn: Array = []
	for i in mi.mesh.get_surface_count():
		var skin := _own(mi.mesh.surface_get_material(i))
		if skin.emission_enabled: burn.append([skin, skin.emission_energy_multiplier])
		elif skin.metallic < 0.1:      # the stone it is of is the town's own
			skin.albedo_texture = WeaponArt.world("face_0")
			skin.albedo_color = Color(0.92, 0.86, 0.84)
			skin.normal_enabled = true
			skin.normal_texture = WeaponArt.world("face_0_n")
			skin.uv1_triplanar = true
			skin.uv1_scale = Vector3.ONE * 0.8
		mi.set_surface_override_material(i, skin)
	var stones: Array = []
	for g: String in GROUP: stones.append(_part(_crystal(), _glow(GROUP[g], 0.4), Vector3.ZERO, Vector3.ONE * 0.34, self))
	var says := TextMesh.new()
	says.font = Spells.figures()
	says.font_size = 48
	says.pixel_size = 0.62 / 48.0
	says.depth = 0.12
	var word := _part(says, _glow(Color(1.0, 0.74, 0.3), 0.7), Vector3.ZERO, Vector3.ONE, self)
	word.rotation.x = -0.75      # turned up to us
	_points = [burn, stage.torch(p + Vector2(0, 66), 70.0, Color(1.0, 0.72, 0.34), 240.0, 1.5), stones, word, -1]

func _chest() -> void:
	var p: Vector2 = Hub.AT.chest
	var n := _put("chest", p)
	var it := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var box := it.get_aabb()
	var seam := box.position.y + box.size.y * 0.565
	var parts := _split(it.mesh, seam)
	var skin := _own(it.mesh.surface_get_material(0))
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	it.mesh = parts[0]
	it.set_surface_override_material(0, skin)
	_lid = Node3D.new()      # it turns about the hinges at its back
	_lid.position = Vector3(box.get_center().x, seam, box.position.z + box.size.z * 0.10)
	it.add_child(_lid)
	var top := MeshInstance3D.new()
	top.mesh = parts[1]
	top.set_surface_override_material(0, skin)
	top.position = -_lid.position
	_lid.add_child(top)
	var gold := _glow(Color(1.0, 0.66, 0.2), 0.12)      # filled to the brim
	gold.albedo_color = Color(0.72, 0.46, 0.14)
	gold.metallic = 0.85
	gold.roughness = 0.42
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var heap := Vector3(box.get_center().x, seam - box.size.y * 0.02, box.get_center().z)
	_part(Spells.mesh("ball"), gold, heap - Vector3(0, box.size.y * 0.1, 0), Vector3(box.size.x * 0.36, box.size.y * 0.09, box.size.z * 0.32), it)
	var coin := CylinderMesh.new()
	coin.top_radius = 0.036
	coin.bottom_radius = 0.036
	coin.height = 0.01
	coin.radial_segments = 12
	for i in 170:
		var q := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf())
		var c := _part(coin, gold, heap + Vector3(q.x * box.size.x * 0.36, 0.05 * (1.0 - q.length()) - rng.randf() * 0.03, q.y * box.size.z * 0.33), Vector3.ONE, it)
		c.rotation = Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))
	var l := stage.torch(p + Vector2(0, 6), 62.0, Color(1.0, 0.74, 0.3), 200.0, 0.01)
	var motes := Auras.breath(Spells.now, "spark", Color(1.0, 0.8, 0.4), 34.0, 14, 1.3)
	motes.position = Stage.at(p, 58.0)
	motes.emitting = false
	add_child(motes)
	_loot = [stage.torches.find(l), motes]

## A mesh cut level at a height: [what lies below, what lies above].
static func _split(m: Mesh, y: float) -> Array:
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var low := PackedInt32Array()
	var high := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		if v[ix[i]].y + v[ix[i + 1]].y + v[ix[i + 2]].y > y * 3.0:
			high.append(ix[i]); high.append(ix[i + 1]); high.append(ix[i + 2])
		else:
			low.append(ix[i]); low.append(ix[i + 1]); low.append(ix[i + 2])
	var out := []
	for part: PackedInt32Array in [low, high]:
		var b := a.duplicate()
		b[Mesh.ARRAY_INDEX] = part
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
		out.append(am)
	return out

func _wager() -> void:
	var p: Vector2 = Hub.AT.table
	_put("wager", p)
	stage.torch(p + Vector2(0, 30), 150.0, Color(1.0, 0.62, 0.4), 240.0, 1.5)
	var im := Image.create(192, 128, false, Image.FORMAT_RGB8)      # six faces, as a BoxMesh unfolds them
	im.fill(Color(0.93, 0.87, 0.74))
	const PIPS: Array = [[Vector2(0, 0)], [Vector2(-1, -1), Vector2(1, 1)], [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)], [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
		[Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 0)], [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 0)]]
	for f in 6:
		var mid := Vector2(32 + 64 * (f % 3), 32 + 64 * (f / 3))
		for q: Vector2 in PIPS[f]:
			for y in range(-7, 8):
				for x in range(-7, 8): if x * x + y * y < 46: im.set_pixelv(Vector2i(mid + q * 17.0) + Vector2i(x, y), Color(0.45, 0.02, 0.03))
	im.generate_mipmaps()
	var bone := StandardMaterial3D.new()
	bone.albedo_texture = ImageTexture.create_from_image(im)
	bone.roughness = 0.25
	bone.metallic_specular = 0.7
	bone.albedo_color = Color(0.62, 0.58, 0.55)
	for i in 2: _dice.append([_part(Spells.mesh("block"), bone, Vector3.ZERO, Vector3.ONE * 0.17, self), Vector3(0.7, 0.3 - i, 0.6).normalized(), 0.0])

func _gate() -> void:
	var p: Vector2 = Hub.AT.gate
	_put("gate", p)
	var tall := Spells.high(TALL.gate as float)
	var hole := Spells.now._piece(Spells.mesh("disc"), Spells._mat("swirl", false), Stage.at(p) + Vector3(0, 0.40, 0.02) * tall, Vector3(0.235, 1.0, 0.36) * tall, Vector3(PI * 0.5, 0, 0), Color(0.62, 0.05, 0.04))
	Spells._k(hole, 0.5)
	add_child(hole)
	var l := stage.torch(p + Vector2(0, 46), 80.0, Color(1.0, 0.18, 0.1), 300.0, 2.0)
	var motes := Auras.breath(Spells.now, "spark", Color(1.0, 0.35, 0.2), 62.0, 18, 1.6)
	motes.position = Stage.at(p + Vector2(0, 26), 54.0)
	add_child(motes)
	_rift = [hole, stage.torches.find(l)]

# --- life ----------------------------------------------------------------------------------------------------------
func _process(delta: float) -> void:
	_t += delta
	var by: String = hub.near.get("id", "") if not hub.near.is_empty() else ""
	for id in _awake:
		_awake[id] = move_toward(_awake[id] as float, 1.0 if id == by else 0.0, delta * 2.6)
		(_gold[id] as StandardMaterial3D).emission_energy_multiplier = smoothstep(0.0, 1.0, _awake[id] as float) * (1.9 + 0.35 * sin(_t * 3.0))
	_over_powers()
	_over_paths()
	_over_paragon()
	var open := smoothstep(0.0, 1.0, _awake.chest as float)
	_lid.rotation.x = -1.15 * open
	stage._flicker[_loot[0]] = 0.01 + 1.5 * open
	(_loot[1] as GPUParticles3D).emitting = open > 0.5
	var wild: float = _awake.table
	for i in _dice.size():
		var d: Array = _dice[i]
		d[2] = (d[2] as float) + delta * (0.7 + 6.0 * wild)
		(d[0] as Node3D).basis = Basis(d[1] as Vector3, d[2] as float + i * 2.0) * Basis.from_scale(Vector3.ONE * 0.17)
		var a := _t * (0.5 + i * 0.13) + i * PI
		(d[0] as Node3D).position = Stage.at((Hub.AT.table as Vector2) + Vector2(cos(a) * 15.0, sin(a) * 9.0), 86.0 + 5.0 * sin(_t * 2.1 + i * 2.0) + 10.0 * wild)
	stage._flicker[_rift[1]] = 2.0 + 0.5 * sin(_t * 1.7) + 1.2 * (1.0 if by == "gate" else 0.0)

## The powers chosen for the run hang over the saint; an empty place is an ember.
func _over_powers() -> void:
	var on: Dictionary = Cube.on(hub.save, hub.save["class"] as String) if hub.save.has("cube") else {}
	if str(on) != _seen:
		_seen = str(on)
		for h in _hang: (h[0] as Node).queue_free()
		_hang.clear()
		for k in Cube.PLACES:
			var id: String = on.get(k, "")
			var hang := Node3D.new()
			hang.rotation.x = -Auras.LEAN
			add_child(hang)
			var c: Color = RelicsData.RARITY_COLOR.get(RelicsData.get_def(id).get("rarity", ""), Hub.FIRE) if id != "" else Color(1.0, 0.45, 0.1)
			var it := Auras.thing(id) if id != "" else null
			if it != null:
				it.scale *= 0.78
				hang.add_child(it)
			else: _part(Spells.mesh("ball"), _glow(c, 1.3), Vector3.ZERO, Vector3.ONE * 0.045, hang)
			if it == null: hang.add_child(Spells.now._halo(0.11, c.darkened(0.5)))
			_hang.append([hang, it])
	var p: Vector2 = Hub.AT.cube
	var wake := smoothstep(0.0, 1.0, _awake.cube as float)
	for i in _hang.size():
		var n: Node3D = _hang[i][0]
		n.position = Stage.at(p + Vector2((i - 1) * 62.0, 30.0), (TALL.powers as float) + 44.0 + (20.0 if i == 1 else 0.0) + 4.0 * sin(_t * 1.8 + i * 1.3) + 6.0 * wake)
		if _hang[i][1] != null: (_hang[i][1] as Node3D).rotation.y = (0.75 + 0.35 * wake) * sin(_t * (0.9 + 0.12 * i) + i * 2.0)      # to and fro: each shows us its face
	_eyes.emission_energy_multiplier = 1.4 + 0.5 * sin(_t * 1.3) + 3.0 * wake

## Each group's stone goes round it, the brighter the more points lie in it; the level stands over the jewel.
func _over_paragon() -> void:
	var p: Vector2 = Hub.AT.paragon
	var wake := smoothstep(0.0, 1.0, _awake.paragon as float)
	for q in _points[0]: (q[0] as StandardMaterial3D).emission_energy_multiplier = (q[1] as float) * (0.34 + 0.05 * sin(_t * 1.9) + 0.3 * wake)
	stage._flicker[stage.torches.find(_points[1])] = 0.8 + 0.12 * sin(_t * 1.9) + 0.7 * wake
	var level := ParagonData.level(hub.save)
	if level != _points[4]:
		_points[4] = level
		((_points[3] as MeshInstance3D).mesh as TextMesh).text = str(level) if level > 0 else ""
		var k := 0
		for g: String in ParagonData.GROUPS:
			var n := 0
			for r: Array in ParagonData.GROUPS[g]: n += ParagonData.points(hub.save, r[0])
			((_points[2][k] as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 0.12 + minf(n / 40.0, 1.0) * 0.6
			k += 1
	(_points[3] as Node3D).position = Stage.at(p + Vector2(0, 14), (TALL.paragon as float) + 40.0 + 3.0 * sin(_t * 1.6))
	for i in 4:
		var a := _t * (0.35 + 0.5 * wake) + TAU * i / 4.0
		var s: Node3D = _points[2][i]
		s.position = Stage.at(p + Vector2(cos(a) * 78.0, sin(a) * 52.0), 92.0 + 6.0 * sin(_t * 1.5 + i * 1.6))
		s.rotation = Vector3(0.2, _t * 1.1 + i, 0.0)

## The heart beats; the five crystals go round the tree, and the chosen class's burns.
func _over_paths() -> void:
	var wake := smoothstep(0.0, 1.0, _awake.altar as float)
	var beat := fposmod(_t * (0.95 + 0.5 * wake), 1.0)
	var k := exp(-beat * 9.0) + 0.7 * exp(-absf(beat - 0.24) * 14.0) * float(beat > 0.18)
	(_heart[0] as Node3D).scale = Vector3.ONE * 0.44 * (1.0 + 0.13 * k)
	(_heart[1] as StandardMaterial3D).emission_energy_multiplier = 0.1 + 0.9 * k
	stage._flicker[stage.torches.find(_heart[2])] = 1.1 + 1.9 * k
	var p: Vector2 = Hub.AT.altar
	var mine: String = hub.save.get("class", "")
	var i := 0
	for c in _gems:
		var a := _t * 0.22 + TAU * i / _gems.size()
		var g: Node3D = _gems[c][0]
		var on: bool = c == mine
		g.position = Stage.at(p + Vector2(cos(a) * 104.0, sin(a) * 66.0), 44.0 + (16.0 if on else 0.0) + 5.0 * sin(_t * 1.6 + i))
		g.rotation = Vector3(0.28, _t * (1.6 if on else 0.6), 0.0)
		g.scale = Vector3.ONE * (0.56 if on else 0.4)
		(_gems[c][1] as StandardMaterial3D).emission_energy_multiplier = (0.28 + 0.1 * sin(_t * 4.0)) if on else 0.05 + 0.1 * wake
		if on:
			_gems_glow.position = g.position
			_gems_glow.set_instance_shader_parameter("col", (ClassData.get_def(c).color as Color).darkened(0.5))
		i += 1
