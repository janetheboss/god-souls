class_name RiftMap
extends RefCounted
## One rift floor as plain data: a grid of cells (1 = floor, 0 = rock), generated from a seed. The start lies at one end and
## a great hall behind a narrow door at the other. Everything else reads this grid: collision, drawing, spawning, pathing.
## Where a boss is called up the ground is opened for him (stage_for, carve; Upheaval): from then on `arena` is that place.
## layout: "cave" (winding tunnels), "dungeon" (halls and corridors), "open" (country broken by ridges with one pass each), "city" (streets between blocks, some barred, squares where they meet), "isles" (islands
## joined by bridges), "warren" (a knot of tunnels), "stacks" (great halls full of shelves); and two that are open from end to end, where the great hall is only a
## place like any other: "plain" and "court" (made by hands). Each place is now one of these, now its own (kind_for); every rift has both (RunController.make_plan).

const CELL := 60.0
const ARENA := Vector2i(20, 11)          ## cells: 1200 x 660, the size every boss pattern is tuned for
const SIZE: Dictionary = {"cave": Vector2i(112, 46), "dungeon": Vector2i(116, 48), "open": Vector2i(104, 50), "plain": Vector2i(86, 56), "court": Vector2i(86, 54), "city": Vector2i(116, 50),
	"isles": Vector2i(120, 54), "warren": Vector2i(112, 50), "stacks": Vector2i(122, 54)}
const BUILT: Array[String] = ["dungeon", "city", "stacks", "court"]   ## made by hands: walls run straight
const LONG := 95                         ## steps to the arena at least
const FAR := 60                          ## and in the open
const WIDE: Dictionary = {"cave": "plain", "open": "plain", "isles": "plain", "warren": "plain", "dungeon": "court", "city": "court", "stacks": "court"}
const PIECE := 16                        ## cells: walls are kept in pieces of this size, so that a few can be changed

var layout: String
var w: int
var h: int
var grid := PackedByteArray()
var start := Vector2i.ZERO
var arena := Rect2i()                    ## the hall's floor cells; where a boss has come up, his stage's
var door := Rect2i()                     ## the passage into the hall
var rows: int                            ## so many of its rows are the place itself; what is below them is hidden (hide_room)
var secret := Rect2i()                   ## a room nobody can walk to (hide_room), and the cell before the wall it lies behind
var crack := Vector2i(-1, -1)
var cracks: Array[Vector2i] = []         ## and where else it could be (Surprises keeps it away from all else)
var dist := PackedInt32Array()           ## steps from the start (-1 = rock), through the door

## What a place is this time: its own kind, or open. The seed says, so it is the same on every machine.
static func kind_for(own: String, seed_val: int) -> String:
	return WIDE.get(own, own) if hash([seed_val, "wide"]) % 100 < 50 else own

func open() -> bool: return layout in ["plain", "court"]

## Cells between packs: in the open they see him from all sides, so they stand farther apart.
func apart() -> float: return 8.0 if open() else RiftData.PACK_GAP

static func generate(kind: String, seed_val: int) -> RiftMap:
	var m := RiftMap.new()
	m.layout = kind
	var s: Vector2i = SIZE[kind]
	m.w = s.x
	m.h = s.y
	m.rows = m.h
	for attempt in 20:   # a layout that fails its own check is thrown away, never handed to the player
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed_val, attempt])
		m._build(rng)
		if m.valid():
			return m
	push_error("RiftMap: no valid %s for seed %d" % [kind, seed_val])
	return m

## A map drawn by hand: a row of text for a row of cells, "." is floor. from: where one comes in.
static func drawn(plan: Array[String], kind: String, from: Vector2) -> RiftMap:
	var m := RiftMap.new()
	m.layout = kind
	m.w = plan[0].length()
	m.h = plan.size()
	m.rows = m.h
	m.grid.resize(m.w * m.h)
	for y in m.h: for x in m.w: m.grid[y * m.w + x] = int(plan[y][x] == ".")
	m.start = m.cell_of(from)
	m.arena = Rect2i(m.start, Vector2i.ONE)
	m.dist = m.flow_from(m.start, 1 << 30)
	return m

## p, or the nearest floor to it; else otherwise.
func floor_near(p: Vector2, otherwise: Vector2) -> Vector2:
	if not solid_at(p): return p
	var c := cell_of(p)
	for r in range(1, 8):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if at(c + Vector2i(x, y)) == 1 and not (secret.has_point(c + Vector2i(x, y)) and not secret.has_point(c)): return pos_of(c + Vector2i(x, y))
	return otherwise

func valid() -> bool:
	return at(start) == 1 and dist[_i(door.position)] > w / 2 and dist[_i(arena.get_center())] >= (FAR if open() else LONG) and grid.count(1) > w * h / 6

func _i(c: Vector2i) -> int:
	return c.y * w + c.x

func copy() -> RiftMap:
	var m := RiftMap.new()
	for k in ["layout", "w", "h", "start", "arena", "door", "rows", "secret", "crack", "cracks"]: m.set(k, get(k))
	m.grid = grid.duplicate()
	m.dist = dist.duplicate()
	return m

## A room of 5 x 3 cells in rock that is laid on below the map, so far down that nobody ever sees it from above; dist stays -1 there, so nothing is put into it and no way
## leads there. One comes in through a crack in a wall somewhere on the floor.
const BELOW := 20                        ## rows
func hide_room(sd: int) -> void:
	var walls: Array[Vector2i] = []
	for y in range(4, h - 3):
		for x in range(3, w - 3):
			var c := Vector2i(x, y)
			if at(c) == 1 and dist[_i(c)] >= 20 and not arena.grow(3).has_point(c) and [Vector2i(0, -1), Vector2i(0, -2), Vector2i(-1, -1), Vector2i(1, -1)].all(func(o: Vector2i) -> bool: return at(c + o) == 0) \
				and [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)].all(func(o: Vector2i) -> bool: return at(c + o) == 1): walls.append(c)
	if walls.is_empty(): return
	var dice := RandomNumberGenerator.new()
	dice.seed = sd + 311
	for i in 12: cracks.append(walls[dice.randi() % walls.size()])
	crack = cracks[0]
	rows = h
	h += BELOW
	grid.resize(w * h)
	var from := dist.size()
	dist.resize(w * h)
	for i in range(from, dist.size()): dist[i] = -1
	secret = Rect2i(Vector2i(clampi(crack.x, 14, w - 15) - 2, h - 9), Vector2i(5, 3))
	for y in range(secret.position.y, secret.end.y): for x in range(secret.position.x, secret.end.x): grid[y * w + x] = 1

## The stage a boss gets when he is called up by one who stands in c: of all places of that size that hold him, a little way in from their edge where that can be,
## the one with the most floor already. things: cells of what should not end up inside the rock around it.
func stage_for(c: Vector2i, things: Array = []) -> Rect2i:
	var sum := PackedInt32Array()      # floor above and to the left of every corner
	var row := w + 1
	sum.resize(row * (h + 1))
	for y in h:
		var line := 0
		for x in w:
			line += grid[y * w + x]
			sum[(y + 1) * row + x + 1] = sum[y * row + x + 1] + line
	var best := Rect2i(Vector2i(clampi(c.x - ARENA.x / 2, 2, w - 2 - ARENA.x), clampi(c.y - ARENA.y / 2, 3, h - 2 - ARENA.y)), ARENA)
	var most := -INF
	for y in range(maxi(c.y - ARENA.y + 1, 3), mini(c.y, h - 2 - ARENA.y) + 1):
		for x in range(maxi(c.x - ARENA.x + 1, 2), mini(c.x, w - 2 - ARENA.x) + 1):
			var r := Rect2i(Vector2i(x, y), ARENA)
			var open := sum[r.end.y * row + r.end.x] - sum[y * row + r.end.x] - sum[r.end.y * row + x] + sum[y * row + x]
			var inner := r.grow(-3)
			var worth := open - (0.0 if inner.has_point(c) else 60.0) - Vector2(r.get_center() - c).length() * 1.5
			for t: Vector2i in things: if not r.has_point(t) and r.grow(3).has_point(t): worth -= 40.0
			if worth > most:
				most = worth
				best = r
	return best

## All of r becomes floor, and `ring` cells round it rock.
func carve(r: Rect2i, ring: int) -> void:
	var all := r.grow(ring)
	for y in range(maxi(all.position.y, 0), mini(all.end.y, h)):
		for x in range(maxi(all.position.x, 0), mini(all.end.x, w)):
			grid[y * w + x] = 1 if r.has_point(Vector2i(x, y)) else 0
	arena = r

func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h

func at(c: Vector2i) -> int:
	return grid[c.y * w + c.x] if inside(c) else 0

func _put(c: Vector2i, v: int = 1) -> void:
	if c.x > 1 and c.y > 2 and c.x < w - 2 and c.y < h - 2:
		grid[c.y * w + c.x] = v

func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))

func pos_of(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * CELL

## Rock at a point, corners cut exactly as they are drawn and collide (the grid read bilinearly).
func solid_at(p: Vector2) -> bool:
	var q := p / CELL - Vector2(0.5, 0.5)
	var c := Vector2i(floori(q.x), floori(q.y))
	var f := q - Vector2(c)
	return lerpf(lerpf(at(c), at(c + Vector2i(1, 0)), f.x), lerpf(at(c + Vector2i(0, 1)), at(c + Vector2i(1, 1)), f.x), f.y) < 0.5

func world_rect(r: Rect2i) -> Rect2:
	return Rect2(Vector2(r.position) * CELL, Vector2(r.size) * CELL)

# --- building ------------------------------------------------------------------------------------------------------
func _build(rng: RandomNumberGenerator) -> void:
	grid = PackedByteArray()
	grid.resize(w * h)
	arena = Rect2i(Vector2i(w - ARENA.x - 4, rng.randi_range(6, h - ARENA.y - 5)), ARENA)
	var last := Vector2i(arena.position.x - 8, arena.position.y + ARENA.y / 2)
	start = Vector2i(6, rng.randi_range(8, h - 9))
	match layout:
		"cave": _cave(rng, last)
		"dungeon": _dungeon(rng, last)
		"city": _city(rng, last)
		"isles": _isles(rng, last)
		"warren": _warren(rng, last)
		"stacks": _stacks(rng, last)
		"open": _open(rng, last)
		"court": _court(rng, last)
		_: _plain(rng, last)
	_blob(start, 3)
	# the arena: walled off all round but for its door; in the open only level ground
	var ring := arena.grow(0 if open() else 3)
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			_put(Vector2i(x, y), 1 if arena.has_point(Vector2i(x, y)) else 0)
	door = Rect2i(Vector2i(arena.position.x - 3, last.y - 1), Vector2i(3, 3))
	_line(last, Vector2i(arena.position.x + 1, last.y), 1)
	_blob(last, 2)
	dist = flow_from(start, 1 << 30)
	for i in grid.size():   # pockets nobody can reach become rock
		if grid[i] == 1 and dist[i] < 0:
			grid[i] = 0
	if rng.randf() < 0.5:
		_mirror()

func _mirror() -> void:
	var g := grid.duplicate()
	for y in h:
		for x in w:
			grid[y * w + x] = g[y * w + w - 1 - x]
	start.x = w - 1 - start.x
	arena.position.x = w - arena.end.x
	door.position.x = w - door.end.x
	dist = flow_from(start, 1 << 30)

func _blob(c: Vector2i, r: int, v: int = 1) -> void:
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			if x * x + y * y <= r * r + 1:
				_put(c + Vector2i(x, y), v)

func _line(a: Vector2i, b: Vector2i, r: int) -> void:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in n + 1:
		var c := Vector2i(Vector2(a).lerp(Vector2(b), float(i) / maxi(n, 1)).round())
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				_put(c + Vector2i(x, y))

## Waypoints that swing up and down on the way across, so the walk is far longer than the map is wide.
func _route(rng: RandomNumberGenerator, last: Vector2i, step: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = [start]
	var high := rng.randf() < 0.5
	var x := start.x + step
	while x < last.x - step / 2:
		out.append(Vector2i(x + rng.randi_range(-2, 2), rng.randi_range(6, h / 3) if high else rng.randi_range(h * 2 / 3, h - 8)))
		high = not high
		x += step
	out.append(last)
	return out

func _cave(rng: RandomNumberGenerator, last: Vector2i) -> void:
	var way := _route(rng, last, 13)
	for k in way.size() - 1:
		var c := Vector2(way[k])
		var goal := Vector2(way[k + 1])
		var guard := 0
		while c.distance_to(goal) > 1.5 and guard < 200:   # a drunken walk towards the next waypoint, wide then narrow
			guard += 1
			c += (goal - c).normalized().rotated(rng.randf_range(-0.9, 0.9))
			_blob(Vector2i(c.round()), 2 if rng.randf() < 0.55 else 3)
		_blob(way[k + 1], rng.randi_range(4, 6))           # a chamber at each turn
		if rng.randf() < 0.75 and k > 0:                       # and a dead end worth looking into
			var side := way[k] + Vector2i(rng.randi_range(-4, 4), (-1 if way[k].y > h / 2 else 1) * rng.randi_range(9, 14))
			_line(way[k], side, 1)
			_blob(side, rng.randi_range(3, 5))
	for pass_i in 2:   # smooth: a cell follows the majority of its neighbours
		var g := grid.duplicate()
		for y in range(3, h - 2):
			for x in range(2, w - 2):
				var n := 0
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						n += g[(y + dy) * w + x + dx]
				grid[y * w + x] = 1 if n >= 5 else 0

func _dungeon(rng: RandomNumberGenerator, last: Vector2i) -> void:
	var way := _route(rng, last, 15)
	for k in way.size():
		var c := way[k]
		if k > 0 and k < way.size() - 1:
			_hall(c, Vector2i(rng.randi_range(5, 7), rng.randi_range(4, 6)), rng)
		elif k == 0:
			_hall(c, Vector2i(4, 4), null)
		if k < way.size() - 1:   # an elbow corridor, three cells wide
			var turn := Vector2i(way[k + 1].x, c.y) if rng.randf() < 0.5 else Vector2i(c.x, way[k + 1].y)
			_line(c, turn, 1)
			_line(turn, way[k + 1], 1)
		if k > 0 and k < way.size() - 1:   # side chamber on the far side of the hall
			var side := c + Vector2i(rng.randi_range(-3, 3), (-1 if c.y > h / 2 else 1) * rng.randi_range(13, 17))
			_line(c, side, 1)
			_hall(side, Vector2i(rng.randi_range(3, 5), 3), rng if rng.randf() < 0.4 else null)

## A rectangular hall of half size r, with pillars when an rng is given.
func _hall(c: Vector2i, r: Vector2i, rng: RandomNumberGenerator) -> void:
	for y in range(-r.y, r.y + 1):
		for x in range(-r.x, r.x + 1):
			_put(c + Vector2i(x, y))
	if rng != null and rng.randf() < 0.7:
		for sx in [-1, 1]:
			for sy in [-1, 1]:
				_put(c + Vector2i(sx * (r.x - 2), sy * (r.y - 2)), 0)

func _open(rng: RandomNumberGenerator, last: Vector2i) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = rng.randi()
	nz.frequency = 0.075
	nz.fractal_octaves = 2
	for y in range(3, h - 3):
		for x in range(3, w - 3):
			var edge := mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
			if nz.get_noise_2d(x, y * 1.15) < 0.26 - 0.14 * maxf(0.0, 6.0 - edge):
				grid[y * w + x] = 1
	# ridges across the country with one pass each, high then low: he has to go round
	var high := rng.randf() < 0.5
	var x0 := start.x + 14
	while x0 < last.x - 6:
		var gap := rng.randi_range(6, h / 4) if high else rng.randi_range(h * 3 / 4, h - 7)
		for y in range(2, h - 2):
			var wob := roundi(nz.get_noise_1d(y * 3.0 + x0 * 50.0) * 5.0)
			for t in 3:
				if absi(y - gap) > 4:
					_put(Vector2i(x0 + wob + t, y), 0)
				else:
					_put(Vector2i(x0 + wob + t, y), 1)
		high = not high
		x0 += rng.randi_range(17, 21)
	_blob(last, 4)
	var g := grid.duplicate()   # drop lone specks
	for y in range(3, h - 3):
		for x in range(3, w - 3):
			var n := g[(y - 1) * w + x] + g[(y + 1) * w + x] + g[y * w + x - 1] + g[y * w + x + 1]
			if n >= 3 and g[y * w + x] == 0: grid[y * w + x] = 1
			elif n <= 1 and g[y * w + x] == 1: grid[y * w + x] = 0

## Wide country: he goes where he likes. A ragged edge, and groves, rocks or holes strewn over it, each with room to go round.
func _plain(rng: RandomNumberGenerator, _last: Vector2i) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = rng.randi()
	nz.frequency = 0.09
	for y in range(3, h - 2):
		for x in range(2, w - 2):
			var edge := mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
			if edge + nz.get_noise_2d(x, y) * 7.0 > 4.0: _put(Vector2i(x, y))
	for p in _strewn(rng, 11):
		var big := rng.randf() < 0.2
		for i in 5 if big else rng.randi_range(1, 3):
			_blob(p + Vector2i(rng.randi_range(-3, 3), rng.randi_range(-2, 2)) * int(i > 0), rng.randi_range(2, 3) if big else rng.randi_range(1, 2), 0)
	var g := grid.duplicate()   # no lone specks
	for y in range(3, h - 3):
		for x in range(3, w - 3):
			var n := g[(y - 1) * w + x] + g[(y + 1) * w + x] + g[y * w + x - 1] + g[y * w + x + 1]
			if n >= 3 and g[y * w + x] == 0: grid[y * w + x] = 1
			elif n <= 1 and g[y * w + x] == 1: grid[y * w + x] = 0

## The same made by hands: one great court under the sky, bays along its walls, and in it what is left standing: houses, four pillars, corners of walls.
func _court(rng: RandomNumberGenerator, _last: Vector2i) -> void:
	for y in range(4, h - 4):
		for x in range(3, w - 3): _put(Vector2i(x, y))
	for side in 2:
		var x := 4
		while x < w - 12:
			var long := rng.randi_range(5, 10)
			if rng.randf() < 0.55:
				var deep := rng.randi_range(2, 4)
				for dx in long: for dy in deep: _put(Vector2i(x + dx, 4 + dy if side == 0 else h - 5 - dy), 0)
			x += long + rng.randi_range(4, 8)
	for p in _strewn(rng, 13):
		match rng.randi() % 4:
			0, 1:
				var r := Vector2i(rng.randi_range(2, 3), rng.randi_range(1, 2))
				for y in range(-r.y, r.y + 1): for x in range(-r.x, r.x + 1): _put(p + Vector2i(x, y), 0)
			2:
				for sx in [-2, 2]: for sy in [-2, 2]: _put(p + Vector2i(sx, sy), 0)
			3:
				var out := Vector2i(1 if rng.randf() < 0.5 else -1, 1 if rng.randf() < 0.5 else -1)
				for i in 6: for t in 2:
					_put(p + Vector2i(i * out.x, t * out.y), 0)
					if i < 4: _put(p + Vector2i(t * out.x, i * out.y), 0)

## Places for what stands about in the open: about every `far` cells, some left out, none where one comes in or where the way down is.
func _strewn(rng: RandomNumberGenerator, far: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(8, h - 6, far):
		for x in range(10, w - 6, far):
			var p := Vector2i(x + rng.randi_range(-3, 3), y + rng.randi_range(-2, 2))
			if rng.randf() < 0.8 and Vector2(p - start).length() > 9.0 and not arena.grow(5).has_point(p): out.append(p)
	return out

## Places on a loose lattice of nx by ny between the start and the arena, tied into one winding way: [places, ties as [from, to]].
## A walk that turns back only when it is stuck makes long ways and dead ends; `loops` of the other ties are opened besides.
func _web(rng: RandomNumberGenerator, last: Vector2i, nx: int, ny: int, wob: Vector2i, loops: float) -> Array:
	var at: Array[Vector2i] = []
	for y in ny:
		for x in nx:
			at.append(Vector2i(roundi(lerpf(start.x + 2, last.x - 1, float(x) / (nx - 1))), roundi(lerpf(7, h - 8, float(y) / (ny - 1)))) + Vector2i(rng.randi_range(-wob.x, wob.x), rng.randi_range(-wob.y, wob.y)))
	var near := func(p: Vector2i) -> int:
		var best := 0
		for i in at.size():
			if (at[i] - p).length_squared() < (at[best] - p).length_squared(): best = i
		return best
	var first: int = near.call(start)
	at[first] = start
	at[near.call(last) as int] = last
	var seen := {first: true}
	var path: Array[int] = [first]
	var ties: Array = []
	while not path.is_empty():
		var i: int = path[-1]
		var open: Array[int] = []
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var c := Vector2i(i % nx, i / nx) + o
			if c.x >= 0 and c.y >= 0 and c.x < nx and c.y < ny:
				var j := c.y * nx + c.x
				if not seen.has(j): open.append(j)
				elif j > i and rng.randf() < loops: ties.append([i, j])
		if open.is_empty():
			path.pop_back()
			continue
		var to: int = open[rng.randi() % open.size()]
		seen[to] = true
		ties.append([i, to])
		path.append(to)
	return [at, ties]

func _city(rng: RandomNumberGenerator, last: Vector2i) -> void:
	var net := _web(rng, last, 8, 4, Vector2i(1, 1), 0.1)
	for t in net[1]:
		var a: Vector2i = net[0][t[0]]
		var b: Vector2i = net[0][t[1]]
		var turn := Vector2i(b.x, a.y)
		_line(a, turn, 1)
		_line(turn, b, 1)
	for p: Vector2i in net[0]:
		if rng.randf() < 0.4:
			_hall(p, Vector2i(rng.randi_range(3, 4), 3), null)      # a square
			if rng.randf() < 0.6: _put(p, 0)                        # with something standing in the middle of it
		elif rng.randf() < 0.5:                                     # or a yard behind the houses
			_hall(p + Vector2i(rng.randi_range(-3, 3), rng.randi_range(-2, 2)), Vector2i(2, 2), null)

func _isles(rng: RandomNumberGenerator, last: Vector2i) -> void:
	var net := _web(rng, last, 6, 4, Vector2i(2, 1), 0.12)
	for t in net[1]: _line(net[0][t[0]], net[0][t[1]], 1)
	for p: Vector2i in net[0]:
		var r := rng.randi_range(3, 5)
		_blob(p, r)
		_blob(p + Vector2i(rng.randi_range(-3, 3), rng.randi_range(-2, 2)), maxi(r - 1, 3))

func _warren(rng: RandomNumberGenerator, last: Vector2i) -> void:
	var net := _web(rng, last, 7, 4, Vector2i(2, 1), 0.18)
	for t in net[1]:
		var c := Vector2(net[0][t[0]] as Vector2i)
		var goal := Vector2(net[0][t[1]] as Vector2i)
		var guard := 0
		while c.distance_to(goal) > 1.5 and guard < 80:
			guard += 1
			c += (goal - c).normalized().rotated(rng.randf_range(-0.8, 0.8))
			_blob(Vector2i(c.round()), 1 if rng.randf() < 0.6 else 2)
	for p: Vector2i in net[0]: _blob(p, rng.randi_range(2, 5))

func _stacks(rng: RandomNumberGenerator, last: Vector2i) -> void:
	var net := _web(rng, last, 4, 3, Vector2i(1, 1), 0.0)
	for t in net[1]:
		var a: Vector2i = net[0][t[0]]
		var b: Vector2i = net[0][t[1]]
		_line(a, Vector2i(b.x, a.y), 1)
		_line(Vector2i(b.x, a.y), b, 1)
	for p: Vector2i in net[0]:
		if p == last: continue
		var r := Vector2i(rng.randi_range(6, 8), 6)
		_hall(p, r, null)
		for y in [-4, 2]:                       # two rows of shelves, a passage through each somewhere
			var gap := rng.randi_range(-r.x + 3, r.x - 5)
			for x in range(-r.x + 3, r.x - 2):
				if x < gap or x > gap + 2:
					_put(p + Vector2i(x, y), 0)
					_put(p + Vector2i(x, y + 1), 0)

# --- reading -------------------------------------------------------------------------------------------------------
## Steps to every cell from `from`, up to `reach` (breadth first; -1 = rock or too far). blocked: cells shut for now (the seal).
func flow_from(from: Vector2i, reach: int, blocked: Rect2i = Rect2i(), until: Vector2i = Vector2i(-1, -1), also: Array = []) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(w * h)
	out.fill(-1)
	if at(from) == 0:
		return out
	var q := PackedInt32Array([_i(from)])
	var stop := _i(until) if until.x >= 0 else -1   # nothing past this cell is asked for
	out[q[0]] = 0
	for c: Vector2i in also:      # steps to the nearest of several
		if at(c) == 1 and out[_i(c)] < 0:
			out[_i(c)] = 0
			q.append(_i(c))
	var k := 0
	while k < q.size():
		var i := q[k]
		k += 1
		var d := out[i] + 1
		if d > reach or i == stop:
			break
		for o in [1, -1, w, -w]:   # the border is always rock, so no index leaves the grid
			var j: int = i + o
			if grid[j] == 1 and out[j] < 0 and not (blocked.has_area() and blocked.has_point(Vector2i(j % w, j / w))):
				out[j] = d
				q.append(j)
	return out

## True when nothing but floor lies between two points.
func clear_line(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 20.0)
	for i in n + 1:
		if solid_at(a.lerp(b, float(i) / maxi(n, 1))):
			return false
	return true

## Spread-out places for packs: floor cells at least `gap` cells apart, away from the start, in walking order.
func spots(rng: RandomNumberGenerator, gap: float, limit: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in h:
		for x in w:
			var c := Vector2i(x, y)
			if grid[y * w + x] == 1 and dist[y * w + x] >= 13 and _roomy(c):
				cells.append(c)
	for i in range(cells.size() - 1, 0, -1):   # shuffled with our own generator
		var j := rng.randi_range(0, i)
		var t := cells[i]
		cells[i] = cells[j]
		cells[j] = t
	var out: Array[Vector2i] = []
	for c in cells:
		if out.size() >= limit:
			break
		if out.all(func(o: Vector2i) -> bool: return Vector2(o - c).length() >= gap):
			out.append(c)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return dist[_i(a)] < dist[_i(b)])
	return out

func _roomy(c: Vector2i) -> bool:
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if at(c + Vector2i(dx, dy)) == 0:
				return false
	return true

## Convex rock outlines along every edge of the floor, cutting corners at 45 degrees exactly like the drawn walls: {piece of the map: [outline]}.
func wall_polygons() -> Dictionary:
	var out := {}
	for y in h - 1:
		for x in w - 1:
			var c := [grid[y * w + x], grid[y * w + x + 1], grid[(y + 1) * w + x + 1], grid[(y + 1) * w + x]]
			var n: int = c[0] + c[1] + c[2] + c[3]
			if n == 4 or (n == 0 and not _near_floor(x, y)):
				continue
			var p := [pos_of(Vector2i(x, y)), pos_of(Vector2i(x + 1, y)), pos_of(Vector2i(x + 1, y + 1)), pos_of(Vector2i(x, y + 1))]
			var poly := PackedVector2Array()
			for k in 4:
				if c[k] == 0:
					poly.append(p[k])
				if c[k] != c[(k + 1) % 4]:
					poly.append(((p[k] as Vector2) + (p[(k + 1) % 4] as Vector2)) * 0.5)
			var piece := Vector2i(x / PIECE, y / PIECE)
			if not out.has(piece): out[piece] = []
			(out[piece] as Array).append(poly)
	return out

func _near_floor(x: int, y: int) -> bool:
	for dy in range(-1, 3):
		for dx in range(-1, 3):
			if at(Vector2i(x + dx, y + dy)) == 1:
				return true
	return false

## The grid as a picture (white = floor), for the ground shader and the minimap.
func image() -> Image:
	var im := Image.create(w, h, false, Image.FORMAT_L8)
	for y in h:
		for x in w:
			im.set_pixel(x, y, Color.WHITE if grid[y * w + x] == 1 else Color.BLACK)
	return im
