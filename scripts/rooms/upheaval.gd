class_name Upheaval
extends Node
## The bar is full: the ground breaks open where he stands, and a boss climbs out of it. The rock within a stage of 20 x 11 cells bursts, so that every boss has the
## open ground his attacks are made for, and rock closes round it; when the boss is dead it falls again and the way back is free. Child of the Room.
## Nothing of it may stop the game: what is only numbers is reckoned on another core (job), what has to be built here is built in small parts while the ground
## still trembles (steps), and the change itself is one picture, under dust.

const TREMBLE := 1.7           ## seconds from the full bar to the boss, at least
const RING := 2                ## cells of rock that close round the stage
const BUDGET := 1500           ## microseconds of building in one picture
const WALLS_A_STEP := 40

var room: Room
var told: Array = []           ## the head has chosen: [stage, where he climbs out] (RiftNet)
var rect: Rect2i               ## the stage, in cells
var rise_at: Vector2           ## where the boss climbs out
var _was: PackedByteArray      ## the floor as it was
var _job: Dictionary = {}      ## {task, got: [map, rock by piece, terrain]}
var _steps: Array[Callable] = []
var _made: Dictionary = {}     ## {root, rock: {piece: body}, terrain, map}: ready to take the place of what is there
var _edge: StaticBody2D        ## he cannot leave the stage while the ground trembles
var _t: float = 0.0
var _dust: float = 0.0
var _up: bool = false          ## the boss is there
var _open: bool = false        ## he is dead: the rock may fall
var _done: bool = false

func _init(r: Room) -> void:
	room = r

func _ready() -> void:
	var map := room.map
	_was = map.grid.duplicate()
	rect = map.stage_for(map.cell_of(room.player.global_position), room.things.map(func(t: Dictionary) -> Vector2i: return map.cell_of(t.pos as Vector2)))
	if told.size() == 2: rect = told[0]
	map.arena = rect      # the camera goes there now; the ground follows
	var r := map.world_rect(rect)
	rise_at = _place(r, room.player.global_position) if told.size() != 2 else told[1]
	_edge = StaticBody2D.new()
	_edge.collision_layer = Room.WALL_LAYER
	_edge.collision_mask = 0
	for q in [Rect2(r.position.x - 60, r.position.y - 60, r.size.x + 120, 60), Rect2(r.position.x - 60, r.end.y, r.size.x + 120, 60), Rect2(r.position.x - 60, r.position.y, 60, r.size.y), Rect2(r.end.x, r.position.y, 60, r.size.y)]:
		var c := CollisionShape2D.new()
		var s := RectangleShape2D.new()
		s.size = q.size
		c.shape = s
		c.position = q.get_center()
		_edge.add_child(c)
	room.add_child(_edge)
	_reckon(true)
	_omen()

func _exit_tree() -> void:
	if _job.has("task"): WorkerThreadPool.wait_for_task_completion(_job.task as int)
	_job = {}
	if _made.has("root") and is_instance_valid(_made.root) and not (_made.root as Node).is_inside_tree(): (_made.root as Node).free()

## Where he climbs out: near, but not on him, and rather towards the middle.
static func _place(r: Rect2, hero: Vector2) -> Vector2:
	var best := r.get_center()
	var least := INF
	for x in 7:
		for y in 4:
			var p := r.position + Vector2(r.size.x * (x + 1.5) / 9.0, r.size.y * (y + 1.5) / 6.0)
			var d := p.distance_to(hero)
			var bad := absf(d - 340.0) + (900.0 if d < 260.0 else 0.0) + p.distance_to(r.get_center()) * 0.4
			if bad < least:
				least = bad
				best = p
	return best

# --- the ground ----------------------------------------------------------------------------------------------------
## The floor with the stage in it, closed round or open; its walls and its look, on another core.
func _reckon(closed: bool) -> void:
	var m := room.map.copy()
	m.grid = _was.duplicate()
	m.carve(rect, RING if closed else 0)
	var fd := room.fd
	var job := {}
	job["task"] = WorkerThreadPool.add_task(func() -> void: job["got"] = Room.laid(m, fd), false, "the ground breaks open")
	_job = job

## What came of that, as many small parts.
func _plan(got: Array) -> void:
	var t: Terrain = got[2]
	var root := Node3D.new()
	root.name = "Terrain"
	root.visible = false
	var rock := {}
	_made = {"map": got[0], "terrain": t, "root": root, "rock": rock}
	_steps.append(func() -> void: room.stage.add_child(root))
	_steps.append_array(t.steps(root))
	var near := rect.grow(RING + 2)
	for piece: Vector2i in room.rock.keys() + (got[1] as Dictionary).keys().filter(func(k: Vector2i) -> bool: return not room.rock.has(k)):
		if not near.intersects(Rect2i(piece * RiftMap.PIECE, Vector2i.ONE * RiftMap.PIECE)): continue
		var walls: Array = (got[1] as Dictionary).get(piece, [])
		_steps.append(func() -> void:
			var b := StaticBody2D.new()
			b.collision_layer = 0      # there, but nobody feels it yet
			b.collision_mask = 0
			rock[piece] = b
			room.add_child(b))
		for i in range(0, walls.size(), WALLS_A_STEP): _steps.append(func() -> void: Room.wall_up(rock[piece] as StaticBody2D, walls.slice(i, i + WALLS_A_STEP)))

func _process(delta: float) -> void:
	_t += delta
	var bare := DisplayServer.get_name() == "headless"      # nobody looks: all at once
	if _job.has("task") and (WorkerThreadPool.is_task_completed(_job.task as int) or bare):
		WorkerThreadPool.wait_for_task_completion(_job.task as int)
		var got: Array = _job.got
		_job = {}
		_plan(got)
	var from := Time.get_ticks_usec()
	while not _steps.is_empty() and (bare or Time.get_ticks_usec() - from < BUDGET): (_steps.pop_front() as Callable).call()
	var ready := _job.is_empty() and _steps.is_empty() and not _made.is_empty()
	if not _up:
		_tremble(delta)
		if ready and _t >= TREMBLE: _burst()
	elif _open and ready:
		_fall()
	elif _done and _steps.is_empty():
		queue_free()

## The new ground is there from this picture on; the old one goes in small parts.
func _swap() -> void:
	var st := room.stage
	room.map.grid = (_made.map as RiftMap).grid
	for piece in _made.rock:
		var old: StaticBody2D = room.rock.get(piece)
		(_made.rock[piece] as StaticBody2D).collision_layer = Room.WALL_LAYER
		room.rock[piece] = _made.rock[piece]
		if old != null:
			old.collision_layer = 0
			_steps.append(old.queue_free)
	var was := st.reground(_made.root as Node3D, _made.terrain as Terrain, room.fd.get("floor_bright", 0.95) as float)
	var kids := was.get_children()
	for i in range(0, kids.size(), 12): _steps.append(func() -> void: for k in kids.slice(i, i + 12): (k as Node).free())
	_steps.append(was.queue_free)
	_made = {}

## The rock bursts, and he climbs out.
func _burst() -> void:
	var before := room.map.grid
	_swap()
	_up = true
	_edge.queue_free()
	var r := room.map.world_rect(rect)
	room.make_way(r, r.grow(RING * RiftMap.CELL))
	_shatter(before)
	room.gather(r)
	var hero := room.player
	var off := hero.global_position - rise_at
	if off.length() < 170.0: hero.drag((off.normalized() if off != Vector2.ZERO else Vector2.DOWN) * (180.0 - off.length()))
	room.rise_at = rise_at
	room._boss_wakes()
	_reckon(false)

## The boss is dead.
func fall() -> void:
	_open = true
	if DisplayServer.get_name() == "headless": _process(0.0)

func _fall() -> void:
	var before := room.map.grid
	_swap()
	_open = false
	_done = true
	_shatter(before)
	room._look_around()

# --- what is seen of it ----------------------------------------------------------------------------------------------
const EARTH := Color(0.32, 0.28, 0.25)
## A sign on the floor where he will climb out, and the line round the stage.
func _omen() -> void:
	var c: Color = (BossesData.get_def(room.def.boss as String).get("color", room.fd.accent) as Color)
	room.sign_at(rise_at, c)
	var sp := Fx.solid(room)
	if sp == null: return
	var r := room.map.world_rect(rect)
	sp.glyph(rise_at, 230.0, c, TREMBLE + 0.8)
	sp.cracks(rise_at, 300.0, c, TREMBLE + 0.8)
	var at := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4: sp.beam(at[i], 5.0, at[(i + 1) % 4], 5.0, 7.0, c.darkened(0.3), TREMBLE + 0.6)

func _tremble(delta: float) -> void:
	_dust -= delta
	if _dust > 0.0: return
	_dust = 0.16
	Fx.shake(room, 2.5 + 5.0 * minf(_t / TREMBLE, 1.0), 0.2)
	var sp := Fx.solid(room)
	if sp == null: return
	var r := room.map.world_rect(rect)
	for i in 3:
		var p := r.position + Vector2(randf(), randf()) * r.size
		if room.map.solid_at(p): sp.rubble(p, 2, 70.0, 7.0, EARTH)      # it comes loose
		else: sp.smoke(p, 8.0, 2, 60.0, Color(EARTH, 0.35), 0.9)
	sp.sparks(rise_at, 6.0, 6, 150.0, (room.fd.accent as Color), Vector2.ZERO, 0.6)

## Dust and stones where the ground is another than it was, place after place: all of it in one picture held the game up for 18 ms.
func _shatter(before: PackedByteArray) -> void:
	Sfx.play("aoe_blast")
	Fx.shake(room, 15.0, 0.6)
	var sp := Fx.solid(room)
	if sp == null: return
	var map := room.map
	var cells: Array[Vector2i] = []
	for y in range(rect.position.y - RING, rect.end.y + RING):
		for x in range(rect.position.x - RING, rect.end.x + RING):
			var c := Vector2i(x, y)
			if map.inside(c) and before[map._i(c)] != map.at(c): cells.append(c)
	cells.shuffle()
	var dust: Array[Callable] = []
	for i in mini(cells.size(), 22):
		var p := map.pos_of(cells[i])
		dust.append(sp.smoke.bind(p, 16.0, 5, 95.0, Color(EARTH.lightened(0.15), 0.6), 1.3))
		if i % 2 == 0: dust.append(sp.rubble.bind(p, 4, 120.0, 11.0, EARTH))
	_steps = dust + _steps
	room.stage.spark(rise_at, Color(1.0, 0.85, 0.65), 900.0, 5.0, 0.5)
