extends SceneTree
## Esc leaves every menu, the way its own button would, and nothing is lost by it. Time never runs slow.
## Run: godot --headless --path . --script res://tests/test_menus.gd

var fails := 0
var g: Game

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n: await process_frame

## The real mouse onto c: is its card up, does it name the item, is it on the screen? Then off it again.
func point(c: Control, where: String) -> void:
	for at in [c.get_global_rect().get_center(), Vector2(2, 2)]:
		var ev := InputEventMouseMotion.new()
		ev.position = at
		ev.global_position = at
		root.push_input(ev, true)
		await frames(3)
		var fixed := is_instance_valid(g.screens._side)      # the inventory keeps a place for it
		var card: Control = g.screens._side if fixed else g.screens._card
		if at.x > 2.0:
			var says := "" if card == null else " ".join(card.find_children("*", "Label", true, false).map(func(l): return l.text))
			var id: String = c.get_meta("hover")
			var in_view := card != null and root.get_visible_rect().grow(1.0).encloses(Rect2(card.position, card.size * card.scale) if not fixed else (card.get_parent() as Control).get_global_rect())
			check(says.contains(RelicsData.get_def(id).name) and says.length() > 60 and in_view, "%s: the mouse on %s shows its card%s" % [where, RelicsData.get_def(id).name, "" if in_view else " (off the screen)"])
		else:
			check(card == null or fixed, "%s: and off it again it goes" % where if not fixed else "%s: there it stays till he points at another" % where)

## All of the open menu on the screen, and every text of it (and of the card over it) whole and inside its frame?
func whole(where: String) -> void:
	await frames(4)
	var bad := []
	for f in [g.screens._box.get_parent().get_parent(), g.screens._card]:
		if f == null: continue
		var fr: Rect2 = (f as Control).get_global_rect().grow(1.0)
		if not root.get_visible_rect().grow(1.0).encloses(fr.grow(-1.0)): bad.append("off the screen: %s" % fr)
		for l in (f as Control).find_children("*", "Label", true, false):
			var p: Node = l
			while p != f and not p is ScrollContainer: p = p.get_parent()
			if l.is_visible_in_tree() and l.text != "" and p == f and not (fr.encloses(l.get_global_rect()) and l.get_line_count() <= l.get_visible_line_count()): bad.append(l.text.left(30))
	check(bad.is_empty(), "%s: all its text is there, inside its frame %s" % [where, bad.slice(0, 3)])

func esc() -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.physical_keycode = KEY_ESCAPE
		ev.pressed = down
		Input.parse_input_event(ev)
		await frames(2)

func _init() -> void:
	SaveService.path = "user://test_menus_save.json"
	SaveService.reset()
	await process_frame
	g = Game.new()
	root.add_child(g)
	await frames(2)
	await esc()
	check(g.screens.open, "the title has nowhere to go back to")
	g._settings_from_menu()
	await esc()
	check(g.screens.open and g.screens.find_children("*", "TitleScreen", true, false).any(func(t): return not t.is_queued_for_deletion()), "settings from the title: back to the title")
	# how many pictures a second: a whole part of the screen's rate and never above 100, unless the player wants them all
	for r in [[-1.0, 60], [59.94, 60], [60.0, 60], [75.0, 75], [100.0, 100], [120.0, 60], [143.9, 72], [144.0, 72], [165.0, 83], [240.0, 80], [360.0, 90]]:
		check(Game.calm(r[0]) == r[1], "a screen of %s Hz is given %d pictures (%d)" % [r[0], r[1], Game.calm(r[0])])
	var capped := Engine.max_fps
	Game.pace(g.save.settings)
	check(Engine.max_fps == Game.calm(DisplayServer.screen_get_refresh_rate()), "calm unless told otherwise (%d)" % Engine.max_fps)
	for want in [1, 0]:
		g._settings_from_menu()
		await frames(2)
		(g.screens.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.begins_with("Pictures") and not b.is_queued_for_deletion())[0] as Button).pressed.emit()
		await frames(2)
		check(g.save.settings.fps == want and (Engine.max_fps == 0) == (want == 1), "the button in the settings turns it (%s, %d)" % [g.save.settings.fps, Engine.max_fps])
		await esc()
		check(SaveService.load_data().settings.fps == want, "and it is kept")
	Engine.max_fps = capped
	g.go_hub()
	await frames(2)
	for id in RelicsData.all(): Chest.put(g.save, ItemData.of(3, id))
	for id in ["gate", "altar", "table", "chest", "cube", "ferryman", "keeper"]:
		g._on_interact(id)
		await frames(1)
		var was := g.screens.open
		await esc()
		check(was and not g.screens.open and not paused and g.hub != null, "Esc closes: %s (%s %s %s %s)" % [id, was, g.screens.open, paused, g.screens._back.is_valid()])
	await esc()
	check(g.screens.open, "with nothing open it opens the pause menu")
	await esc()
	check(not g.screens.open and not paused, "and closes it")
	# the mouse on an item shows its card at once, in the lobby's altar and on the wager table
	for where in ["chest", "table"]:
		g._on_interact(where)
		await frames(3)
		var tiles := g.screens.find_children("*", "Control", true, false).filter(func(c): return c.has_meta("hover") and not c.is_queued_for_deletion() and c.is_visible_in_tree())
		check(tiles.size() > 20, "%s: %d items to point at" % [where, tiles.size()])
		await point(tiles[3], where)
		await esc()
	# what lies on the ground stays there
	g.start_run()
	await frames(3)
	var rm := g.run.room
	rm.packs.clear()
	g.run.player.health.god = true
	g.run._lay(Loot.drop(rm, "r_tyr", ItemData.of(5), rm.entry, rm.entry))
	for id in ["c_feast", "g_waste_head", "g_waste_torso"]: g.run.rs.equip(id, g.run.player)
	await esc()   # the pause menu, in a rift
	await frames(3)
	for t in g.screens.find_children("*", "Control", true, false).filter(func(c): return c.has_meta("hover") and not c.is_queued_for_deletion()): await point(t, "pause menu")
	await esc()
	# the longest texts there are: whole sets worn, in the pause menu and on a find
	var real := g.run.rs.relics
	for sid in ["berserker", "waste", "storms"]:
		var dressed := {}
		for id in RelicsData.all().keys().filter(func(q): return RelicsData.get_def(q).set == sid) + ["c_pilgrim", "c_needle", "c_feast"]:
			for sl in RelicsData.slots_for(RelicsData.get_def(id).kind):
				if not dressed.has(sl):
					dressed[sl] = id
					break
		g.run.rs.relics = dressed
		g.screens.pause(g.screens.close, g.screens.close, g.screens.close, g.run, g.save)
		await whole("pause menu in the %s set" % sid)
		var last: Control = g.screens.find_children("*", "Control", true, false).filter(func(c): return c.has_meta("hover") and not c.is_queued_for_deletion())[-1]
		last.mouse_entered.emit()
		await whole("and with a card open")
		var find: String = dressed.values()[0]
		g.screens.loot(ItemData.of(40, find), g.run.rs, func(_a): pass, g.screens.close, g.screens.close, g.screens.close)
		await whole("a find of that set")
		g.screens.close()
		await frames(2)
	g.run.rs.relics = real
	var n := rm.things.size()
	rm.use(rm.things[-1])
	await frames(1)
	check(g.screens.open and rm.things.size() == n - 1, "a find opens")
	await esc()
	check(not g.screens.open and rm.things.size() == n and rm.things[-1].label.begins_with("Band of Tyr"), "Esc leaves it lying there")
	g.run.rs.equip("r_draupnir", g.run.player)
	g.run.rs.equip("r_solomon", g.run.player)
	rm.use(rm.things[-1])
	await frames(1)
	await esc()
	check(not g.screens.open and rm.things.size() == n and not g.run.rs.relics.values().has("r_tyr"), "and Esc again leaves everything as it was")
	var shrine: Array = rm.things.filter(func(t): return t.label.contains("shrine"))
	if shrine.is_empty(): check(false, "a shrine on this floor")
	else:
		rm.use(shrine[0])
		await frames(1)
		await esc()
		check(not g.screens.open and rm.things.has(shrine[0]), "the shrine waits")
	g.run.finish(false)
	await frames(2)
	await esc()
	check(g.hub != null and not g.screens.open, "Esc on the end screen returns to the lobby")
	# orbs are rare
	var many := 0
	for i in 1000: many += int(g.run == null and randf() < RiftData.ORB_CHANCE)
	check(many < 60, "a healing orb from about one common foe in thirty (%d in 1000)" % many)
	check(Engine.time_scale == 1.0, "time runs at its own pace")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
