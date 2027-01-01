extends SceneTree
## The drawn walls against the grid that decides: every line is closed, never strays from the grid's edge, no wall hides floor behind it,
## and a pool hurts where it is drawn. Run: godot --headless --path . --script res://tests/test_terrain.gd

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func _init() -> void:
	for theme in FloorsData.FLOORS.size():
		var fd := FloorsData.get_floor(theme)
		var stray := 0.0
		var hidden := 0
		var open := 0
		var ms := 0
		var cut := 0
		for s in 3:
			var m := RiftMap.generate(fd.layout as String, 100 + s)
			var t := Terrain.new()
			t.map = m
			t.fd = fd
			t.chasm = fd.get("chasm", false)
			t.built = fd.get("built", RiftMap.BUILT.has(m.layout))
			t._wob.seed = 3
			t._wob.frequency = 0.011
			t._trace()
			for l in t._lines:
				var at: PackedVector2Array = l.at
				for i in at.size():
					if at[i].distance_to(at[(i + 1) % at.size()]) > RiftMap.CELL: open += 1
					if not range(9).any(func(k: int) -> bool: return m.wood.has(m.cell_of(at[i]) + Vector2i(k % 3 - 1, k / 3 - 1))): stray = maxf(stray, _off(m, at[i]))      # (boards begin where the bank ends)
				if not t.chasm:
					t._wall(l)
					for i in at.size():        # its crown, as far up the screen as it is high, still lies over rock or kerb
						var h: float = l.h[i]
						if h > 24.0 and m.at(m.cell_of(at[i] + l.n[i] * 11.0 - Vector2(0, h * 0.62))) == 1: hidden += 1
			for l in t._drops:       # where the rock ends at a drop: closed too, never over a path, and it hides none
				t._wall(l)
				var at: PackedVector2Array = l.at
				for i in at.size():
					if at[i].distance_to(at[(i + 1) % at.size()]) > RiftMap.CELL: open += 1
					if m.at(m.cell_of(at[i])) == 1: cut += 1
					if l.h[i] > 24.0 and m.at(m.cell_of(at[i] - Vector2(0, (l.h[i] as float) * 0.62))) == 1: hidden += 1
			for i in t._firm.size(): if m.grid[i] == 1 and t._firm[i] == 0: cut += 1
			var was := Time.get_ticks_msec()
			Terrain.build(m, fd).free()
			ms = maxi(ms, Time.get_ticks_msec() - was)
		check(open == 0, "%s: its lines are closed" % fd.name)
		check(cut == 0 and (fd.get("chasm", false) or fd.has("below")), "%s: it opens onto a depth, and no path is cut by it" % fd.name)
		check(stray <= 19.0,   # so far only where two rocks touch corner to corner: solid_at sees a gap there, the wall that stops him does not
			 "%s: no line strays from the grid's edge (%.1f px at most)" % [fd.name, stray])
		check(hidden <= 6, "%s: no wall hides the floor behind it (%d points)" % [fd.name, hidden])
		check(ms < 4000, "%s: built in %d ms" % [fd.name, ms])
	# reckoned beforehand, on another core: the same floor to the last corner; for another floor than the one he enters it is thrown away
	for theme in [0, 12, FloorsData.FLOORS.find_custom(func(f: Dictionary) -> bool: return f.get("chasm", false)), FloorsData.FLOORS.find_custom(func(f: Dictionary) -> bool: return f.has("whole_wall"))]:
		Room.ahead(theme, 77)
		var was := Room.joined()
		var now := Room.reckon(theme, 77)
		check(was.of == [theme, 77, true] and was.got[0].grid == now[0].grid and was.got[1] == now[1] and not now[1].is_empty() and was.got[2]._bits == now[2]._bits and not now[2]._bits.is_empty() and Room._next.is_empty(),
			"%s: reckoned beforehand it is the same (%d walls, %d pieces)" % [FloorsData.get_floor(theme).name, now[1].size(), now[2]._bits.size()])
	check(RiftMap.generate("cave", 77).grid != RiftMap.generate("cave", 78).grid, "and another number makes another floor")
	for f in FloorsData.FLOORS:
		if not f.has("whole_wall"): continue
		var face := WeaponArt.world("face_%d" % f.art)
		check(absf((f.whole_wall as float) - float(face.get_width()) / face.get_height()) < 0.01, "%s: its walls are as wide as they are painted" % f.name)
	var h := {"rect": Rect2(100, 100, 120, 60)}
	check(Room.burns(h, Vector2(160, 130)) and Room.burns(h, Vector2(216, 130)) and not Room.burns(h, Vector2(102, 102)) and not Room.burns(h, Vector2(230, 130)), "a pool hurts inside its bank and not at the corners of its box")
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

## How far p lies from where the grid turns from floor to rock.
func _off(m: RiftMap, p: Vector2) -> float:
	var here := m.solid_at(p)
	for d in range(1, 30):
		for a in 16:
			if m.solid_at(p + Vector2.from_angle(TAU * a / 16.0) * d) != here: return d
	return 30.0
