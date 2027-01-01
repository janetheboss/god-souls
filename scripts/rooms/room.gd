class_name Room
extends Node2D
## One floor of a rift: a long map (RiftMap) with packs that wake as the hero comes near, a bar that fills with every kill and goes on from floor to floor, and at the
## far end the way down. When the bar is full the ground breaks open where he stands (Upheaval) and the guardian climbs out; his death opens the way out of the rift.
## Everything walkable is decided by `map`.

signal cleared                    ## the boss is dead
signal exit_entered               ## the hero steps through a portal: down, or out when the guardian is dead
signal back_entered               ## or up again, to the floor before
signal enemy_died(e: Enemy)
signal seal_broken                ## the bar is full

var def: Dictionary = {}          ## theme, boss, level, depth, seed, progress
var fd: Dictionary = {}
var map: RiftMap
var stage: Stage                  ## the 3D world under it all
var _tall: Array = []             ## [prop node, half its width, its height]: they turn glassy when he is behind them
var player: Player
var heroes: Array[Player] = []    ## all who are here, he first
var more_life: float = 1.0        ## what foes live longer for each hero beside the first
var state: String = "hunt"        ## hunt | rising (the ground breaks open) | sealed_in (the boss fight) | cleared
var type: String = "rift"
var exit_open: bool = false       ## the guardian is dead
var way: Dictionary = {}          ## the way down, one of `things`; {} on the last floor, and when the bar is full
var enemies: Array[Enemy] = []    ## alive and on the map
var packs: Array = []             ## waiting: {cell, foes: [{id, kind, powers}], spawned, awake, members}
var boss: Boss
var boss_powers: Array[String] = []
var progress: float = 0.0:        ## of the whole rift's bar
	set(v):
		if not Twin.fits(progress, _progress2): touched = true      # changed since the game last wrote it
		progress = v
		_progress2 = Twin.of(v)
var _progress2: float = Twin.of(0.0)
var touched: bool = false         ## somebody else has changed it (Referee)
var goal: float = 1.0             ## what fills all of it, in this floor's foes
var full: bool = false
var threat: float = 1.0           ## everything that hurts here is multiplied by this (level and depth)
var _calm_threat: float = 1.0     ## the same while no guardian of a normal rift lives
var hp_scale: float = 1.0
var terms: Array = []             ## the demon's terms this rift was entered on (WagerData)
var bounds: Rect2
var hazards: Array = []
var remains: Array[Remains] = []
var things: Array = []            ## what a click can use: {pos, label, act: Callable}
var entry: Vector2
var portal: Vector2
var rock: Dictionary = {}         ## piece of the map -> the body nobody passes
var standing: Array = []          ## [where, [nodes]]: what Dressing has set up, so that it can go
var dressing: Dressing
var paving: MeshInstance3D        ## the round paving of the hall; it goes where a boss comes up
var upheaval: Upheaval
var rise_at := Vector2.INF        ## where he climbs out
var _wave: float = -1.0           ## how far the wave has run that sweeps the others away (a keystone rift, once the bar is full)
var _floor_sign: Sprite2D      ## the great sign on the floor, spent when the way opens
var fog: Image                    ## the map: what he has seen so far, floor (alpha) and rock (MapView)
const ROCK := Color(0, 1, 0, 0)
var fog_tex: ImageTexture
var _t: float = 0.0
var _tick: float = 0.0
var _strike_t: float = 4.0
var _hz_tick: float = 0.0
var _flow := PackedInt32Array()
var _dust: CPUParticles2D
var _rng := RandomNumberGenerator.new()

const WALL_LAYER := 9             ## layers 1 and 4: a dash passes everything but layer 4
const WAKE_CELLS := 7             ## steps at which a pack notices the hero
const SPAWN_PX := 950.0           ## out of sight, and far enough to bring them one to a picture before he is there
const LIT: Array = ["brazier", "crystal", "candelabra"]
const PROP_H: Dictionary = {"column": 138.0, "brazier": 78.0, "statue": 126.0, "rune": 62.0, "banner": 122.0, "crystal": 72.0, "tree": 176.0, "pot": 62.0, "root": 90.0, "candelabra": 92.0,
	"6_rune": 40.0, "6_statue": 84.0, "7_rune": 96.0, "7_statue": 98.0,
	"13_column": 150.0, "13_statue": 92.0, "13_pot": 84.0, "13_rune": 120.0, "13_brazier": 66.0, "14_rune": 58.0, "14_crystal": 96.0, "15_root": 104.0, "15_rune": 104.0, "15_statue": 118.0, "16_rune": 84.0, "16_pot": 76.0, "16_statue": 104.0}
const LAMPS: Dictionary = {"13_column": Color(0.55, 1.0, 0.4), "14_rune": Color(0.75, 0.5, 1.0), "15_pot": Color(1.0, 0.3, 0.25), "16_rune": Color(1.0, 0.75, 0.4)}   ## these shine too

var deals: Dictionary = TierData.deals(0)      ## what a normal rift's elites and guardian are made for, by its tier

func setup(room_def: Dictionary, p: Player, others: Array = []) -> void:
	def = room_def
	player = p
	heroes.assign([p] + others)
	more_life = 1.0 + RiftData.MORE_LIFE * others.size()
	fd = FloorsData.get_floor(def.theme as int)
	terms = def.get("terms", [])
	progress = def.get("progress", 0.0)
	threat = RiftData.dmg_mult(def.get("level", 0) as int) * WagerData.times(terms, "threat")
	if (def.get("level", 0) as int) == 0: threat *= TierData.threat(def.get("tier", 0) as int)
	_calm_threat = threat
	hp_scale = RiftData.hp_mult(def.get("level", 0) as int) * WagerData.times(terms, "hp") * (TierData.horde(def.get("tier", 0) as int) if (def.get("level", 0) as int) == 0 else 1.0) * more_life

# What of a floor is only numbers (its map, the walls nobody passes, the shape of its rock) is reckoned on another core while he still fights on the one before:
# done when he steps through the portal it held the game up for a fifth of a second.
static var _next: Dictionary = {}         ## {of: [theme, seed], task, got}
static func ahead(theme: int, sd: int, plain: bool = true) -> void:
	joined()
	var job := {"of": [theme, sd, plain]}
	job["task"] = WorkerThreadPool.add_task(func() -> void: job["got"] = reckon(theme, sd, plain), false, "the next floor")
	_next = job

## plain: a normal rift, whose rock may hide a room.
static func reckon(theme: int, sd: int, plain: bool = true) -> Array:
	var d := FloorsData.get_floor(theme)
	var m := RiftMap.generate(RiftMap.kind_for(d.layout as String, sd), sd)
	if plain and not d.get("chasm", false) and posmod(hash([sd, "hidden"]), 100) < roundi(Surprises.HOARD * 100.0): m.hide_room(sd)
	return laid(m, d)

static func laid(m: RiftMap, d: Dictionary) -> Array:
	return [m, m.wall_polygons(), Terrain.lay(m, d)]

## What was reckoned, finished. Nothing of it is left running or kept.
static func joined() -> Dictionary:
	var was := _next
	_next = {}
	if was.has("task"): Cores.join(was.task as int)
	return was

func _ready() -> void:
	_rng.seed = def.get("seed", 1) as int
	var of := [def.theme as int, def.get("seed", 1) as int, (def.get("level", 0) as int) == 0]
	var was := joined()
	var got: Array = was.got if was.get("of") == of else reckon(of[0], of[1], of[2])
	map = got[0]
	bounds = Rect2(0, 0, map.w * RiftMap.CELL, map.h * RiftMap.CELL)
	entry = map.pos_of(map.start)
	var ar := arena_rect()
	portal = ar.get_center()
	y_sort_enabled = true   # who stands nearer hides who stands behind: foes, the hero, pillars
	stage = Stage.make(map, fd, got[2])
	add_child(stage)
	_build_walls(got[1])
	_plan_packs()
	_build_hazards()
	_build_shrine()
	_build_debtor()
	surprises = Surprises.new(self)
	add_child(surprises)
	_build_decor()
	_build_way()
	fog = Image.create(map.w, map.h, false, Image.FORMAT_RGBA8)
	fog_tex = ImageTexture.create_from_image(fog)
	var cam := Camera2D.new()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(bounds.size.x)
	cam.position = entry
	add_child(cam)
	_cam = cam
	look(false)
	if DisplayServer.get_name() != "headless":      # the corners of the picture lie in the dark, the middle where he fights does not
		var dark := CanvasLayer.new()
		dark.layer = 0
		dark.follow_viewport_enabled = false
		var sheet := ColorRect.new()
		sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
		sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sheet.material = _corners(fd)
		dark.add_child(sheet)
		add_child(dark)
	var tint := CanvasModulate.new()
	tint.color = (fd.tint as Color) * Color(0.78, 0.78, 0.8)
	add_child(tint)
	_build_dust()
	for p in heroes:
		if p.get_parent() != null: p.get_parent().remove_child(p)
		add_child(p)
		stage.shade(p, entry, 13.0, 78.0)
		if p == player: continue
		var lamp := stage.lamp.duplicate() as OmniLight3D
		stage.add_child(lamp)
		_lamps[p] = lamp
	place_hero(entry)

static var _dark: Shader
static func _corners(place: Dictionary) -> ShaderMaterial:
	if _dark == null:
		_dark = Shader.new()
		_dark.code = """shader_type canvas_item;
uniform vec4 night : source_color;
void fragment() { vec2 p = (UV - vec2(0.5, 0.47)) * vec2(1.08, 1.0); float r = length(p) * 1.42; COLOR = vec4(night.rgb, smoothstep(0.56, 1.2, r) * 0.7); }"""
	var m := ShaderMaterial.new()
	m.shader = _dark
	m.set_shader_parameter("night", Stage.calm(Color(place.get("sky", "8fa6d8")), 0.5) * 0.05)
	return m

## The camera stays on the place, or in the hidden room far below it (RiftMap.hide_room).
var _cam: Camera2D
func look(below: bool) -> void:
	_cam.limit_top = int((map.rows + 1) * RiftMap.CELL) if below else 0
	_cam.limit_bottom = int((map.h if below else map.rows) * RiftMap.CELL)
	if below: _cam.position = map.world_rect(map.secret).get_center()

## All of them there, side by side.
func place_hero(p: Vector2) -> void:
	for i in heroes.size(): _put(heroes[i], p if i == 0 else beside(p, i))
	_tick = 0.0
	_look_around()

## One of them there; the others stay where they are.
func place(him: Player, p: Vector2) -> void:
	_put(him, p)
	_tick = 0.0
	_look_around()

static func _put(him: Player, p: Vector2) -> void:
	him.mover.clear()
	him.global_position = p
	Stage.jumped(him)
	him.velocity = Vector2.ZERO

## A place next to p with nothing between.
func beside(p: Vector2, i: int) -> Vector2: return next_to(p, i, map)

static func next_to(p: Vector2, i: int, ground: RiftMap) -> Vector2:
	for r in [62.0, 34.0]:
		for k in 8:
			var q := p + Vector2.from_angle(PI * 0.5 + TAU * (i / 3.0 + k / 8.0)) * (r as float)
			if not ground.solid_at(q) and ground.clear_line(p, q): return q
	return p

## One more, or one less, while the fight goes on.
func welcome(p: Player, at: Vector2 = Vector2.INF) -> void:
	heroes.append(p)
	if p.get_parent() != null: p.get_parent().remove_child(p)
	add_child(p)
	var where := at if at != Vector2.INF else beside(player.global_position, heroes.size() - 1)
	stage.shade(p, where, 13.0, 78.0)
	_put(p, where)
	var lamp := stage.lamp.duplicate() as OmniLight3D
	stage.add_child(lamp)
	_lamps[p] = lamp
	_count()

func farewell(p: Player) -> void:
	heroes.erase(p)
	if _lamps.has(p):
		(_lamps[p] as Node).queue_free()
		_lamps.erase(p)
	_count()

## Foes that come from now on live as long as so many heroes ask for.
func _count() -> void:
	var now_ := 1.0 + RiftData.MORE_LIFE * (heroes.size() - 1)
	hp_scale *= now_ / more_life
	more_life = now_

## How far the nearest of them is from there who stands.
func gap(p: Vector2) -> float:
	var out := INF
	for h in heroes: if heroes.size() == 1 or not h.health.is_dead(): out = minf(out, h.global_position.distance_to(p))
	return out if out < INF else player.global_position.distance_to(p)

var _lamps: Dictionary = {}       ## the others' lights

func arena_rect() -> Rect2:
	return map.world_rect(map.arena)

# --- building ------------------------------------------------------------------------------------------------------
func _build_walls(pieces: Dictionary) -> void:
	for piece in pieces:
		var b := StaticBody2D.new()
		b.collision_layer = WALL_LAYER
		b.collision_mask = 0
		wall_up(b, pieces[piece] as Array)
		add_child(b)
		rock[piece] = b

static func wall_up(b: StaticBody2D, polygons: Array) -> void:
	for poly: PackedVector2Array in polygons:
		var sh := ConvexPolygonShape2D.new()
		sh.points = poly
		var c := CollisionShape2D.new()
		c.shape = sh
		b.add_child(c)

func _build_hazards() -> void:
	var hz: Dictionary = fd.hazard
	var art := fd.art as int
	for c in map.spots(_rng, 14.0, 7):
		var half := Vector2i(_rng.randi_range(1, 2), 1)
		var ok := map.dist[map._i(c)] > 16
		for y in range(-half.y - 1, half.y + 2):   # never across the only way through: solid ground all round
			for x in range(-half.x - 1, half.x + 2):
				if map.at(c + Vector2i(x, y)) == 0:
					ok = false
		if not ok:
			continue
		var r := map.world_rect(Rect2i(c - half, half * 2 + Vector2i.ONE)).grow(-14.0)
		if r.grow(170.0).has_point(portal): continue      # nor where the way down stands
		var had := stage.get_child_count()
		Dressing.pool(stage, r, art, Stage.calm(hz.color as Color, 0.3) * 0.85)
		stage.clear_of(r.grow(26.0))
		hazards.append({"rect": r, "dps": hz.dps, "slow": hz.slow, "color": hz.color, "made": range(had, stage.get_child_count()).map(func(k: int) -> Node: return stage.get_child(k))})

## Is p in that pool? Its corners are round, as it is drawn.
static func burns(h: Dictionary, p: Vector2) -> bool:
	var r: Rect2 = h.rect
	var o := ((p - r.get_center()) / (r.size * 0.5)).abs()
	return o.x < 1.0 and o.y < 1.0 and pow(o.x, 2.6) + pow(o.y, 2.6) < 1.0

## All that stands and lies about (Dressing), and the arena's sign.
func _build_decor() -> void:
	Dressing.furnish(self)
	var rune := Sprite2D.new()   # the hall's great sign
	rune.texture = WeaponArt.fx("rune")
	rune.position = portal + Vector2(0, 20)
	rune.scale = Vector2.ONE * (430.0 / rune.texture.get_width())
	var ac := (fd.accent as Color).lightened(0.35)
	rune.modulate = Color(ac.r, ac.g, ac.b, 0.1)   # the floor piece under it is the picture; this is the seal's light on it
	rune.z_index = -9
	add_child(rune)
	_floor_sign = rune

## A prop on its own feet: sorted among the living by depth, with a body in the 3D world that throws its shadow.
func stand(tex: Texture2D, p: Vector2, h: float, flip: bool, shades: bool = true) -> void:
	if tex == null:
		return
	var n := Node2D.new()
	n.position = p
	n.draw.connect(func() -> void: put_tex(n, tex, Vector2.ZERO, h, flip))
	add_child(n)
	var half := tex.get_width() * h / tex.get_height() * 0.5
	_tall.append([n, half, h])
	if shades: stage.shade(null, p + Vector2(0, -6), minf(half * 0.62, 30.0), h * 0.92)

## What hides him turns to glass.
func _see_through() -> void:
	for t in _tall:
		var hides := heroes.any(func(h: Player) -> bool:
			var d := (t[0] as Node2D).position - h.global_position
			return d.y > 4.0 and d.y < (t[2] as float) + 10.0 and absf(d.x) < (t[1] as float) + 14.0)
		(t[0] as CanvasItem).modulate.a = move_toward((t[0] as CanvasItem).modulate.a, 0.38 if hides else 1.0, 0.2)

## tex standing at p (its bottom centre), h tall, over a contact shadow.
static func put_tex(n: CanvasItem, tex: Texture2D, p: Vector2, h: float, flip: bool, shadow: bool = true, tint: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var w := tex.get_width() * h / tex.get_height()
	if shadow:
		n.draw_set_transform(p + Vector2(4, -4), 0.0, Vector2(1.0, 0.28))
		for i in 3:
			n.draw_circle(Vector2.ZERO, w * (0.42 + i * 0.07), Color(0, 0, 0, 0.2))
		n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	n.draw_texture_rect(tex, Rect2(p.x - w * 0.5, p.y - h, -w, h) if flip else Rect2(p.x - w * 0.5, p.y - h, w, h), false, tint)

func _build_dust() -> void:
	_dust = CPUParticles2D.new()
	_dust.amount = 40
	_dust.lifetime = 5.0
	_dust.preprocess = 5.0
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(760, 440)
	_dust.direction = Vector2.UP
	_dust.spread = 40.0
	_dust.gravity = Vector2(0, fd.gravity as float)
	_dust.initial_velocity_min = 8.0
	_dust.initial_velocity_max = 24.0
	_dust.texture = Spells.soft()        # round and glowing, not the engine's little squares
	_dust.scale_amount_min = 0.06
	_dust.scale_amount_max = 0.17
	_dust.color = fd.particle as Color
	_dust.z_index = 25
	add_child(_dust)

## The Burning Tree, once a floor, somewhere on the way (RunController answers it). It looks like nothing else and the same everywhere.
var shrine_used: Callable = Callable()
var quench: Callable = Callable()       ## the tree has been asked already, when he was here before
var asked: bool = false
var shrine_at := Vector2.INF
func _build_shrine() -> void:
	var at := map.spots(_rng, 20.0, 3).map(map.pos_of).filter(func(p: Vector2) -> bool: return p.distance_to(portal) > 260.0)      # (not on the way down: one key would mean both)
	var dry := at.filter(func(p: Vector2) -> bool: return not hazards.any(func(h: Dictionary) -> bool: return (h.rect as Rect2).grow(110.0).has_point(p)))
	if at.is_empty():
		return
	var p: Vector2 = dry[dry.size() / 2] if not dry.is_empty() else at[at.size() / 2]
	shrine_at = p
	var n := Node2D.new()
	n.position = p
	add_child(n)
	var lit := [true]
	quench = func() -> void:
		lit[0] = false
		things = things.filter(func(t: Dictionary) -> bool: return not t.has("sign"))
	var solid := Fx.solid(self) != null
	var light := TexLayer.light(self, p, 300.0, Auras.HOLY, 0.12 if solid else 0.55)
	if solid:
		Auras.shrine(n, Spells.now, func() -> bool: return lit[0])
	else:
		n.draw.connect(func() -> void: put_tex(n, WeaponArt.prop("brazier", fd.art as int), Vector2.ZERO, 96.0, false))
	var shrine := {"pos": p, "label": "The Burning Tree: a blessing" if (def.get("level", 0) as int) > 0 else "The Burning Tree: a thing, or a blessing", "sign": true}
	shrine["act"] = func() -> void:   # answered it goes dark; left alone it waits
		asked = true
		lit[0] = false
		light.visible = false
		if shrine_used.is_valid():
			shrine_used.call(func() -> void:
				asked = false
				lit[0] = true
				light.visible = true
				things.append(shrine))
	things.append(shrine)

## Now and then somebody sleeps on a floor of a normal rift who is worth the chase (Debtor). Dice of its own: what else the floor holds stays the same with him or without.
var debtor: Debtor = null
func _build_debtor(sure: bool = false) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = (def.get("seed", 1) as int) + 77
	if not sure and (not RiftNet.leads() or dice.randf() >= Debtor.CHANCE or (def.get("level", 0) as int) > 0): return
	var at := map.spots(dice, 14.0, 9).map(map.pos_of).filter(func(p: Vector2) -> bool: return p.distance_to(entry) > 700.0 and p.distance_to(shrine_at) > 200.0 and not arena_rect().grow(200.0).has_point(p))
	if at.is_empty(): return
	debtor = Debtor.new()
	debtor.dress(Debtor.which(dice))
	debtor.life = RiftData.life_of("leader", def.get("level", 0) as int, deals, WagerData.times(terms, "hp") * more_life) * (Debtor.KINDS[debtor.who].life as float)
	debtor.position = at[dice.randi() % at.size()]
	add_child(debtor)
	_track(debtor)

## What else there is to find (Surprises), and who answers it (RunController).
var surprises: Surprises
var demon_asked: Callable
var curse_asked: Callable
var hoard_opened: Callable

# --- packs ---------------------------------------------------------------------------------------------------------
func _plan_packs() -> void:
	goal = maxf(_people(map.spots(_rng, map.apart(), RiftData.PACKS)) / RiftData.SURPLUS * RiftData.FLOORS, 1.0)
	boss_powers.assign(AffixData.roll(_rng, RiftData.boss_powers(def.get("level", 0) as int) + WagerData.plus(terms, "boss"), "boss"))

func last_floor() -> bool: return (def.get("depth", 0) as int) >= RiftData.FLOORS - 1

## Nobody left of all who were here.
func empty() -> bool:
	return packs.all(func(pk: Dictionary) -> bool: return pk.spawned and (pk.members as Array).size() == (pk.foes as Array).size() and not (pk.members as Array).any(func(m: Variant) -> bool: return is_instance_valid(m) and not (m as Enemy).health.is_dead()))

## From the last floor no way leads on. Has he killed all of them and the bar is not full, because he ran past the ones above, others come, out of his sight: it can
## always be filled, and running past saves him nothing.
func _more_come() -> void:
	var at := map.spots(_rng, map.apart(), RiftData.PACKS)
	var far := at.filter(func(c: Vector2i) -> bool: return gap(map.pos_of(c)) > SPAWN_PX)
	packs.clear()
	_people(far if not far.is_empty() else at)

## Packs for these places; what they are worth on the bar, together.
func _people(spots: Array) -> float:
	var level := def.get("level", 0) as int
	var all := EnemiesData.ENEMIES.keys().filter(func(id: String) -> bool: return EnemiesData.ready(id) and EnemiesData.get_def(id).behavior != "burst")   # a champion does not blow itself up
	var elite_at: Dictionary = {}
	for k in RiftData.ELITE_PACKS:   # spread along the way
		elite_at[clampi(roundi((k + 0.6) * spots.size() / RiftData.ELITE_PACKS), 0, spots.size() - 1)] = true
	var total := 0.0
	for i in spots.size():
		var foes: Array = []
		if elite_at.has(i):
			var id: String = all[_rng.randi() % all.size()]
			var pw := AffixData.roll(_rng, RiftData.powers(level) + WagerData.plus(terms, "elite"), id)
			var many := 5 if pw.has("horde") else 3
			if _rng.randf() < RiftData.LEADER_CHANCE:
				foes.append({"id": id, "kind": "leader", "powers": pw, "name": AffixData.name_of(_rng)})
				for j in many:
					foes.append({"id": id, "kind": "guard", "powers": pw.filter(func(p: String) -> bool: return p in AffixData.GUARD)})
			else:
				for j in many:
					foes.append({"id": id, "kind": "champion", "powers": pw})
		else:
			foes = _horde()
		for f in foes:
			total += points_of(f.id as String, f.kind as String)
		packs.append({"cell": spots[i], "foes": foes, "spawned": false, "awake": false, "members": [], "waits": i > 1 and not elite_at.has(i) and posmod(hash([def.get("seed", 1), i, "waits"]), 100) < 28})      # some lie in wait under the ground
		if elite_at.has(i):      # what follows them is no part of their pack: they do not mourn it
			var with := _horde(RiftData.FOLLOW)
			for f in with: total += points_of(f.id as String, "")
			packs.append({"cell": spots[i], "foes": with, "spawned": false, "awake": false, "members": [], "waits": false, "round": 5})
	return total

## A pack of common ones: a strong one, and round it a crowd, most of one kind.
func _horde(size: Vector2i = Vector2i.ZERO) -> Array:
	var way := func(id: String) -> String: return EnemiesData.get_def(id).behavior
	var main := _common(-1)
	for k in 6: if RiftData.FEW.has(way.call(main)): main = _common(-1)      # who throws is no crowd
	if size == Vector2i.ZERO: size = (RiftData.HORDES.filter(func(h: Array) -> bool: return (EnemiesData.get_def(main).hp as float) <= (h[0] as float))[0] as Array)[1]
	var many := {}
	var out: Array = []
	for j in _rng.randi_range(size.x, size.y):
		var id := _common(1) if j == 0 else (main if _rng.randf() < 0.7 else _common())
		if (many.get(way.call(id), 0) as int) >= (RiftData.FEW.get(way.call(id), 99) as int): id = main
		many[way.call(id)] = (many.get(way.call(id), 0) as int) + 1
		out.append({"id": id, "kind": "", "powers": []})
	return out

## want: 1 the stronger of two, -1 the weaker.
func _common(want: int = 0) -> String:
	var pool: Array = (fd.enemies as Array) + (fd.get("guests", []) as Array).filter(EnemiesData.ready)
	var a: String = pool[_rng.randi() % pool.size()]
	if want == 0: return a
	var b: String = pool[_rng.randi() % pool.size()]
	return a if ((EnemiesData.get_def(a).hp as float) - (EnemiesData.get_def(b).hp as float)) * want >= 0.0 else b

static func points_of(id: String, kind: String) -> float:
	if RiftData.POINTS.has(kind):
		return RiftData.POINTS[kind]
	return clampf((EnemiesData.get_def(id).get("hp", 100.0) as float) / 110.0, 0.5, 2.0) * (RiftData.THIN.points as float)

## kind: Enemy.kind. Enemies added this way are awake and worth nothing on the bar unless a pack brought them.
func add_enemy(id: String, pos: Vector2, kind: String = "", powers: Array = []) -> Enemy:
	var e := Enemy.new()
	e.setup(id, kind in ["champion", "leader"])
	e.kind = kind
	e.hp_mult = hp_scale * RiftData.HOME_HP[RiftData.home_of(id)]
	if kind != "": e.life = RiftData.life_of(kind, def.get("level", 0) as int, deals, WagerData.times(terms, "hp") * more_life)
	e.dmg_mult = RiftData.HOME_DMG[RiftData.home_of(id)]
	if _pack_i >= 0 and kind == "":      # one of many
		e.hp_mult *= RiftData.THIN.hp as float
		e.dmg_mult *= RiftData.THIN.dmg as float
	e.position = _free(pos)
	add_child(e)
	if not powers.is_empty():
		e.empower(powers)
	_track(e)
	return e

## pos, or the nearest floor to it.
func _free(pos: Vector2) -> Vector2:
	var r := map.world_rect(map.secret)
	return pos.clamp(r.position + Vector2(26, 26), r.end - Vector2(26, 26)) if r.has_area() and r.grow(55.0).has_point(pos) else map.floor_near(pos, entry)

func _track(e: Enemy) -> void:
	enemies.append(e)
	if RiftNet.now != null: RiftNet.now.born(e, _pack_i)
	stage.shade(e, e.position, e.hit_radius * 0.8, e.hit_radius * 4.2)
	var haste := WagerData.times(terms, "speed")
	if haste != 1.0:
		e.def = e.def.duplicate()
		e.def["speed"] = (e.def.get("speed", 0.0) as float) * haste
	e.died.connect(func(x: Enemy) -> void:
		enemies.erase(x)
		if x.points > 0.0 and not full and not x.fading:
			progress += x.points / goal
			if progress >= 1.0:
				fill_bar()
		enemy_died.emit(x))

## stage_at: [the stage in cells, where he climbs out], as the head has it.
func fill_bar(stage_at: Array = []) -> void:
	progress = 1.0
	if full:
		return
	full = true
	state = "rising"
	surprises.clear()
	close_way()
	Sfx.play("boss_phase")
	Fx.shake(self, 8.0, 0.4)
	if (def.get("level", 0) as int) > 0:   # in a keystone rift nobody else is left: it is between the two of them
		packs.clear()
		_wave = 0.0
		Fx.ring(self, player.global_position, 900.0, (fd.accent as Color).lightened(0.2), 0.9)
	upheaval = Upheaval.new(self)
	upheaval.told = stage_at
	add_child(upheaval)
	if RiftNet.now != null and stage_at.is_empty(): RiftNet.now.word("full", [upheaval.rect, upheaval.rise_at])
	seal_broken.emit()

## The wave that sweeps them away: no kill, no shards, nothing left behind.
func _sweep(delta: float) -> void:
	_wave += delta * 1500.0
	for e in enemies.duplicate():
		if is_instance_valid(e) and not e is Boss and not e.mirror and e.global_position.distance_to(player.global_position) < _wave: banish(e)
	if _wave > 6000.0: _wave = -1.0

func banish(e: Enemy) -> void:
	e.banished = true
	e.uncounted = true
	e.perish()

## A sign on the floor: here he comes.
func sign_at(p: Vector2, c: Color) -> void:
	var lit := c.lightened(0.35)
	_floor_sign.position = p + Vector2(0, 20)
	_floor_sign.modulate = Color(lit.r, lit.g, lit.b, 0.0)
	create_tween().tween_property(_floor_sign, "modulate:a", 0.8, 1.2)

## The ground has opened at r, and rock has closed round it as far as `all`: what stood or burned there is gone. The paving and four fires are the stage's now,
## and in its middle the portal will open.
func make_way(r: Rect2, all: Rect2) -> void:
	var gone := {}
	var away := func(n: Node) -> void:
		gone[n] = true
		if n is OmniLight3D: stage.snuff(n as OmniLight3D)
		else: n.queue_free()
	for s in standing.duplicate():
		if all.grow(30.0).has_point(s[0] as Vector2):
			standing.erase(s)
			for n in s[1]: away.call(n)
	_tall = _tall.filter(func(t: Array) -> bool: return not gone.has(t[0]))
	for h in hazards.duplicate():
		if all.intersects(h.rect as Rect2):
			hazards.erase(h)
			for n in h.made: away.call(n)
	for q in [Vector2.ZERO, Vector2(230, 0), Vector2(-230, 0), Vector2(0, 170), Vector2(0, -170)]:
		portal = r.get_center() + (q as Vector2)
		if not things.any(func(t: Dictionary) -> bool: return (t.pos as Vector2).distance_to(portal) < 150.0): break
	paving.position = Stage.at(r.get_center(), 0.3)
	dressing.light_up(r)
	for y in range(floori(all.position.y / RiftMap.CELL), ceili(all.end.y / RiftMap.CELL)):
		for x in range(floori(all.position.x / RiftMap.CELL), ceili(all.end.x / RiftMap.CELL)):
			if map.at(Vector2i(x, y)) == 0 and map.inside(Vector2i(x, y)): fog.set_pixel(x, y, ROCK)

## Who and what belongs to the fight is inside r: he, those at his side, the foes at his heels, and whatever lay where rock is now.
func gather(r: Rect2) -> void:
	var inner := r.grow(-50.0)
	var into := func(n: Node2D) -> void:
		n.global_position = n.global_position.clamp(inner.position, inner.end)
		Stage.jumped(n)
	for h in heroes:
		if h.far: continue
		if not r.has_point(h.global_position): place(h, h.global_position.clamp(inner.position, inner.end))
		for a in h.helpers.allies: if is_instance_valid(a) and not r.has_point(a.global_position): into.call(a)
	for e in enemies.duplicate():
		if not is_instance_valid(e): continue
		if e.mirror: continue
		if (def.get("level", 0) as int) > 0: banish(e)
		elif not r.has_point(e.global_position) and (solid_at(e.global_position) or not e.asleep and gap(e.global_position) < 1100.0): into.call(e)
	for t in things:
		if t.has("loot") and is_instance_valid(t.loot) and solid_at(t.pos as Vector2):
			into.call(t.loot)
			t.pos = (t.loot as Node2D).global_position

## The next foe of a pack: they come one a step, still out of sight, for a whole pack at once held the game up.
var _pack_i: int = -1      ## of whose pack the one is that comes now
func _bring(pk: Dictionary) -> void:
	pk.spawned = true
	_pack_i = packs.find(pk)
	_bring_one(pk)
	_pack_i = -1

func _bring_one(pk: Dictionary) -> void:
	var i := (pk.members as Array).size()
	if i >= (pk.foes as Array).size(): return
	var f: Dictionary = pk.foes[i]
	var e := add_enemy(f.id as String, _stands(pk, i), f.kind as String, f.powers as Array)
	e.points = points_of(f.id as String, f.kind as String)
	e.asleep = not pk.awake
	if pk.get("waits", false) and e.asleep: FoeTricks.hide(e)
	e.titled = i == 0
	if f.has("name"): e.display_name = f.name
	if e.kit != null:
		e.kit.pack = pk.members
		e.kit.plan(i)
	e.stirred.connect(func() -> void: _wake(pk))
	e.died.connect(func(_x: Enemy) -> void:
		for m in pk.members:
			if is_instance_valid(m) and m != e and (m as Enemy).kit != null:
				(m as Enemy).kit.mourn(e)
		if i == 0 and pk.awake and not e.banished:
			for m in pk.members: if is_instance_valid(m) and m != e: (m as Enemy).scatter())
	(pk.members as Array).append(e)

## Where the i-th of a pack stands: wound outwards from its middle like the seeds of a sunflower, on floor one can walk to from there.
func _stands(pk: Dictionary, i: int) -> Vector2:
	var mid := map.pos_of(pk.cell as Vector2i)
	var k: int = pk.get("next", pk.get("round", 0))
	var at := mid
	for tries in 40:
		at = mid + Vector2.from_angle(k * 2.39996 + (pk.cell as Vector2i).x) * (46.0 * sqrt(k) + (4.0 if i % 2 == 0 else -4.0)) * Vector2(1.0, 0.86)
		k += 1
		if not map.solid_at(at) and map.clear_line(mid, at): break
		at = mid
	pk["next"] = k
	return at

func _wake(pk: Dictionary) -> void:
	if pk.awake:
		return
	pk.awake = true
	for m in pk.members:
		if is_instance_valid(m):
			(m as Enemy).asleep = false
			if not (m as Enemy).visible: FoeTricks.emerge(m, randf() * 0.45)

func kill_all() -> void:
	for e in enemies.duplicate():
		if is_instance_valid(e):
			e.uncounted = true
			e.perish()

# --- where things may go -------------------------------------------------------------------------------------------
func solid_at(p: Vector2) -> bool:
	return map.solid_at(p)

## Shots stop at rock; over a chasm they fly on.
func stops_shot(p: Vector2) -> bool:
	return map.solid_at(p) and not fd.get("chasm", false) and not map.marked.has(map.cell_of(p))      # a plinth is no higher than a knee

func sees(a: Vector2, b: Vector2) -> bool:
	return fd.get("chasm", false) or map.clear_line(a, b)

## Steps on foot from the hero to there; -1: there is no way, or a long one (_look_around).
func steps(p: Vector2) -> int:
	var c := map.cell_of(map.floor_near(p, p))
	return _flow[map._i(c)] if map.inside(c) and not _flow.is_empty() else -1

## The way from `from` to the hero: straight when nothing is in between, else down the flow field round the corners.
func steer(from: Vector2, to: Vector2) -> Vector2:
	var straight := (to - from).normalized()
	if map.clear_line(from, to):
		return straight
	var c := map.cell_of(from)
	if not map.inside(c) or _flow.is_empty():
		return straight
	var best := _flow[map._i(c)]
	if best < 0:
		best = 1 << 30
	var go := Vector2.ZERO
	for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		var q: Vector2i = c + o
		if map.at(q) == 0 or (o.x != 0 and o.y != 0 and (map.at(c + Vector2i(o.x, 0)) == 0 or map.at(c + Vector2i(0, o.y)) == 0)):
			continue   # never cut a corner
		var v := _flow[map._i(q)]
		if v >= 0 and v < best:
			best = v
			go = map.pos_of(q) - from
	return go.normalized() if go != Vector2.ZERO else straight

# --- loop ----------------------------------------------------------------------------------------------------------
func _process(_d: float) -> void:
	var here := Stage.where(player)
	_dust.position = here
	stage.lamp.position = Stage.at(here + Vector2(0, 10), 105.0)
	for h in _lamps: (_lamps[h] as OmniLight3D).position = Stage.at(Stage.where(h) + Vector2(0, 10), 105.0)

func _physics_process(delta: float) -> void:
	_t += delta
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.2
		_look_around()
	var led := RiftNet.leads()      # else another machine looks after all of them
	if led: for pk in packs:
		if pk.spawned and (pk.members as Array).size() < (pk.foes as Array).size() and Stage.turn(): _bring(pk)
	if led: _spread_out()
	_round_the_trunk()
	_hazards(delta)
	if led: _strikes(delta)
	Outline.light(player.global_position + Vector2(0, -30))
	if Engine.get_physics_frames() % 3 == 0:
		_see_through()
	if _wave >= 0.0: _sweep(delta)
	if led and Engine.get_physics_frames() % 30 == 0 and state == "hunt" and last_floor() and not packs.is_empty() and empty(): _more_come()

## Nobody walks through the Burning Tree: its trunk pushes them aside, so that they come round it (a solid body would stop whoever walks straight at it).
## A dash or a leap passes it, as it passes everything but the walls.
const TRUNK := 38.0
func _round_the_trunk() -> void:
	if shrine_at == Vector2.INF: return
	for b in (heroes as Array) + enemies:      # (untyped: some of them may be gone already)
		if not is_instance_valid(b) or b is Boss or b.collision_mask & 1 == 0: continue
		var off: Vector2 = b.global_position - shrine_at
		if off.length_squared() < TRUNK * TRUNK: b.global_position = shrine_at + (off if off.length_squared() > 1.0 else Vector2.DOWN).normalized().rotated(0.01) * TRUNK

## A horde, not a heap: awake foes push gently off one another.
func _spread_out() -> void:
	if Engine.get_physics_frames() % 2 == 1:
		return   # every other tick is enough: the push stays on until the next look
	var up: Array[Enemy] = []
	for e in enemies:
		if is_instance_valid(e) and not e.asleep and not e is Boss:
			e.nudge = Vector2.ZERO
			up.append(e)
	Enemy.crowd = up.size()
	Enemy.busy = [0, 0]
	for e in up: if e.common() and e.state != "move" and e.state != "recover": Enemy.busy[int(e.throws())] += 1
	var by := {}      ## a square of the floor -> who stands in it: only neighbours are asked, however many there are
	for i in up.size():
		var c := Vector2i((up[i].global_position / 96.0).floor())
		for o in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			for j: int in by.get(c + o, []):
				var d := up[i].global_position - up[j].global_position
				var want := (up[i].hit_radius + up[j].hit_radius) * 1.15
				if absf(d.x) < want and d.length() < want:
					var push := (d.normalized() if d != Vector2.ZERO else Vector2.from_angle(i)) * (want - d.length()) * 5.0
					up[i].nudge += push
					up[j].nudge -= push
		if by.has(c): by[c].append(i)
		else: by[c] = [i]

func _look_around() -> void:
	var cells := heroes.map(func(h: Player) -> Vector2i: return map.cell_of(h.global_position))
	_flow = map.flow_from(cells[0] as Vector2i, 26, Rect2i(), Vector2i(-1, -1), cells.slice(1))
	if RiftNet.leads(): for pk in packs:
		if not pk.spawned and gap(map.pos_of(pk.cell as Vector2i)) < SPAWN_PX:
			_bring(pk)
		if pk.spawned and not pk.awake:
			var d := _flow[map._i(pk.cell as Vector2i)]
			if d >= 0 and d <= (FoeTricks.LIE if pk.get("waits", false) else WAKE_CELLS):
				_wake(pk)
	for c: Vector2i in cells:
		for y in range(maxi(c.y - 8, 0), mini(c.y + 9, map.h)):
			for x in range(maxi(c.x - 11, 0), mini(c.x + 12, map.w)):
				if Vector2((x - c.x) / 11.6, (y - c.y) / 8.6).length_squared() > 1.0 or map.secret.has_point(Vector2i(x, y)) and not map.secret.has_point(c): continue
				fog.set_pixel(x, y, Color.WHITE if map.grid[y * map.w + x] == 1 else ROCK)
	fog_tex.update(fog)

## In a normal rift he is fiercer than what guards a keystone rift (RiftData.LASTS, DEEP_FURY), and whoever is on the stage fights on beside him.
func _boss_wakes() -> void:
	state = "sealed_in"
	if RiftNet.leads() and not is_instance_valid(boss): raise_boss()      # else the head tells of him

func raise_boss() -> Boss:
	state = "sealed_in"
	stage.dim(0.42, 1.2)
	var level := def.get("level", 0) as int
	var b := Boss.new()
	b.setup(def.boss as String, false)
	b.arena = arena_rect()
	b.hp_mult = RiftData.life_of("boss", level, deals, WagerData.times(terms, "hp") * more_life) / (BossesData.get_def(def.boss as String).hp as float)
	b.position = rise_at if rise_at != Vector2.INF else b.arena.position + Vector2(600, 190)
	b.spawn_cb = func(id: String, pos: Vector2) -> void: add_enemy(id, pos.clamp(b.arena.position + Vector2(40, 40), b.arena.end - Vector2(40, 40))).called = true
	add_child(b)
	b.enter()
	if not boss_powers.is_empty():
		b.empower(boss_powers)
	boss = b
	_track(b)
	if level == 0: threat = _calm_threat * RiftData.DEEP_FURY
	b.died.connect(func(_x: Enemy) -> void: _boss_down())
	return b

func _boss_down() -> void:
	threat = _calm_threat
	for e in enemies.duplicate():   # whom he called goes with him
		if is_instance_valid(e) and (e as Enemy).called and not (e as Enemy).mirror:
			e.points = 0.0
			e.uncounted = true
			e.perish()
	_finish()
	if upheaval != null: upheaval.fall()

func _finish() -> void:
	state = "cleared"
	exit_open = true
	stage.dim(1.0, 1.5)
	create_tween().tween_property(_floor_sign, "modulate:a", 0.12, 1.0)
	_gate("Step out of the rift", portal, exit_entered)
	cleared.emit()

## The way down stands at the far end from the start, and where he came in the way back up: he goes when he likes.
var up: Dictionary = {}
func _build_way() -> void:
	var depth := def.get("depth", 0) as int
	if depth > 0:
		up = _gate("Back to floor %d" % depth, _free(entry + Vector2(0, -125)), back_entered)
		up["back"] = true
	if last_floor(): return
	way = _gate("Down to floor %d" % (depth + 2), portal, exit_entered)
	way["way"] = true

## The guardian comes: nobody leaves now.
func close_way() -> void:
	for t in [way, up]:
		things.erase(t)
		for n in t.get("of", []): if is_instance_valid(n): n.queue_free()
	way = {}
	up = {}

## A standing ring of light, and what it says when he steps through.
func _gate(label: String, at: Vector2, says: Signal) -> Dictionary:
	var light := TexLayer.light(self, at, 210.0, (fd.accent as Color).lerp(Color(0.6, 0.7, 1.0), 0.5), 0.9 if Fx.solid(self) == null else 0.32, 0.2)
	var gate := Node2D.new()
	var tex := WeaponArt.fx("rune")
	gate.position = at
	gate.draw.connect(func() -> void:   # a standing ring of light
		if Fx.solid(self) != null: return   # Auras.portal
		var ac := (fd.accent as Color).lightened(0.3)
		for i in 7:
			var k := fmod(_t * 0.5 + i / 7.0, 1.0)
			gate.draw_set_transform(Vector2(0, -52), 0.0, Vector2(0.62, 1.0))
			gate.draw_circle(Vector2.ZERO, 62.0 * (1.0 - k), Color(ac.r * k, ac.g * k, ac.b * k, 0.35))
		gate.draw_arc(Vector2.ZERO, 62.0, 0.0, TAU, 48, Color(ac.r, ac.g, ac.b, 0.95), 5.0)
		gate.draw_set_transform(Vector2(0, -52), _t, Vector2(0.62, 1.0))
		gate.draw_texture_rect(tex, Rect2(-70, -70, 140, 140), false, Color(ac.r, ac.g, ac.b, 0.7)))
	var tm := Timer.new()
	tm.wait_time = 0.033
	tm.autostart = true
	tm.timeout.connect(gate.queue_redraw)
	gate.add_child(tm)
	add_child(gate)
	if Fx.solid(self) != null: Auras.portal(gate, Spells.now, (fd.accent as Color).lightened(0.3))
	var t := {"pos": at, "label": label, "act": func() -> void: says.emit(), "of": [gate, light]}
	things.append(t)
	return t

## The nearest thing he could use, or {}.
func near_thing(him: Player = player) -> Dictionary:
	var best: Dictionary = {}
	var bd := 84.0
	for t in things:
		var d := Mover.gap(him.global_position, t)
		if d < bd:
			bd = d
			best = t
	return best

## What the cursor is on: loot, a shrine, the portal's own prompt.
func thing_at(at: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var bd := 52.0
	for t in things:
		var d := 30.0 if t.has("box") and (t.box as Rect2).has_point(at) else ((t.pos as Vector2) + Vector2(0, -16)).distance_to(at)
		if d < bd:
			bd = d
			best = t
	return best

func use(t: Dictionary) -> void:
	if not things.has(t):
		return   # gone while he walked there
	if not t.has("stays"): things.erase(t)
	(t.act as Callable).call()

## Telegraphed ground strikes of the floor's own kind, near the hero, while a pack is on him.
func _strikes(delta: float) -> void:
	if state != "hunt" or not fd.has("strike") or not enemies.any(func(e) -> bool: return is_instance_valid(e) and not e.asleep and gap(e.global_position) < 700.0):
		return
	_strike_t -= delta
	if _strike_t > 0.0 or TimeStop.stands(self):
		return
	var st: Dictionary = fd.strike
	_strike_t = (st.interval as float) * randf_range(0.85, 1.15)
	for i in st.count as int:
		var near := randf() < (st.aim as float)
		var pos := _free(heroes[randi() % heroes.size()].global_position + Vector2(randf_range(-90.0, 90.0), randf_range(-90.0, 90.0)) * (1.0 if near else 4.0))
		AoeZone.spawn(self, pos, st.radius as float, st.delay as float, st.dmg as float, ((fd.hazard as Dictionary).color as Color).lerp(Color(1.0, 0.95, 0.7), 0.5)).art = st.get("art", "")
	Sfx.play("hazard")

func _hazards(delta: float) -> void:
	_hz_tick -= delta
	for h in hazards:
		var d: Dictionary = h
		var hot := false
		for h_ in heroes:
			if h_.far or not burns(d, h_.global_position) or h_.flying(): continue
			h_.slow = minf(h_.slow, d.slow as float)
			if (d.dps as float) > 0.0 and _hz_tick <= 0.0:
				h_.health.take_damage((d.dps as float) * 0.4 * threat, true)
				hot = true
		if hot:
			_hz_tick = 0.4
			Sfx.play("hazard")
