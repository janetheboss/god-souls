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
			var rng := RandomNumberGenerator.new()
			rng.seed = s
			spots = mini(spots, m.spots(rng, 6.0, 40).size())
			var sealed_off := m.flow_from(m.start, 1 << 30, m.door)
			if sealed_off[m._i(m.arena.get_center())] >= 0: bad += 1
			if dump and s < 3:
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/_gen/rift"))
				var im := m.image()
				im.resize(m.w * 5, m.h * 5, Image.INTERPOLATE_NEAREST)
				im.save_png(ProjectSettings.globalize_path("res://tools/_gen/rift/%s_%d.png" % [kind, s]))
		ms = Time.get_ticks_msec() - ms
		check(bad == 0, "%s: 40 seeds all connected and bordered, the hall behind its door (%d bad)" % [kind, bad])
		check(least >= 90, "%s: the way to the hall is long (least %d cells, average %d)" % [kind, least, way / 40])
		check(spots >= 16, "%s: room for the packs (at least %d places)" % [kind, spots])
		check(ms / 40 < 400, "%s: a map takes %d ms" % [kind, ms / 40])
	check(RiftMap.generate("cave", 5).grid == RiftMap.generate("cave", 5).grid and RiftMap.generate("cave", 5).grid != RiftMap.generate("cave", 6).grid, "one seed, one map")
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
