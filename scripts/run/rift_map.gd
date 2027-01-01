class_name RiftMap
extends RefCounted
## One rift floor as plain data: a grid of cells (1 = floor, 0 = rock), generated from a seed. The start lies at one end and
## a great hall behind a narrow door at the other. Everything else reads this grid: collision, drawing, spawning, pathing.
## Where a boss is called up the ground is opened for him (stage_for, carve; Upheaval): from then on `arena` is that place.
## layout: "cave" (winding tunnels), "dungeon" (halls and corridors), "open" (country broken by ridges with one pass each), "city" (streets between blocks, some barred, squares where they meet), "isles" (islands
## joined by bridges), "warren" (a knot of tunnels), "stacks" (great halls full of shelves); and two that are open from end to end, where the great hall is only a
## place like any other: "plain" and "court" (made by hands). Six more with the open form each has of its own: "strand" (beaches between cliffs and sea) and "bay", "mire" (islets joined by plank walks) and "fen",
## "caldera" (arcs of lava with a rock bridge each) and "crater", "trench" (dug ways between shell holes) and "field", "steps" (terraces and stairs) and "terraces", "wheel" (rings and spokes) and "dial". Each place is now one of these, now its own (kind_for); every rift has both (RunController.make_plan).

const CELL := 60.0
const ARENA := Vector2i(20, 11)          ## cells: 1200 x 660, the size every boss pattern is tuned for
const SIZE: Dictionary = {"cave": Vector2i(112, 46), "dungeon": Vector2i(116, 48), "open": Vector2i(104, 50), "plain": Vector2i(86, 56), "court": Vector2i(86, 54), "city": Vector2i(116, 50),
	"isles": Vector2i(120, 54), "warren": Vector2i(112, 50), "stacks": Vector2i(122, 54), "strand": Vector2i(118, 50), "bay": Vector2i(90, 50), "mire": Vector2i(118, 54), "fen": Vector2i(88, 56), "caldera": Vector2i(114, 54), "crater": Vector2i(88, 56),
	"trench": Vector2i(106, 42), "field": Vector2i(88, 56), "steps": Vector2i(94, 46), "terraces": Vector2i(88, 56), "wheel": Vector2i(106, 50), "dial": Vector2i(90, 58)}
const OPEN: Array[String] = ["plain", "court", "bay", "fen", "crater", "field", "terraces", "dial"]
const BUILT: Array[String] = ["dungeon", "city", "stacks", "court", "steps", "terraces", "wheel", "dial"]   ## made by hands: walls run straight
const LONG := 95                         ## steps to the arena at least
const SHORT := 80                        ## on the terraces, where every wall costs a detour
const FAR := 60                          ## and in the open
const WIDE: Dictionary = {"cave": "plain", "open": "plain", "isles": "plain", "warren": "plain", "dungeon": "court", "city": "court", "stacks": "court",
	"strand": "bay", "mire": "fen", "caldera": "crater", "trench": "field", "steps": "terraces", "wheel": "dial"}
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
var wood: Dictionary = {}                ## cell -> does one walk along x there: boards, with nothing but water under them (Terrain)
var stairs: Array = []                   ## [Rect2i]: flights between two terraces
var dist := PackedInt32Array()           ## steps from the start (-1 = rock), through the door

## What a place is this time: its own kind, or open. The seed says, so it is the same on every machine.
static func kind_for(own: String, seed_val: int) -> String:
	return WIDE.get(own, own) if hash([seed_val, "wide"]) % 100 < 50 else own

func open() -> bool: return layout in OPEN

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
	return at(start) == 1 and dist[_i(door.position)] > w / 2 and dist[_i(arena.get_center())] >= (FAR if open() else (SHORT if layout == "steps" else LONG)) and grid.count(1) > w * h / 6

func _i(c: Vector2i) -> int:
	return c.y * w + c.x

## Blocks of rock that stand alone in the open, small enough to be a thing of their own (Terrain sets a monument on each): [{box, cells}]. marked: cell -> which of them.
var marked: Dictionary = {}
var _marks: Array = []
var _looked := false
func marks() -> Array:
	if _looked or arena.size.x <= 1: return _marks
	_looked = true
	var seen := {}
	for y in range(2, rows - 2):
		for x in range(2, w - 2):
			var c := Vector2i(x, y)
			if at(c) == 1 or seen.has(c): continue
			var cells: Array[Vector2i] = [c]
			seen[c] = true
			var box := Rect2i(c, Vector2i.ONE)
			var k := 0
			while k < cells.size():
				box = box.merge(Rect2i(cells[k], Vector2i.ONE))
				for o: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
					var q := cells[k] + o
					if inside(q) and at(q) == 0 and not seen.has(q):
						seen[q] = true
						cells.append(q)
				k += 1
			if box.size.x < 2 or box.size.y < 2 or box.size.x > 8 or box.size.y > 5 or not Rect2i(2, 2, w - 4, rows - 4).encloses(box): continue
			for q in cells: marked[q] = _marks.size()
			_marks.append({"box": box, "cells": cells})
	return _marks

func copy() -> RiftMap:
	var m := RiftMap.new()
	for k in ["layout", "w", "h", "start", "arena", "door", "rows", "secret", "crack", "cracks"]: m.set(k, get(k))
	m.grid = grid.duplicate()
	m.wood = wood.duplicate()
	m.stairs = stairs.duplicate()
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
	for c: Vector2i in wood.keys(): if all.has_point(c): wood.erase(c)
	stairs = stairs.filter(func(s: Rect2i) -> bool: return not s.intersects(all))
	marked = {}
	_marks = []
	_looked = false

## Water, not rock: the floor nearest to it lies north of it ("strand" and "bay": the cliffs stand inland, the sea lies before us).
func sea() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(w * h)
	for x in w:
		var up := 99
		for y in h:
			up = 0 if grid[y * w + x] == 1 else up + 1
			out[y * w + x] = mini(up, 99)
		var low := 99
		for y in range(h - 1, -1, -1):
			var i := y * w + x
			low = 0 if grid[i] == 1 else low + 1
			out[i] = int(grid[i] == 0 and out[i] < 99 and out[i] <= low)
	for turn in 2:      # where cliff and water meet no lone teeth
		var was := out.duplicate()
		for y in range(1, h - 1):
			for x in range(2, w - 2):
				var i := y * w + x
				if grid[i] == 0: out[i] = int(was[i] * 2 + was[i - 1] + was[i + 1] + was[i - 2] + was[i + 2] + int(grid[i - 1] == 1) + int(grid[i + 1] == 1) >= 3)
	return out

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
	wood = {}
	stairs = []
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
		"strand": _strand(rng, last)
		"bay": _bay(rng)
		"mire": _mire(rng, last)
		"fen": _fen(rng, last)
		"caldera": _caldera(rng, last)
		"crater": _crater(rng, last)
		"trench": _trench(rng, last)
		"field": _field(rng, last)
		"steps": _steps(rng)
		"terraces": _steps(rng)
		"wheel": _wheel(rng, last)
		"dial": _dial(rng)
		_: _plain(rng, last)
	if layout in ["bay", "fen", "crater", "field", "strand", "mire", "caldera", "trench", "wheel", "dial"]: _tidy(6)
	_blob(start, 3)
	# the arena: walled off all round but for its door; in the open only level ground
	var ring := arena.grow(0 if open() else 3)
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			_put(Vector2i(x, y), 1 if arena.has_point(Vector2i(x, y)) else 0)
	door = Rect2i(Vector2i(arena.position.x - 3, last.y - 1), Vector2i(3, 3))
	_line(last, Vector2i(arena.position.x + 1, last.y), 1)
	_blob(last, 2)
	for c: Vector2i in wood.keys(): if Rect2i(start, Vector2i.ONE).grow(3).has_point(c) or arena.grow(4).has_point(c) or Vector2(c - last).length() < 4.0: wood.erase(c)
	dist = flow_from(start, 1 << 30)
	for i in grid.size():   # pockets nobody can reach become rock
		if grid[i] == 1 and dist[i] < 0:
			grid[i] = 0
			wood.erase(Vector2i(i % w, i / w))
	stairs = stairs.filter(func(s: Rect2i) -> bool: return range(s.size.x).all(func(x: int) -> bool: return range(-1, 3).all(func(y: int) -> bool: return at(s.position + Vector2i(x, y)) == 1)))
	if rng.randf() < 0.5:
		_mirror()

func _mirror() -> void:
	var g := grid.duplicate()
	for y in h:
		for x in w:
			grid[y * w + x] = g[y * w + w - 1 - x]
	start.x = w - 1 - start.x
	var over := {}
	for c: Vector2i in wood: over[Vector2i(w - 1 - c.x, c.y)] = wood[c]
	wood = over
	stairs = stairs.map(func(s: Rect2i) -> Rect2i: return Rect2i(w - s.end.x, s.position.y, s.size.x, s.size.y))
	arena.position.x = w - arena.end.x
	door.position.x = w - door.end.x
	dist = flow_from(start, 1 << 30)

## Nothing to be caught on: no block or pond of fewer than `least` cells, and no notch one cell wide.
func _tidy(least: int) -> void:
	var seen := PackedByteArray()
	seen.resize(w * h)
	for i in grid.size():
		if grid[i] == 1 or seen[i] == 1: continue
		var all := PackedInt32Array([i])
		seen[i] = 1
		var k := 0
		while k < all.size():
			var c := Vector2i(all[k] % w, all[k] / w)
			k += 1
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := c + o
				if not inside(q) or grid[q.y * w + q.x] == 1 or seen[q.y * w + q.x] == 1: continue
				seen[q.y * w + q.x] = 1
				all.append(q.y * w + q.x)
		if all.size() < least: for j in all: _put(Vector2i(j % w, j / w))
	for turn in 4:
		var g := grid.duplicate()
		for y in range(3, h - 3):
			for x in range(3, w - 3):
				var i := y * w + x
				if g[i] == 1 and not wood.has(Vector2i(x, y)) and g[i - 1] + g[i + 1] + g[i - w] + g[i + w] <= 1: grid[i] = 0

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

## Beaches in and out between headlands: wide where the sea has eaten a cove, narrow under the cliffs; a spit of sand runs out from some.
func _strand(rng: RandomNumberGenerator, last: Vector2i) -> void:
	var way := _route(rng, last, 15)
	for k in way.size() - 1:
		var a := Vector2(way[k])
		var b := Vector2(way[k + 1])
		var side := (b - a).orthogonal().normalized() * rng.randf_range(2.0, 5.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		var n := ceili(a.distance_to(b))
		for i in n + 1:
			var f := float(i) / n
			_blob(Vector2i((a.lerp(b, f) + side * sin(f * PI)).round()), 2 if absf(f - 0.5) < 0.2 else 3)
		var c := way[k + 1]
		for dx in range(-8, 9): _blob(c + Vector2i(dx, roundi(absf(dx) * -0.25)), 3 if absi(dx) < 6 else 2)      # the cove lies like a bowl
		if k > 0 and rng.randf() < 0.7:
			var out := Vector2i((1 if rng.randf() < 0.5 else -1) * rng.randi_range(6, 9), rng.randi_range(6, 9) * (1 if way[k].y < h / 2 else -1))
			_line(way[k], way[k] + out, 1)
			_blob(way[k] + out, rng.randi_range(2, 4))

## One great bay: cliffs above, the surf below, tide pools and rocks between.
func _bay(rng: RandomNumberGenerator) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = rng.randi()
	nz.frequency = 0.045
	for x in range(2, w - 2):
		var far := absf(x - w * 0.5) / (w * 0.5)
		var top := 5.0 + 5.0 * far * far + nz.get_noise_1d(x) * 5.0
		var low := h - 6.0 - 6.0 * (1.0 - far * far) * 0.6 + nz.get_noise_1d(x * 1.7 + 400.0) * 5.0
		for y in range(3, h - 2): if y > top and y < low: _put(Vector2i(x, y))
	for p in _strewn(rng, 13):
		_blob(p, rng.randi_range(1, 2), 0)
		if rng.randf() < 0.5: _blob(p + Vector2i(rng.randi_range(2, 3), rng.randi_range(-1, 1)), 1, 0)

## Islets in a bog. Boards lead from one to the next, straight, with a landing where they turn.
func _mire(rng: RandomNumberGenerator, last: Vector2i) -> void:
	var net := _web(rng, last, 7, 4, Vector2i(2, 1), 0.12)
	for p: Vector2i in net[0]:
		_blob(p, rng.randi_range(3, 4))
		for k in 2: _blob(p + Vector2i(rng.randi_range(-4, 4), rng.randi_range(-2, 2)), rng.randi_range(2, 3))
	for t in net[1]:
		var a: Vector2i = net[0][t[0]]
		var b: Vector2i = net[0][t[1]]
		var turn := Vector2i(b.x, a.y) if rng.randf() < 0.5 else Vector2i(a.x, b.y)
		_boards(a, turn)
		_boards(turn, b)

## A straight walk, three cells wide; where there is ground already it lies on that, and needs no boards.
func _boards(a: Vector2i, b: Vector2i) -> void:
	for y in range(mini(a.y, b.y) - 1, maxi(a.y, b.y) + 2):
		for x in range(mini(a.x, b.x) - 1, maxi(a.x, b.x) + 2):
			var c := Vector2i(x, y)
			if at(c) == 1: continue
			_put(c)
			wood[c] = a.y == b.y

## Wet ground full of ponds; over the longest of them boards.
func _fen(rng: RandomNumberGenerator, last: Vector2i) -> void:
	_plain(rng, last)
	var nz := FastNoiseLite.new()
	nz.seed = rng.randi()
	nz.frequency = 0.075
	for y in range(5, h - 5):
		for x in range(8, w - 6):
			if nz.get_noise_2d(x, y * 1.5) > 0.31 and Vector2(Vector2i(x, y) - start).length() > 8.0 and not arena.grow(3).has_point(Vector2i(x, y)): _put(Vector2i(x, y), 0)
	for k in 7:
		var c := Vector2i(rng.randi_range(14, w - 14), rng.randi_range(8, h - 9))
		if arena.grow(4).has_point(c): continue
		var go := Vector2i(1, 0) if rng.randf() < 0.6 else Vector2i(0, 1)
		var ends: Array[Vector2i] = [c, c]
		for s in 2:
			while inside(ends[s] + go * 2) and at(ends[s]) == 0: ends[s] += go * (1 if s == 1 else -1)
		if at(c) == 1 or at(ends[0]) == 0 or at(ends[1]) == 0 or (ends[1] - ends[0]).length() > 18.0: continue
		_boards(ends[0], ends[1])

## Arcs of lava about the mouth of the fire, which is where he waits. Each has one bridge of rock, now above, now below; spurs of lava run between.
func _caldera(rng: RandomNumberGenerator, last: Vector2i) -> void:
	_rough(rng, 3.0)
	var high := rng.randf() < 0.5
	var c := Vector2(arena.get_center())
	var nz := FastNoiseLite.new()
	nz.seed = rng.randi()
	nz.frequency = 0.05
	var r := 25.0
	while r < c.x - start.x - 7.0:
		var gate := rng.randi_range(7, h / 3) if high else rng.randi_range(h * 2 / 3, h - 8)
		var wide := rng.randf_range(1.5, 2.6)
		for y in range(2, h - 2):
			for x in range(2, last.x - 2):
				var d := (Vector2(x, y) - c).length() + nz.get_noise_2d(x, y) * 5.0
				if absf(d - r) < wide and absi(y - gate) > 2: _put(Vector2i(x, y), 0)
		for k in 2:      # a tongue of it into the land between two arcs, short enough to go round
			var y := rng.randi_range(8, h - 9)
			var x := c.x - sqrt(maxf(r * r - (y - c.y) * (y - c.y), 0.0))
			if absi(y - gate) < 8: continue
			for i in 6: _blob(Vector2i(roundi(x) + i, y + roundi(nz.get_noise_1d(i * 9.0 + y * 31.0) * 4.0)), 1, 0)
		high = not high
		r += rng.randf_range(12.0, 14.5)

## Everything but a ragged edge.
func _rough(rng: RandomNumberGenerator, wide: float) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = rng.randi()
	nz.frequency = 0.09
	for y in range(3, h - 2):
		for x in range(2, w - 2):
			if mini(mini(x, w - 1 - x), mini(y, h - 1 - y)) + nz.get_noise_2d(x, y) * 7.0 > wide: _put(Vector2i(x, y))

## The bowl itself: a lake of fire in the middle, and cracks that run out from it.
func _crater(rng: RandomNumberGenerator, _last: Vector2i) -> void:
	_rough(rng, 4.0)
	var c := Vector2(w * 0.42, h * 0.5)
	var nz := FastNoiseLite.new()
	nz.seed = rng.randi()
	nz.frequency = 0.1
	var away := func(p: Vector2i) -> bool: return Vector2(p - start).length() > 8.0 and not arena.grow(2).has_point(p)
	for y in range(3, h - 3):
		for x in range(3, w - 3):
			if ((Vector2(x, y) - c) * Vector2(0.75, 1.0)).length() + nz.get_noise_2d(x, y) * 4.0 < 7.0 and away.call(Vector2i(x, y)): _put(Vector2i(x, y), 0)
	var turn := rng.randf() * TAU
	for k in 7:
		var go := Vector2.from_angle(turn + TAU * k / 7.0 + rng.randf_range(-0.2, 0.2))
		for part in 2:      # broken twice: one walks through between
			for i in 9:
				var p := Vector2i((c + go * (13.0 + part * 14.0 + i) + go.orthogonal() * nz.get_noise_1d(i * 12.0 + k * 77.0) * 3.5).round())
				if away.call(p): _blob(p, 1, 0)

## Trenches that turn at every few steps, so that no shot rakes them, from shell hole to shell hole.
func _trench(rng: RandomNumberGenerator, last: Vector2i) -> void:
	var net := _web(rng, last, 5, 3, Vector2i(1, 1), 0.3)
	for t in net[1]:
		var c: Vector2i = net[0][t[0]]
		var goal: Vector2i = net[0][t[1]]
		var flat := absi(goal.x - c.x) > absi(goal.y - c.y)
		var jog := 1 if rng.randf() < 0.5 else -1
		while c != goal:
			var left := goal - c
			var to := c + (Vector2i(clampi(left.x, -5, 5), 0) if flat else Vector2i(0, clampi(left.y, -5, 5)))
			_line(c, to, 1)
			c = to
			var side := (Vector2i(0, jog * 3) if flat else Vector2i(jog * 3, 0)) if absi(left.x if flat else left.y) > 9 else (Vector2i(0, left.y) if flat else Vector2i(left.x, 0))
			_line(c, c + side, 1)
			c += side
			jog = -jog
	for p: Vector2i in net[0]:
		_blob(p, rng.randi_range(3, 4))
		if rng.randf() < 0.6: _blob(p + Vector2i(rng.randi_range(-4, 4), rng.randi_range(-2, 2)), 3)

## Where they met: shell holes by the dozen, and what is left of three lines of earthworks across the whole of it.
func _field(rng: RandomNumberGenerator, _last: Vector2i) -> void:
	_rough(rng, 4.0)
	for k in 3:
		var x := roundi(lerpf(18.0, arena.position.x - 4.0, (k + 0.5) / 3.0)) + rng.randi_range(-2, 2)
		var y := rng.randi_range(5, 8)
		while y < h - 7:
			var long := rng.randi_range(4, 7)
			for i in long: for t in 2: _put(Vector2i(x + t, y + i), 0)
			x += rng.randi_range(-3, 3)
			y += long + rng.randi_range(4, 6)
	for p in _strewn(rng, 10): if rng.randf() < 0.7: _blob(p, 1 if rng.randf() < 0.6 else 2, 0)

## Terraces one above the other, each two cells of wall higher, and flights of stairs between them: broad ones and many in the open, else one or two, and every terrace is cut across once.
func _steps(rng: RandomNumberGenerator) -> void:
	var wide := layout == "terraces"
	var rows: Array[int] = []
	var y := 4
	while y < h - 8:
		rows.append(y)
		y += 13
	for k in rows.size():
		var end := (rows[k + 1] - 2 if k + 1 < rows.size() else h - 4)
		for yy in range(rows[k], end): for x in range(3, w - 3): _put(Vector2i(x, yy))
		if not wide:
			var cut := rng.randi_range(18, arena.position.x - 14)
			if absi(start.y - rows[k]) > 9 or cut > 24: for yy in range(rows[k], end): for x in 3: _put(Vector2i(cut + x, yy), 0)
		var x := 5 + rng.randi_range(0, 4)
		while x < w - 12:      # bays in the wall behind, and something that stands free before it
			if rng.randf() < 0.5: for dx in rng.randi_range(3, 5): _put(Vector2i(x + dx, rows[k]), 0)
			x += rng.randi_range(8, 13)
	for k in range(1, rows.size()):
		var n := 6 if wide else 3
		var size := Vector2i(7 if wide else 5, 2)
		for i in n:
			var from := lerpf(6.0, w - 14.0, float(i) / n)
			var x := roundi(rng.randf_range(from, lerpf(6.0, w - 14.0, float(i + 1) / n) - size.x))
			var s := Rect2i(Vector2i(x, rows[k] - 2), size)
			if s.grow(2).intersects(arena.grow(3)): continue
			for c in size.x: for d in range(-1, 4): _put(s.position + Vector2i(c, d))
			stairs.append(s)
	if wide:
		for p in _strewn(rng, 14): if stairs.all(func(s: Rect2i) -> bool: return not s.grow(3).has_point(p)): for yy in 2: for x in 3: _put(p + Vector2i(x, yy), 0)

## A machine: three rings one within the other, spokes between them, cogs hung on the outermost. The middle one is broken where the short way would be.
func _wheel(rng: RandomNumberGenerator, last: Vector2i) -> void:
	var c := Vector2(lerpf(start.x, last.x, 0.5), h * 0.5)
	var half := Vector2((last.x - start.x) * 0.5, h * 0.5 - 6.0)
	var turn := rng.randf() * TAU
	for k in 3:
		var r: Vector2 = half * [1.0, 0.64, 0.27][k]
		var gaps := [turn + k * 2.2, turn + k * 2.2 + PI * rng.randf_range(0.8, 1.2)]
		for i in 400:
			var a := TAU * i / 400.0
			if k == 1 and gaps.any(func(g: float) -> bool: return absf(angle_difference(a, g)) * r.length() < 5.5): continue
			_blob(Vector2i((c + Vector2.from_angle(a) * r).round()), 2 if k < 2 else 1)
		if k == 2: for s in [0.0, 0.5]: _line(Vector2i((c - Vector2(r.x, 0).rotated(0.0) * s).round()), Vector2i((c + Vector2(r.x, 0) * s).round()), 1)
		if k == 0: continue
		var out: Vector2 = half * [1.0, 0.64][k - 1]
		for s in [3, 2][k - 1]:
			var a: float = turn + k * 1.1 + TAU * s / [3, 2][k - 1] + rng.randf_range(-0.3, 0.3)
			_line(Vector2i((c + Vector2.from_angle(a) * r).round()), Vector2i((c + Vector2.from_angle(a) * out).round()), 1)
	for k in 9:
		var p := c + Vector2.from_angle(turn + TAU * k / 9.0) * half * 0.82
		if rng.randf() < 0.75: _blob(Vector2i(p.round()), rng.randi_range(3, 4))
	_line(start, Vector2i((c + Vector2(-half.x, start.y - c.y)).round()), 1)
	_blob(Vector2i((c - Vector2(half.x, 0)).round()), 3)
	_blob(Vector2i((c + Vector2(half.x, 0)).round()), 3)
	_line(Vector2i((c + Vector2(half.x, 0)).round()), last, 1)
	_line(Vector2i((c - Vector2(half.x, 0)).round()), start, 1)

## Its face: one great disc, slots along its rings with bridges over them, and the hub hollow.
func _dial(rng: RandomNumberGenerator) -> void:
	var c := Vector2(w, h) * 0.5
	var half := Vector2(w * 0.5 - 3.0, h * 0.5 - 3.0)
	var turn := rng.randf() * TAU
	for y in range(3, h - 2):
		for x in range(2, w - 2):
			var d := (Vector2(x, y) - c) / half
			var r := d.length() + (0.035 if fposmod(d.angle() * 12.0 / PI, 2.0) < 1.0 else 0.0)      # teeth round the rim
			if r < 1.03: _put(Vector2i(x, y))
	_hall(start, Vector2i(5, 4), null)
	_hall(arena.get_center(), ARENA / 2 + Vector2i(1, 1), null)
	for k in 2:
		var r: Vector2 = half * [0.72, 0.42][k]
		var n: int = [8, 5][k]
		for i in 360:
			var a := TAU * i / 360.0
			var p := Vector2i((c + Vector2.from_angle(a) * r).round())
			if fposmod((a - turn) * n / TAU, 1.0) > 0.42 or Vector2(p - start).length() < 9.0 or arena.grow(2).has_point(p): continue
			for o: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]: _put(p + o, 0)
	_blob(Vector2i(c.round()), 3, 0)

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
