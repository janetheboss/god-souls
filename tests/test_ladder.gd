extends SceneTree
## The scoreboard: what counts, in which order it stands, that it outlives the save, and that its page can be read and walked through.
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func closed(cls: String, level: int, time: float, more: Dictionary = {}) -> Dictionary:
	return {"class": cls, "level": level, "time": time, "falls": 1, "build": "storms", "victory": true, "late": false}.merged(more, true)

func _initialize() -> void:
	SaveService.path = "user://test_ladder_%d.json" % OS.get_process_id()
	var s := SaveService.reset()
	check(Ladder.enter(s, closed("monk", 12, 300.0)) == {"place": 1, "was": 0.0}, "the first stands first")
	check(Ladder.enter(s, closed("mage", 13, 800.0)).place == 1, "a higher level goes before a better time")
	check(Ladder.enter(s, closed("mage", 12, 250.0)).place == 2 and Ladder.enter(s, closed("mage", 12, 240.0)) == {"place": 2, "was": 250.0}, "at the same level the faster stands before, and beats his own time")
	check(Ladder.enter(s, closed("mage", 12, 260.0)) == {"place": 0, "was": 240.0} and Ladder.of(s).size() == 3, "a slower one changes nothing")
	for bad in [{"late": true}, {"victory": false}, {"level": 0}, {"time": RiftData.TIME}, {"class": "nobody"}, {"level": RiftData.MAX_LEVEL + 1}]:
		check(Ladder.enter(s, closed("monk", 40, 100.0, bad)).is_empty() and Ladder.of(s).size() == 3, "does not count: %s" % bad)
	check(Ladder.best(s, "mage", 12) == 240.0 and Ladder.best(s, "druid", 12) == 0.0 and Ladder.of(s, "mage").size() == 2, "each class has its own times")
	SaveService.save_data(s)
	check(SaveService.load_data().ladder == s.ladder, "it is the same after saving and loading")
	var old := s.duplicate(true)
	old.erase("ladder")
	check(SaveService.validate(old).ladder == [], "a save from before has an empty one")
	for raw in [5, "x", [null, 3, {}, {"cls": "monk"}, {"cls": "monk", "level": "9", "time": 5, "falls": 0}, {"cls": "monk", "level": 9, "time": NAN, "falls": 0}]]: check(Ladder.clean_all(raw) == [], "a damaged one is mended (%s)" % str(raw).left(30))
	check(Ladder.clean_all([s.ladder[2], s.ladder[0], s.ladder[2]]) == [s.ladder[0], s.ladder[2]], "put in order, nobody twice")
	check(Ladder.build_of({"a": "g_storms_head", "b": "g_storms_torso", "c": "g_storms_legs", "d": "g_storms_pants", "e": "g_storms_amulet", "f": "g_storms_weapon"}, 0.0) == "storms" and Ladder.build_of({}, 1.0) == "dream" and Ladder.build_of({}, 0.0) == "", "it knows the build")
	# played: a keystone rift closed in time stands there, with the best time to beat the next time
	SaveService.reset()
	await process_frame
	var g := Game.new()
	root.add_child(g)
	await process_frame
	g.save.keystones = 3
	g.save.rift_best = 6
	g.go_hub()
	g.start_run(7)
	await process_frame
	check(g.run.rs.goal == 0.0, "no time to beat yet")
	g.run.rs.clock = 200.0
	g.run.finish(true)
	await process_frame
	check(Ladder.best(g.save, g.save["class"], 7) >= 200.0 and g.save.rift_best == 7, "closed in time: written down")
	var says := func() -> Array: return g.screens.find_children("*", "Label", true, false).filter(func(l): return not l.is_queued_for_deletion() and l.is_visible_in_tree()).map(func(l): return l.text)
	check(says.call().any(func(t): return t.begins_with("Place 1 on the scoreboard")), "and told at the end")
	g.start_run(7)
	await process_frame
	check(g.run.rs.goal >= 200.0, "the next time there is a time to beat")
	g.run.rs.clock = RiftData.TIME + 1.0
	g.run.finish(true)
	check(Ladder.of(g.save).size() == 1, "too late does not count")
	# the page: every class, every field holds its words, a gamepad goes on and back
	for c in ClassData.ORDER: for lv in range(1, 6): Ladder.enter(g.save, closed(c, lv * 30, 100.0 + lv, {"build": "dream"}))
	g.save.rift_best = 3
	g.go_hub()
	g.screens.rift_gate(g.save, func(_a = 0, _b = [], _c = 0, _d = false) -> void: pass, g.screens.close)
	await process_frame
	var to: Array = g.screens._buttons().filter(func(b): return b.get_meta("point", "") == "ladder")
	check(to.size() == 1, "the gate leads to it")
	to[0].pressed.emit()
	for c in [""] + ClassData.ORDER:
		await process_frame
		await process_frame
		var rows: Array = g.screens.find_children("*", "Panel", true, false).filter(func(p): return p.has_meta("row") and not p.is_queued_for_deletion())
		var small: Array = g.screens.find_children("*", "Label", true, false).filter(func(l): return not l.is_queued_for_deletion() and l.has_meta("fits") and not l.get_meta("fits"))
		check(rows.size() == (Screens.ROWS if c == "" else mini(Ladder.of(g.save, c).size(), Screens.ROWS)) and small.is_empty(), "page '%s': %d rows, all words fit %s" % [c, rows.size(), small.map(func(l): return l.text)])
		var e := InputEventAction.new()
		e.action = "ui_next"
		e.pressed = true
		InputSetup.pad = true
		g.screens._unhandled_input(e)
	InputSetup.pad = false
	g.screens._back.call()
	await process_frame
	check(g.screens._buttons().any(func(b): return b.get_meta("point", "") == "ladder"), "back leads to the gate")
	g.queue_free()
	await process_frame
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
