extends SceneTree
## The game with nothing but a gamepad: every screen of it can be worked, and he walks, strikes, casts and dashes where the stick says.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_pad.gd

var fails := 0
var g: Game

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n:
		await process_frame
		await physics_frame

func pad(b: JoyButton, hold: int = 2) -> void:
	for down in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.button_index = b
		ev.pressed = down
		ev.pressure = 1.0 if down else 0.0
		Input.parse_input_event(ev)
		await frames(hold)

func stick(ax: JoyAxis, v: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = ax
	ev.axis_value = v
	Input.parse_input_event(ev)

func on() -> Button:
	return root.gui_get_focus_owner() as Button

func _init() -> void:
	SaveService.path = "user://test_pad_save.json"
	SaveService.reset()
	await process_frame
	g = Game.new()
	root.add_child(g)
	await frames(3)
	check(on() != null, "the title has a button under the pad")
	await pad(JOY_BUTTON_A)
	await frames(3)
	if g.hub == null: g.go_hub()
	await frames(2)
	for id in RelicsData.all(): Chest.put(g.save, ItemData.of(5, id))
	for id in ["gate", "altar", "table", "chest", "cube", "ferryman"]:
		g._on_interact(id)
		await frames(3)
		var first := on()
		check(first != null and g.screens.is_ancestor_of(first), "%s: a button has the focus" % id)
		if first != null:
			var moved := false
			for b in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT]:
				await pad(b)
				moved = moved or on() != first
			check(moved or g.screens._buttons().size() == 1, "%s: and the cross moves it" % id)
		await pad(JOY_BUTTON_B)
		check(not g.screens.open and not paused, "%s: B leaves" % id)
	# the wager table with nothing but A: on it, a stat, pay, and the old one lies under his thumb
	g.save.shards = 5000
	g._on_interact("table")
	await frames(3)
	var chest_ := func() -> Array: return g.screens._buttons().filter(func(b): return b.get_meta("from", "") == "chest")
	(chest_.call()[0] as Button).grab_focus()
	var what: String = chest_.call()[0].get_meta("item")
	var was := str(g.save.items[what])
	await pad(JOY_BUTTON_A)
	check(on() != null and on().has_meta("stat"), "the table: a thing pressed lies on it, and he stands on its first stat")
	await pad(JOY_BUTTON_A)
	check(on() != null and on().has_meta("pay"), "a stat pressed: on to what pays")
	await pad(JOY_BUTTON_A)
	check(on() != null and on().get_meta("take", 9) == -1 and g.save.shards < 5000, "paid: he stands on what it was")
	await pad(JOY_BUTTON_A)
	check(str(g.save.items[what]) == was and on() != null and on().has_meta("stat"), "and pressing on changes nothing")
	await pad(JOY_BUTTON_B)
	# the altar: Y to its second page, a recipe, a thing; A asks and A does it
	g._on_interact("cube")
	await frames(3)
	await pad(JOY_BUTTON_Y)
	check(g.screens._buttons().filter(func(b): return b.has_meta("recipe")).size() == 3, "Y goes on to the recipes")
	(chest_.call()[0] as Button).grab_focus()
	var many: int = g.save.items.size()
	await pad(JOY_BUTTON_A)
	check(on() != null and on().has_meta("melt"), "a thing pressed lies there, and he stands on what does it")
	var gold: int = g.save.shards
	await pad(JOY_BUTTON_A)
	check(on() != null and on().has_meta("melt") and g.save.shards == gold, "A asks")
	await pad(JOY_BUTTON_A)
	check(g.save.shards < gold and g.save.items.size() == many and on() != null and on().has_meta("laid"), "and does it, and he stands on what came out")
	var first_: Variant = chest_.call()[0].get_meta("item")
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(chest_.call()[0].get_meta("item") != first_, "the shoulder turns the page of his things")
	await pad(JOY_BUTTON_Y)
	check(g.screens._title == "Dismantle", "Y once more: where things are taken apart")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_START)
	check(g.screens.open and on() != null and on().text == "Resume", "Start opens the pause menu, on Resume")
	await pad(JOY_BUTTON_A)
	check(not g.screens.open, "A presses it")
	await frames(3)
	check(not g.hub.player.is_dashing() and g.hub.player.dash_cooldown_left <= 0.0, "and he does not dash for it")

	g.start_run()
	await frames(3)
	var p := g.run.player
	var rm := g.run.room
	rm.packs.clear(); rm.kill_all(); rm._strike_t = 9999.0
	p.health.god = true
	p.global_position = rm.map.pos_of(rm.map.arena.get_center())
	await frames(3)
	var at := p.global_position
	stick(JOY_AXIS_LEFT_X, 1.0)
	await frames(20)
	check(p.global_position.x > at.x + 60.0 and absf(p.global_position.y - at.y) < 20.0, "the left stick walks him")
	check(p.facing.x > 0.9, "and he faces where he goes, wherever the mouse lies (%s)" % p.facing)
	stick(JOY_AXIS_LEFT_X, 0.0)
	await frames(20)
	var e := rm.add_enemy("cursed_sentinel", p.global_position + Vector2(60, 0))
	e.asleep = false; e.health.max_health = 1e6; e.health.current = 1e6; e.set_physics_process(false)
	stick(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await frames(20)
	stick(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await frames(3)
	check(e.health.current < 1e6, "the right trigger strikes what is before him")
	stick(JOY_AXIS_RIGHT_X, -1.0)
	await frames(3)
	check(p.facing.x < -0.9, "the right stick turns his aim")
	stick(JOY_AXIS_RIGHT_X, 0.0)
	p.weapons.power = 100.0
	p.skills.cd.clear()
	for q in [[JOY_BUTTON_X, 0], [JOY_BUTTON_Y, 1], [JOY_BUTTON_B, 2], [JOY_BUTTON_RIGHT_SHOULDER, 3]]:
		p.skills.cd.clear()
		p.weapons.power = 100.0
		await frames(40)
		await pad(q[0])
		check(p.skills.cd.has(p.skills.bar[q[1]]), "%s casts spell %d" % [InputSetup.word("skill_%d" % (q[1] + 1)), q[1] + 1])
	await frames(60)
	await pad(JOY_BUTTON_A, 1)
	check(p.is_dashing() or p.dash_cooldown_left > 0.0, "A dashes")
	await frames(30)
	g.run._lay(Loot.drop(rm, "r_tyr", ItemData.of(5), p.global_position, p.global_position))
	await frames(4)
	stick(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await frames(3)
	stick(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await frames(2)
	check(g.run.bag.any(func(it): return it.id == "r_tyr") and not g.screens.open, "the left trigger takes what lies there at once")
	rm.things.append({"pos": p.global_position, "label": "x", "act": g.run._event})
	await frames(2)
	stick(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await frames(3)
	stick(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await frames(2)
	check(g.screens.open and on() != null, "at the Burning Tree there is a button under the pad")
	await pad(JOY_BUTTON_A)
	await frames(2)
	check(not g.screens.open and rm.things.any(func(t): return t.has("loot")), "and A takes the thing")
	await pad(JOY_BUTTON_BACK)
	check(g.screens.is_sheet and on() != null, "Back opens the character sheet")
	for f in rm.enemies: if is_instance_valid(f): f.asleep = true
	await pad(JOY_BUTTON_Y)
	await frames(2)
	check(g.screens._title == "Your spells" and on() != null, "Y: his spells")
	var spare: Button = g.screens._buttons().filter(func(b): return b.has_meta("spell") and not b.has_meta("place_on") and not b.get_meta("spell") in p.skills.bar)[0]
	var chosen_: String = spare.get_meta("spell")
	spare.grab_focus()
	await pad(JOY_BUTTON_A)
	await frames(2)
	(g.screens._buttons().filter(func(b): return b.has_meta("lay"))[0] as Button).grab_focus()
	await pad(JOY_BUTTON_A)
	await frames(2)
	check(p.skills.bar[g.screens._place_on] == chosen_, "and A puts one on the bar")
	await pad(JOY_BUTTON_Y)
	check(not g.screens._buttons().filter(func(b): return b.has_meta("item")).is_empty(), "Y again: his things")
	await pad(JOY_BUTTON_B)
	check(not g.screens.open, "and B closes it")
	# aim: a stick points a way, he means the foe who stands there
	for f in rm.enemies: if is_instance_valid(f): f.queue_free()
	rm.enemies.clear()
	await frames(3)
	var o := p.global_position
	var far := []
	for q in [Vector2(0, -260), Vector2(230, 40), Vector2(-120, 200)]:
		var f := rm.add_enemy("cursed_sentinel", o + q)
		f.asleep = false; f.health.max_health = 1e6; f.health.current = 1e6; f.set_physics_process(false)
		far.append(f)
	for q in [[Vector2(0.15, -1), 0], [Vector2(1, 0), 1], [Vector2(-0.4, 0.9), 2]]:
		stick(JOY_AXIS_RIGHT_X, q[0].x)
		stick(JOY_AXIS_RIGHT_Y, q[0].y)
		await frames(4)
		var to: Vector2 = WeaponController.center_of(far[q[1]]) - p.global_position
		check(p.facing.dot(to.normalized()) > 0.995, "the right stick %s finds the foe there" % q[0])
	stick(JOY_AXIS_RIGHT_X, 0.0)
	stick(JOY_AXIS_RIGHT_Y, 0.0)
	await frames(3)
	# a movement spell goes where he walks, not at the foe
	var jump: int = range(4).filter(func(i): return p.skills.def(i).get("tag", "") == "move")[0]
	p.skills.cd.clear()
	p.weapons.power = 100.0
	stick(JOY_AXIS_LEFT_X, -1.0)
	await frames(2)
	var from := p.global_position
	await pad([JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER][jump])
	await frames(24)
	stick(JOY_AXIS_LEFT_X, 0.0)
	check(p.global_position.x < from.x - 150.0 and absf(p.global_position.y - from.y) < 60.0, "a leap goes where the left stick points (%s)" % (p.global_position - from))
	await frames(20)
	# names of the buttons, for every make
	for q in [["Xbox Series X Controller", "X", "RT"], ["DualSense Wireless Controller", "Square", "R2"], ["PS4 Controller", "Square", "R2"], ["Sony Interactive Entertainment Wireless Controller", "Square", "R2"], ["Xbox Wireless Controller", "X", "RT"], ["8BitDo Pro 2", "X", "RT"]]:
		InputSetup.named(q[0])
		check(InputSetup.word("skill_1") == q[1] and InputSetup.word("attack") == q[2], "%s: %s and %s" % q)
	InputSetup.named("")
	# the chest under the pad: pages, the other half, wearing, breaking down
	g.go_hub()
	await frames(3)
	var dice := RandomNumberGenerator.new()
	for k in 150: Chest.put(g.save, ItemData.roll(dice, ["r_tyr", "h_ajax"][k % 2], k))
	g._on_interact("chest")
	await frames(3)
	var ui := g.screens.chest_ui
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(ui.page == 1 and on() != null and on().has_meta("item"), "the right shoulder turns the page, the focus on its first item")
	var n0: int = g.save.items.size()
	await pad(JOY_BUTTON_X)
	check(g.save.items.size() == n0 and ui.said.begins_with("Dismantle"), "X asks whether it is to be taken apart")
	await pad(JOY_BUTTON_X)
	check(g.save.items.size() == n0 - 1, "and pressed once more it does it")
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	check(ui.page == 0, "the left one turns back")
	await pad(JOY_BUTTON_A)
	check(not g.screens.open or g.screens._title == "Take off what you are wearing?" or ui.said.ends_with("is worn.") or ui.said.contains("is back"), "A wears it, or asks for which (%s)" % ui.said)
	if not ui.s.is_sheet or g.screens._box.find_children("*", "Button", true, false).any(func(b): return b.has_meta("slot")): await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_Y)
	check(ui.tab == "builds", "Y opens the wardrobe")
	await pad(JOY_BUTTON_B)
	check(not g.screens.open, "and B closes it")
	var ev := InputEventMouseMotion.new()
	ev.position = Vector2(300, 300); ev.relative = Vector2(20, 0)
	Input.parse_input_event(ev)
	await frames(2)
	check(not InputSetup.pad, "moving the mouse gives the aim back to it")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
