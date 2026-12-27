extends SceneTree
## Paragon: what a point costs and gives, that no shard is ever lost, what a damaged save may hold, and the page beside the spells with a mouse and a gamepad.
var failures := 0
func check(ok: bool, what: String) -> void:
	if not ok: failures += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
func frames(n: int) -> void: for i in n: await process_frame
func pad(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)

var g: Game
func button(point: String) -> Button:
	for b in g.screens._main.find_children("*", "Button", true, false): if b.get_meta("point", "") == point: return b
	return null

func _initialize() -> void:
	SaveService.path = "user://test_paragon_%d.json" % OS.get_process_id()
	SaveService.reset()
	_go()

func _go() -> void:
	await process_frame
	# the price, and that nothing is lost
	var s := SaveService.defaults()
	check(ParagonData.price(s) == ParagonData.FIRST and ParagonData.worth(3) == 3 * ParagonData.FIRST + 3 * ParagonData.MORE, "the first point costs %d, each after it %d more" % [ParagonData.FIRST, ParagonData.MORE])
	s.shards = 49
	check(not ParagonData.raise(s, "might") and s.shards == 49 and s.paragon.is_empty(), "without the shards there is no point")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	s.shards = 400000
	var lost := 0
	var stats: Array = []
	for k in ParagonData.GROUPS: for r in ParagonData.GROUPS[k]: stats.append(r[0])
	for i in 600:
		if rng.randf() < 0.05: ParagonData.take_back(s, ParagonData.GROUPS.keys()[rng.randi() % 4])
		else: ParagonData.raise(s, stats[rng.randi() % stats.size()], [1, 10][rng.randi() % 2])
		if s.shards < 0 or s.shards + ParagonData.worth(ParagonData.level(s)) != 400000: lost += 1
	check(lost == 0 and ParagonData.level(s) > 50, "600 times bought and taken back: every shard is either in the purse or in a point (level %d)" % ParagonData.level(s))
	for k in ParagonData.GROUPS: ParagonData.take_back(s, k)
	check(s.shards == 400000 and ParagonData.level(s) == 0 and ParagonData.mods(s).is_empty(), "all taken back, all of it returns")
	s.shards = 100000000
	for i in 6: ParagonData.raise(s, "crit", 10)
	check(ParagonData.points(s, "crit") == 50 and ParagonData.room(s, "crit", 10) == 0, "fifty points are the end of critical chance")
	check(not ParagonData.raise(s, "nonsense") and not ParagonData.raise(s, "might", -5) and not ParagonData.raise(s, "might", 0), "no such stat, no such number")
	# what a damaged save may hold
	var odd := SaveService.validate({"version": 8, "shards": 5, "paragon": {"might": 12.0, "crit": 900, "move_speed": -4, "zzz": 50, "dodge": "x", "armor": NAN, "regen": null}})
	check(odd.paragon == {"might": 12, "crit": 50}, "out of a damaged save comes only what can be %s" % [odd.paragon])
	check(SaveService.validate({"version": 8, "paragon": [1, 2]}).paragon == {} and SaveService.validate({"version": 7, "shards": 9}).paragon == {}, "none in an old save, and none in a broken one")
	# what it gives
	g = Game.new()
	root.add_child(g)
	await frames(3)
	g.go_hub()
	await frames(3)
	var p := g.hub.player
	var was := [p.weapons._dmg(), p.health.max_health, RunState.numbers(p.mods)]
	var before := {}
	for q in stats: before[q] = p.mods.total(q)
	g.save.shards = 10000000
	ParagonData.raise(g.save, "might", 10)
	ParagonData.raise(g.save, "max_health", 100)
	g.hub.refresh_hero()
	check(is_equal_approx(p.weapons._dmg(), was[0] * 1.1) and is_equal_approx(p.health.max_health, was[1] * 2.0), "ten points of Might are a tenth more damage, a hundred of Vitality twice the life")
	var now := RunState.numbers(p.mods)
	check(is_equal_approx(now[0], was[2][0] * 1.1) and is_equal_approx(now[1], was[2][1] * 2.0), "and the inventory's numbers say the same")
	p.mods.set_layer("test", {"might": 500.0})
	check(is_equal_approx(p.mods.total("might"), 31.0 * 1.1 - 1.0), "it multiplies beside the cap of what is worn, not under it")
	p.mods.set_layer("test", {})
	for q in stats: ParagonData.raise(g.save, q, 10)
	g.hub.refresh_hero()
	var idle := stats.filter(func(q): return p.mods.total(q) <= before[q])
	check(idle.is_empty(), "every stat on the board does something %s" % [idle])
	for c in ClassData.ORDER:
		g.save["class"] = c
		g.hub.refresh_hero()
		if p.mods.values.get("own_might", 0.0) < 0.19: idle.append(c)
	check(idle.is_empty(), "for all five classes")
	g.save["class"] = "knight"
	g.hub.refresh_hero()
	SaveService.save_data(g.save)
	check(SaveService.load_data().paragon == g.save.paragon, "written down and read again it is the same")
	# shards found
	g.save.keystones = 3
	g.save.rift_best = 30
	g.start_run(20)
	await frames(4)
	var run := g.run
	var paid := []
	for much in [0.0, 0.25]:
		run.player.mods.values.erase("shards")
		run.player.mods.add("shards", much)
		var had := run.rs.shards
		run._pay(1000.0)
		paid.append(run.rs.shards - had)
	check(absf(paid[1] / float(paid[0]) - 1.25) < 0.01 and run.player.mods.values.has("own_might"), "shards found, and down there he has his points %s" % [paid])
	# the page
	g.go_hub()
	await frames(3)
	g.save.paragon = {}
	g.save.shards = 1000
	g._on_interact("altar")
	await frames(3)
	var tabs := g.screens._buttons().filter(func(b): return b.has_meta("tab")).map(func(b): return b.get_meta("tab"))
	check(tabs == ["spells", "paragon"], "it lies beside the spells %s" % [tabs])
	InputSetup.pad = true
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	await frames(3)
	check(button("might 1") != null and root.gui_get_focus_owner() == button("might 1"), "R1 turns to it, and the pad stands on the first point")
	var life := g.hub.player.weapons._dmg()
	for i in 2: await pad(JOY_BUTTON_A)
	await frames(2)
	check(g.save.paragon == {"might": 2} and g.save.shards == 1000 - 105 and root.gui_get_focus_owner() == button("might 1"), "two presses, two points, and he stays where he is %s" % [g.save.paragon])
	check(g.hub.player.weapons._dmg() > life * 1.019, "and he is stronger at once")
	button("crit 10").pressed.emit()
	await frames(3)
	check(g.save.paragon == {"might": 2, "crit": 10} and g.save.shards == 1000 - ParagonData.worth(12), "ten at a time")
	button("back Offence").pressed.emit()
	await frames(3)
	button("crit 1").pressed.emit()
	await frames(3)
	button("crit 10").pressed.emit()
	await frames(3)
	check(g.save.paragon == {"might": 2, "crit": 1} and g.save.shards == 1000 - ParagonData.worth(3), "without the shards for ten a press does nothing")
	button("back Core").pressed.emit()
	await frames(3)
	check(g.save.paragon == {"crit": 1} and g.save.shards == 950, "a group taken back, the other stays %s, %d" % [g.save.paragon, g.save.shards])
	check(SaveService.load_data().paragon == {"crit": 1}, "and it is on the disk")
	# the shards run out under his thumb: he stays where he is, and never lands on "Take back"
	for q in [["might 10", 4, 30], ["might 1", 60, -1], ["move_speed 10", 7, 50]]:
		g.save.paragon = {}
		g.save.shards = 5798 if q[0] != "move_speed 10" else 100000
		g.screens._back.call()
		await frames(2)
		g._on_interact("altar")
		await frames(2)
		await pad(JOY_BUTTON_RIGHT_SHOULDER)
		await frames(2)
		button(q[0]).grab_focus()
		for i in q[1]: await pad(JOY_BUTTON_A)
		await frames(2)
		var got: int = g.save.paragon.get((q[0] as String).get_slice(" ", 0), 0)
		check((got == q[2] or q[2] < 0 and got > 30) and root.gui_get_focus_owner() == button(q[0]), "%s, pressed %d times: %d points, and he still stands on it" % [q[0], q[1], got])
	g.screens._back.call()
	await frames(2)
	check(not g.screens.open, "and out again")
	g._on_interact("paragon")
	await frames(3)
	check(g.screens.open and g.screens._title == "The Paragon Stone" and button("might 1") != null, "the stone in the town opens it as well")
	g.screens._back.call()
	await frames(2)
	check(not g.screens.open and Hub.AT.paragon.x > Hub.AT.altar.x + 200.0, "it stands to the right of the Altar of Paths")
	g.save["paid_back"] = 2390
	g.go_hub()
	await frames(3)
	check(g.screens.open and not g.save.has("paid_back") and not SaveService.load_data().has("paid_back"), "what the armourer gave back is told once")
	SaveService.reset()
	print("FAILURES: %d" % failures)
	quit(failures)
