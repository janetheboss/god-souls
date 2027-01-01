extends SceneTree
## Every rift layout over many seeds: the great hall can be reached, the way there is long, nothing walkable touches the edge,
## and one seed always gives one map. Run: godot --headless --path . --script res://tests/test_rift_map.gd [-- dump]

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func _init() -> void:
	var dump := OS.get_cmdline_user_args().has("dump")
	for kind in RiftMap.SIZE:
		var bad := 0
		var way := 0
		var least := 1 << 30
		var spots := 1 << 30
		var wide := 1.0
		var ms := Time.get_ticks_msec()
		for s in 40:
			var m := RiftMap.generate(kind as String, s)
			if not m.valid():
				bad += 1
			var d := m.dist[m._i(m.arena.get_center())]
			way += d
			least = mini(least, d)
			for x in m.w:
				if m.at(Vector2i(x, 0)) + m.at(Vector2i(x, m.h - 1)) > 0: bad += 1
			for y in m.h:
				if m.at(Vector2i(0, y)) + m.at(Vector2i(m.w - 1, y)) > 0: bad += 1
			for i in m.grid.size():
				if m.grid[i] == 1 and m.dist[i] < 0:
					bad += 1
					break
			if m.wood.keys().any(func(c: Vector2i) -> bool: return m.at(c) == 0) or m.stairs.any(func(q: Rect2i) -> bool: return range(q.size.x).any(func(x: int) -> bool: return m.at(q.position + Vector2i(x, 0)) == 0)): bad += 1      # boards and steps one can walk on
			if kind == "mire" and m.wood.size() < 60 or kind in ["steps", "terraces"] and m.stairs.size() < 2 or kind in ["strand", "bay"] and m.sea().count(1) < 300: bad += 1      # and what makes the place is there
			if kind in ["fen", "bay", "crater", "field", "dial"]:      # and nothing catches him on the way: no notch of one cell
				for y in range(4, m.h - 4): for x in range(4, m.w - 4):
					if m.at(Vector2i(x, y)) == 1 and not m.wood.has(Vector2i(x, y)) and m.at(Vector2i(x - 1, y)) + m.at(Vector2i(x + 1, y)) + m.at(Vector2i(x, y - 1)) + m.at(Vector2i(x, y + 1)) <= 1: bad += 1
			var rng := RandomNumberGenerator.new()
			rng.seed = s
			spots = mini(spots, m.spots(rng, 6.0, 40).size())
			var sealed_off := m.flow_from(m.start, 1 << 30, m.door)
			if (sealed_off[m._i(m.arena.get_center())] >= 0) != m.open(): bad += 1
			if m.open(): wide = minf(wide, m.grid.count(1) / float(m.w * m.h))
			if dump and s < 3:
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/_gen/rift"))
				var im := m.image()
				im.resize(m.w * 5, m.h * 5, Image.INTERPOLATE_NEAREST)
				im.save_png(ProjectSettings.globalize_path("res://tools/_gen/rift/%s_%d.png" % [kind, s]))
		ms = Time.get_ticks_msec() - ms
		check(bad == 0, "%s: 40 seeds all connected and bordered, the hall behind its door (%d bad)" % [kind, bad])
		var free: bool = kind in RiftMap.OPEN
		check(least >= (60 if free else (80 if kind == "steps" else 90)), "%s: the way to the hall is long (least %d cells, average %d)" % [kind, least, way / 40])
		if free: check(wide > 0.5, "%s: at least %d%% of it is open ground" % [kind, wide * 100.0])
		check(spots >= 16, "%s: room for the packs (at least %d places)" % [kind, spots])
		check(ms / 40 < 400, "%s: a map takes %d ms" % [kind, ms / 40])
	check(RiftMap.generate("cave", 5).grid == RiftMap.generate("cave", 5).grid and RiftMap.generate("cave", 5).grid != RiftMap.generate("cave", 6).grid, "one seed, one map")
	for own in RiftMap.WIDE:
		var n := range(400).filter(func(s): return RiftMap.kind_for(own, s) != own).size()
		if n < 150 or n > 250: check(false, "%s is open %d times of 400" % [own, n])
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
