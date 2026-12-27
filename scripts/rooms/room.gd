class_name Room
extends Node2D
## One rift floor: a long map (RiftMap) with packs that wake as the hero comes near, a bar that fills with every kill, a seal
## that breaks when it is full and the boss behind it. Its death opens the portal. Everything walkable is decided by `map`.

signal cleared                    ## the boss is dead
signal exit_entered               ## the hero steps through the portal
signal enemy_died(e: Enemy)
signal seal_broken

var def: Dictionary = {}          ## theme, boss, level, depth, seed
var fd: Dictionary = {}
var map: RiftMap
var stage: Stage                  ## the 3D world under it all
var _tall: Array = []             ## [prop node, half its width, its height]: they turn glassy when he is behind them
var player: Player
var state: String = "hunt"        ## hunt | sealed_in (the boss fight) | cleared
var type: String = "rift"
var exit_open: bool = false
var enemies: Array[Enemy] = []    ## alive and on the map
var packs: Array = []             ## waiting: {cell, foes: [{id, kind, powers}], spawned, awake, members}
var boss: Boss
var boss_powers: Array[String] = []
var progress: float = 0.0
var goal: float = 1.0
var full: bool = false
var threat: float = 1.0           ## everything that hurts here is multiplied by this (level and depth)
var hp_scale: float = 1.0
var terms: Array = []             ## the demon's terms this rift was entered on (WagerData)
var bounds: Rect2
var hazards: Array = []
var remains: Array[Remains] = []
var things: Array = []            ## what a click can use: {pos, label, act: Callable}
var entry: Vector2
var portal: Vector2
var _floor_sign: Sprite2D      ## the great sign on the arena's floor, spent when the way opens
var fog: Image                    ## the minimap: floor cells seen so far
var fog_tex: ImageTexture
var _t: float = 0.0
var _tick: float = 0.0
var _strike_t: float = 4.0
var _hz_tick: float = 0.0
var _flow := PackedInt32Array()
var _seal: StaticBody2D
var _seal_light: TexLayer
var _portal_light: TexLayer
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

func setup(room_def: Dictionary, p: Player) -> void:
	def = room_def
	player = p
	fd = FloorsData.get_floor(def.theme as int)
	terms = def.get("terms", [])
	threat = RiftData.dmg_mult(def.get("level", 0) as int, def.get("depth", 0) as int) * WagerData.times(terms, "threat")
	hp_scale = RiftData.hp_mult(def.get("level", 0) as int, def.get("depth", 0) as int) * WagerData.times(terms, "hp")

# What of a floor is only numbers (its map, the walls nobody passes, the shape of its rock) is reckoned on another core while he still fights on the one before:
# done when he steps through the portal it held the game up for a fifth of a second.
static var _next: Dictionary = {}         ## {of: [theme, seed], task, got}
static func ahead(theme: int, sd: int) -> void:
	joined()
	var job := {"of": [theme, sd]}
	job["task"] = WorkerThreadPool.add_task(func() -> void: job["got"] = reckon(theme, sd), false, "the next floor")
	_next = job

static func reckon(theme: int, sd: int) -> Array:
	var d := FloorsData.get_floor(theme)
	var m := RiftMap.generate(d.layout as String, sd)
	return [m, m.wall_polygons(), Terrain.lay(m, d)]

## What was reckoned, finished. Nothing of it is left running or kept.
static func joined() -> Dictionary:
	var was := _next
	_next = {}
	if was.has("task"): WorkerThreadPool.wait_for_task_completion(was.task as int)
	return was

func _ready() -> void:
	_rng.seed = def.get("seed", 1) as int
	var of := [def.theme as int, def.get("seed", 1) as int]
	var was := joined()
	var got: Array = was.got if was.get("of") == of else reckon(of[0], of[1])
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
	_build_stones()
	_build_decor()
	_build_seal()
	fog = Image.create(map.w, map.h, false, Image.FORMAT_RGBA8)
	fog_tex = ImageTexture.create_from_image(fog)
	var cam := Camera2D.new()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(bounds.size.x)
	cam.limit_bottom = int(bounds.size.y)
	cam.position = entry
	add_child(cam)
	var tint := CanvasModulate.new()
	tint.color = (fd.tint as Color) * Color(0.78, 0.78, 0.8)
	add_child(tint)
	_build_dust()
	if player.get_parent() != null:
		player.get_parent().remove_child(player)
	add_child(player)
	stage.shade(player, entry, 13.0, 78.0)
	place_hero(entry)

func place_hero(p: Vector2) -> void:
	player.mover.clear()
	player.global_position = p
	Stage.jumped(player)
	player.velocity = Vector2.ZERO
	_tick = 0.0
	_look_around()

func arena_rect() -> Rect2:
	return map.world_rect(map.arena)

# --- building ------------------------------------------------------------------------------------------------------
func _build_walls(polygons: Array) -> void:
	var b := StaticBody2D.new()
	b.collision_layer = WALL_LAYER
	b.collision_mask = 0
	for poly: PackedVector2Array in polygons:
		var sh := ConvexPolygonShape2D.new()
		sh.points = poly
		var c := CollisionShape2D.new()
		c.shape = sh
		b.add_child(c)
	add_child(b)

func _build_seal() -> void:
	var r := map.world_rect(map.door)
	_seal = StaticBody2D.new()
	_seal.collision_layer = WALL_LAYER
	_seal.collision_mask = 0
	var c := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(40, r.size.y)
	c.shape = rs
	_seal.add_child(c)
	_seal.position = r.get_center()
	add_child(_seal)
	_seal_light = TexLayer.light(self, r.get_center(), 170.0, Color(1.0, 0.15, 0.1), 0.6, 0.25)

func sealed() -> bool:
	return _seal != null and not (_seal.get_child(0) as CollisionShape2D).disabled

func _shut(on: bool) -> void:
	(_seal.get_child(0) as CollisionShape2D).set_deferred("disabled", not on)
	_seal_light.base_alpha = 0.6 if on else 0.0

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
		hazards.append({"rect": r, "dps": hz.dps, "slow": hz.slow, "color": hz.color})
		Dressing.pool(stage, r, WeaponArt.world("hazard_%d" % art), hz.color as Color, Vector2(0.012, 0.006) if art in [1, 4, 6, 10, 11, 12, 13, 15, 16] else Vector2.ZERO)

## Is p in that pool? Its corners are round, as it is drawn.
static func burns(h: Dictionary, p: Vector2) -> bool:
	var r: Rect2 = h.rect
	var o := ((p - r.get_center()) / (r.size * 0.5)).abs()
	return o.x < 1.0 and o.y < 1.0 and pow(o.x, 2.6) + pow(o.y, 2.6) < 1.0

## All that stands and lies about (Dressing), and the arena's sign.
func _build_decor() -> void:
	Dressing.furnish(self)
	var rune := Sprite2D.new()   # the arena's great seal
	rune.texture = WeaponArt.fx("rune")
	rune.position = portal + Vector2(0, 20)
	rune.scale = Vector2.ONE * (430.0 / rune.texture.get_width())
	var ac := (fd.accent as Color).lightened(0.35)
	rune.modulate = Color(ac.r, ac.g, ac.b, 0.3)   # the floor piece under it is the picture; this is the seal's light on it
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
	var q := player.global_position
	for t in _tall:
		var d := (t[0] as Node2D).position - q
		var hides := d.y > 4.0 and d.y < (t[2] as float) + 10.0 and absf(d.x) < (t[1] as float) + 14.0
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

## The wager shrine, once a floor, somewhere on the way (RunController answers it). It looks like nothing else and the same everywhere.
var shrine_used: Callable = Callable()
var shrine_at := Vector2.INF
func _build_shrine() -> void:
	var at := map.spots(_rng, 20.0, 3).map(map.pos_of)
	var dry := at.filter(func(p: Vector2) -> bool: return not hazards.any(func(h: Dictionary) -> bool: return (h.rect as Rect2).grow(110.0).has_point(p)))
	if at.is_empty():
		return
	var p: Vector2 = dry[dry.size() / 2] if not dry.is_empty() else at[at.size() / 2]
	shrine_at = p
	var n := Node2D.new()
	n.position = p
	add_child(n)
	var lit := [true]
	var solid := Fx.solid(self) != null
	var light := TexLayer.light(self, p, 260.0, Auras.HOLY, 0.12 if solid else 0.55)
	if solid:
		Auras.shrine(n, Spells.now, func() -> bool: return lit[0])
	else:
		n.draw.connect(func() -> void: put_tex(n, WeaponArt.prop("brazier", fd.art as int), Vector2.ZERO, 96.0, false))
	var shrine := {"pos": p, "label": "The wager shrine: life, a set piece or shards", "sign": true}
	shrine["act"] = func() -> void:   # answered it goes dark; left alone it waits
		lit[0] = false
		light.visible = false
		if shrine_used.is_valid():
			shrine_used.call(func() -> void:
				lit[0] = true
				light.visible = true
				things.append(shrine))
	things.append(shrine)

## Two stones on the way, one early and one late, that help at a touch (Boons), each once. Not beside the shrine, and not in a pool.
var stones: Array = []        ## where they stand
func _build_stones() -> void:
	var at := map.spots(_rng, 18.0, 7).map(map.pos_of).filter(func(p: Vector2) -> bool: return p.distance_to(shrine_at) > 420.0 and not hazards.any(func(h: Dictionary) -> bool: return (h.rect as Rect2).grow(90.0).has_point(p)))
	var kinds := Boons.KINDS.keys()
	for i in ([at.size() / 3, at.size() - 1] if at.size() > 1 else range(at.size())):
		var p: Vector2 = at[i]
		var kind: String = kinds.pop_at(_rng.randi() % kinds.size())
		var k: Dictionary = Boons.KINDS[kind]
		var n := Node2D.new()
		n.position = p
		add_child(n)
		var lit := [true]
		var light := TexLayer.light(self, p, 210.0, k.col as Color, 0.1 if Fx.solid(self) != null else 0.5)
		if Fx.solid(self) != null: Auras.stone(n, Spells.now, k.col as Color, func() -> bool: return lit[0])
		stones.append(p)
		things.append({"pos": p, "label": "%s: %s, %d s" % [k.name, k.says, int(Boons.SEC)], "mark": k.col, "boon": kind, "act": func() -> void:
			lit[0] = false
			light.visible = false
			player.boons.give(kind)})

# --- packs ---------------------------------------------------------------------------------------------------------
func _plan_packs() -> void:
	var level := def.get("level", 0) as int
	var all := EnemiesData.ENEMIES.keys().filter(func(id: String) -> bool: return EnemiesData.ready(id) and EnemiesData.get_def(id).behavior != "burst")   # a champion does not blow itself up
	var spots := map.spots(_rng, RiftData.PACK_GAP, RiftData.PACKS)
	var elite_at: Dictionary = {}
	for k in RiftData.ELITE_PACKS:   # spread along the way
		elite_at[clampi(roundi((k + 0.6) * spots.size() / RiftData.ELITE_PACKS), 0, spots.size() - 1)] = true
	var total := 0.0
	for i in spots.size():
		var foes: Array = []
		if elite_at.has(i):
			var id: String = all[_rng.randi() % all.size()]
			var pw := AffixData.roll(_rng, RiftData.powers(level) + WagerData.plus(terms, "elite"), id)
			if _rng.randf() < RiftData.LEADER_CHANCE:
				foes.append({"id": id, "kind": "leader", "powers": pw})
				for j in 3:
					foes.append({"id": _common(), "kind": "", "powers": []})
			else:
				for j in 3:
					foes.append({"id": id, "kind": "champion", "powers": pw})
		else:
			var main := _common()
			for j in _rng.randi_range(RiftData.HORDE.x, RiftData.HORDE.y):
				foes.append({"id": main if _rng.randf() < 0.6 else _common(), "kind": "", "powers": []})
		for f in foes:
			total += points_of(f.id as String, f.kind as String)
		packs.append({"cell": spots[i], "foes": foes, "spawned": false, "awake": false, "members": []})
	goal = maxf(total / RiftData.SURPLUS, 1.0)
	if level > 0:
		boss_powers.assign(AffixData.roll(_rng, RiftData.boss_powers(level) + WagerData.plus(terms, "boss"), "boss"))

func _common() -> String:
	var pool: Array = (fd.enemies as Array) + (fd.get("guests", []) as Array).filter(EnemiesData.ready)
	return pool[_rng.randi() % pool.size()]

static func points_of(id: String, kind: String) -> float:
	if RiftData.POINTS.has(kind):
		return RiftData.POINTS[kind]
	return clampf((EnemiesData.get_def(id).get("hp", 100.0) as float) / 110.0, 0.5, 2.0)

## kind: "" | "champion" | "leader". Enemies added this way are awake and worth nothing on the bar unless a pack brought them.
func add_enemy(id: String, pos: Vector2, kind: String = "", powers: Array = []) -> Enemy:
	var e := Enemy.new()
	e.setup(id, kind != "")
	e.kind = kind
	e.hp_mult = hp_scale * RiftData.HOME_HP[RiftData.home_of(id)]
	e.dmg_mult = RiftData.HOME_DMG[RiftData.home_of(id)]
	e.position = _free(pos)
	add_child(e)
	if not powers.is_empty():
		e.empower(powers)
	_track(e)
	return e

## pos, or the nearest floor to it.
func _free(pos: Vector2) -> Vector2:
	if not map.solid_at(pos):
		return pos
	var c := map.cell_of(pos)
	for r in range(1, 8):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if map.at(c + Vector2i(x, y)) == 1:
					return map.pos_of(c + Vector2i(x, y))
	return entry

func _track(e: Enemy) -> void:
	enemies.append(e)
	stage.shade(e, e.position, e.hit_radius * 0.8, e.hit_radius * 4.2)
	var haste := WagerData.times(terms, "speed")
	if haste != 1.0:
		e.def = e.def.duplicate()
		e.def["speed"] = (e.def.get("speed", 0.0) as float) * haste
	e.died.connect(func(x: Enemy) -> void:
		enemies.erase(x)
		if x.points > 0.0 and not full:
			progress += x.points / goal
			if progress >= 1.0:
				fill_bar()
		enemy_died.emit(x))

func fill_bar() -> void:
	progress = 1.0
	if full:
		return
	full = true
	_shut(false)
	Sfx.play("boss_phase")
	Fx.shake(self, 8.0, 0.4)
	seal_broken.emit()

## The next foe of a pack: they come one a step, still out of sight, for a whole pack at once held the game up.
func _bring(pk: Dictionary) -> void:
	pk.spawned = true
	var i := (pk.members as Array).size()
	if i >= (pk.foes as Array).size(): return
	var f: Dictionary = pk.foes[i]
	var off := Vector2.ZERO if i == 0 else Vector2.RIGHT.rotated(TAU * i / (pk.foes as Array).size() + _rng.randf()) * _rng.randf_range(50.0, 78.0)
	var e := add_enemy(f.id as String, map.pos_of(pk.cell as Vector2i) + off, f.kind as String, f.powers as Array)
	e.points = points_of(f.id as String, f.kind as String)
	e.asleep = not pk.awake
	e.titled = i == 0
	e.stirred.connect(func() -> void: _wake(pk))
	e.died.connect(func(_x: Enemy) -> void:
		for m in pk.members:
			if is_instance_valid(m) and m != e and (m as Enemy).kit != null:
				(m as Enemy).kit.mourn())
	(pk.members as Array).append(e)

func _wake(pk: Dictionary) -> void:
	if pk.awake:
		return
	pk.awake = true
	for m in pk.members:
		if is_instance_valid(m):
			(m as Enemy).asleep = false

func kill_all() -> void:
	for e in enemies.duplicate():
		if is_instance_valid(e):
			e.uncounted = true
			e.health.take_damage(1e12)

# --- where things may go -------------------------------------------------------------------------------------------
func solid_at(p: Vector2) -> bool:
	return map.solid_at(p)

## Shots stop at rock and at the seal; over a chasm they fly on.
func stops_shot(p: Vector2) -> bool:
	if sealed() and map.door.has_point(map.cell_of(p)):
		return true
	return map.solid_at(p) and not fd.get("chasm", false)

func sees(a: Vector2, b: Vector2) -> bool:
	return fd.get("chasm", false) or map.clear_line(a, b)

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

func _physics_process(delta: float) -> void:
	_t += delta
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.2
		_look_around()
	for pk in packs:
		if pk.spawned and (pk.members as Array).size() < (pk.foes as Array).size() and Stage.turn(): _bring(pk)
	_spread_out()
	_hazards(delta)
	_strikes(delta)
	Outline.light(player.global_position + Vector2(0, -30))
	if Engine.get_physics_frames() % 3 == 0:
		_see_through()
	if state == "hunt" and full and arena_rect().grow(-70.0).has_point(player.global_position):
		_boss_wakes()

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
	for i in up.size():
		for j in range(i + 1, up.size()):
			var d := up[i].global_position - up[j].global_position
			var want := (up[i].hit_radius + up[j].hit_radius) * 1.15
			if absf(d.x) < want and d.length() < want:
				var push := (d.normalized() if d != Vector2.ZERO else Vector2.from_angle(i)) * (want - d.length()) * 5.0
				up[i].nudge += push
				up[j].nudge -= push

func _look_around() -> void:
	var c := map.cell_of(player.global_position)
	_flow = map.flow_from(c, 26, map.door if sealed() else Rect2i())
	for pk in packs:
		if not pk.spawned and map.pos_of(pk.cell as Vector2i).distance_to(player.global_position) < SPAWN_PX:
			_bring(pk)
		if pk.spawned and not pk.awake:
			var d := _flow[map._i(pk.cell as Vector2i)]
			if d >= 0 and d <= WAKE_CELLS:
				_wake(pk)
	var art: Color = (fd.accent as Color).lerp(Color.WHITE, 0.55)
	for y in range(maxi(c.y - 8, 0), mini(c.y + 9, map.h)):
		for x in range(maxi(c.x - 11, 0), mini(c.x + 12, map.w)):
			if map.grid[y * map.w + x] == 1:
				fog.set_pixel(x, y, Color(art.r, art.g, art.b, 0.5))
	fog_tex.update(fog)

func _boss_wakes() -> void:
	state = "sealed_in"
	_shut(true)
	stage.dim(0.42, 1.2)
	_seal_light.base_alpha = 0.6
	var b := Boss.new()
	b.setup(def.boss as String, false)
	b.arena = arena_rect()
	b.hp_mult = hp_scale * RiftData.boss_share(def.get("level", 0) as int, def.get("depth", 0) as int) * RiftData.BOSS_HP / (BossesData.get_def(def.boss as String).hp as float)
	b.position = b.arena.position + Vector2(600, 190)
	b.spawn_cb = func(id: String, pos: Vector2) -> void: add_enemy(id, pos.clamp(b.arena.position + Vector2(40, 40), b.arena.end - Vector2(40, 40)))
	for e in enemies.duplicate():   # nobody follows him in
		if not b.arena.has_point(e.global_position):
			e.asleep = true
	add_child(b)
	if not boss_powers.is_empty():
		b.empower(boss_powers)
	boss = b
	_track(b)
	b.died.connect(func(_x: Enemy) -> void: _boss_down())

func _boss_down() -> void:
	for e in enemies.duplicate():
		if is_instance_valid(e) and arena_rect().has_point(e.global_position):
			e.points = 0.0
			e.uncounted = true
			e.health.take_damage(1e12)
	_shut(false)
	_finish()

func _finish() -> void:
	state = "cleared"
	exit_open = true
	stage.dim(1.0, 1.5)
	create_tween().tween_property(_floor_sign, "modulate:a", 0.12, 1.0)
	_portal_light = TexLayer.light(self, portal, 210.0, (fd.accent as Color).lerp(Color(0.6, 0.7, 1.0), 0.5), 0.9 if Fx.solid(self) == null else 0.32, 0.2)
	var gate := Node2D.new()
	var tex := WeaponArt.fx("rune")
	gate.position = portal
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
	things.append({"pos": portal, "label": "Step through the portal", "act": func() -> void: exit_entered.emit()})
	cleared.emit()

## The nearest thing he could use, or {}.
func near_thing() -> Dictionary:
	var best: Dictionary = {}
	var bd := 84.0
	for t in things:
		var d := (t.pos as Vector2).distance_to(player.global_position)
		if d < bd:
			bd = d
			best = t
	return best

## What the cursor is on: loot, a shrine, the portal's own prompt.
func thing_at(at: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var bd := 52.0
	for t in things:
		var d := ((t.pos as Vector2) + Vector2(0, -16)).distance_to(at)
		if d < bd:
			bd = d
			best = t
	return best

func use(t: Dictionary) -> void:
	if not things.has(t):
		return   # gone while he walked there
	things.erase(t)
	(t.act as Callable).call()

## Telegraphed ground strikes of the floor's own kind, near the hero, while a pack is on him.
func _strikes(delta: float) -> void:
	if state != "hunt" or not fd.has("strike") or not enemies.any(func(e) -> bool: return is_instance_valid(e) and not e.asleep and e.global_position.distance_to(player.global_position) < 700.0):
		return
	_strike_t -= delta
	if _strike_t > 0.0 or TimeStop.stands(self):
		return
	var st: Dictionary = fd.strike
	_strike_t = (st.interval as float) * randf_range(0.85, 1.15)
	for i in st.count as int:
		var near := randf() < (st.aim as float)
		var pos := _free(player.global_position + Vector2(randf_range(-90.0, 90.0), randf_range(-90.0, 90.0)) * (1.0 if near else 4.0))
		AoeZone.spawn(self, pos, st.radius as float, st.delay as float, st.dmg as float, ((fd.hazard as Dictionary).color as Color).lerp(Color(1.0, 0.95, 0.7), 0.5)).art = st.get("art", "")
	Sfx.play("hazard")

func _hazards(delta: float) -> void:
	_hz_tick -= delta
	for h in hazards:
		var d: Dictionary = h
		if burns(d, player.global_position) and not player.is_dashing():
			player.slow = minf(player.slow, d.slow as float)
			if (d.dps as float) > 0.0 and _hz_tick <= 0.0:
				player.health.take_damage((d.dps as float) * 0.4 * threat, true)
				_hz_tick = 0.4
				Sfx.play("hazard")
