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

func trigger(ax: JoyAxis) -> void:
	stick(ax, 1.0)
	await frames(2)
	stick(ax, 0.0)
	await frames(2)

## What the bar at the foot of the screen says now: [button, words] each.
func bar() -> Array:
	var b: Array = g.screens.get_children().filter(func(c): return c is PadBar and not c.is_queued_for_deletion())
	return b[0].says.map(func(q): return [InputSetup.word(q[0]), q[1]]) if not b.is_empty() else []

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
	for id in ["gate", "altar", "paragon", "table", "chest", "cube", "ferryman", "veteran"]:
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
	# the altar: A on a place, A on a power, and back at the place; X empties it
	for id in ["t_beowulf", "r_draupnir"]: g.save.cube.own[id] = 1
	g.save.cube.on["knight"] = {"1": "t_beowulf"}
	g.save["class"] = "knight"
	g._on_interact("cube")
	await frames(3)
	g.screens._box.find_children("*", "Panel", true, false).filter(func(c): return c.get_meta("place", "") == "1")[0].grab_focus()
	await frames(2)
	var tells := bar()
	await pad(JOY_BUTTON_A)
	await frames(2)
	var here := [root.gui_get_focus_owner().get_meta("power", ""), Cube.on(g.save, "knight").size()]
	g.screens._box.find_children("*", "Button", true, false).filter(func(c): return c.get_meta("power", "") == "r_draupnir")[0].grab_focus()
	await pad(JOY_BUTTON_A)
	await frames(2)
	check(tells.any(func(q): return q[1] == "Choose a power for it") and tells.any(func(q): return q[1] == "Put it back") and here == ["t_beowulf", 1] and Cube.on(g.save, "knight") == {"1": "r_draupnir"} and root.gui_get_focus_owner().get_meta("place", "") == "1", "the altar: a place, then the power that goes there, and back at the place %s %s %s" % [tells, here, Cube.on(g.save, "knight")])
	await pad(JOY_BUTTON_X)
	await frames(2)
	check(Cube.on(g.save, "knight").is_empty(), "X puts it back")
	g.screens.close()
	await frames(2)
	# its other page: Y, a recipe, a thing; A asks and A does it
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
	await trigger(JOY_AXIS_TRIGGER_RIGHT)
	check(chest_.call()[0].get_meta("item") != first_, "the right trigger turns the page of his things")
	await trigger(JOY_AXIS_TRIGGER_LEFT)
	check(chest_.call()[0].get_meta("item") == first_, "the left one turns it back")
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.screens._title == "Dismantle", "the right shoulder goes on to the next tab")
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	check(g.screens._title == "The Altar of Powers" and g.screens._buttons().any(func(b): return b.has_meta("power")), "the left one back, twice")
	await pad(JOY_BUTTON_B)
	# every page: the bar says what the buttons do, the frame is there, and the signs stand at the tabs
	var mute := []
	for id in ["gate", "altar", "paragon", "table", "chest", "cube"]:
		g._on_interact(id)
		await frames(4)
		var says := bar()
		if id in ["table", "chest"] and not on().has_meta("item"): mute.append([id, "he does not begin on a thing"])
		if says.size() < 2 or says[0][0] != "A" or says[-1] != ["B", "Back"]: mute.append([id, says])
		var marks := g.screens.find_children("*", "Control", true, false).filter(func(c): return c is PadSign.Mark and c.is_visible_in_tree())
		if g.screens._tabs.size() > 1 and marks.size() < 2: mute.append([id, "no signs at its tabs"])
		await pad(JOY_BUTTON_B)
		await frames(2)
	check(mute.is_empty(), "every page says what the buttons do %s" % [mute])
	# the gate: one level with a trigger, ten with a shoulder
	g.save.rift_best = 40
	g.save.keystones = 2
	g._on_interact("gate")
	await frames(4)
	var level := func() -> int: return g.screens.find_children("*", "Label", true, false).filter(func(l): return l.text.begins_with("Level ") and not l.is_queued_for_deletion())[0].text.to_int()
	var from_: int = level.call()
	await trigger(JOY_AXIS_TRIGGER_LEFT)
	var one: int = level.call()
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	check(one == from_ - 1 and level.call() == one - 10, "the gate: a trigger goes down one level, a shoulder ten (%d, %d, %d)" % [from_, one, level.call()])
	stick(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await frames(70)
	stick(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await frames(2)
	check(level.call() > one - 7, "held, it goes on (%d)" % level.call())
	await pad(JOY_BUTTON_B)
	# opened with the left trigger itself, and the trigger held: the level stays
	g.hub.player.global_position = g.hub.spots.filter(func(s): return s.id == "gate")[0].pos
	await frames(4)
	stick(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await frames(60)
	check(g.screens.open and g.screens._title == "The Rift Gate" and level.call() == from_, "the trigger that opens the gate does not turn its level down as well (%d of %d)" % [level.call() if g.screens.open else -1, from_])
	stick(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await frames(3)
	await trigger(JOY_AXIS_TRIGGER_LEFT)
	check(level.call() == from_ - 1, "let go and pressed again it does")
	await pad(JOY_BUTTON_B)
	# a direction held runs on through his things; one short push is one step
	g._on_interact("chest")
	await frames(4)
	check(on() != null and on().has_meta("item"), "the chest: he stands on the first of his things")
	var at_ := on().global_position.x
	await pad(JOY_BUTTON_DPAD_RIGHT)
	var step := on().global_position.x - at_
	var ev_ := InputEventJoypadButton.new()
	ev_.button_index = JOY_BUTTON_DPAD_RIGHT
	ev_.pressed = true
	Input.parse_input_event(ev_)
	await frames(40)
	ev_ = ev_.duplicate()
	ev_.pressed = false
	Input.parse_input_event(ev_)
	await frames(2)
	check(step > 40.0 and step < 60.0 and on().global_position.x - at_ > step * 4.0, "one push is one step, held it runs on (%.0f, %.0f)" % [step, on().global_position.x - at_])
	# the list of sorts: B closes the list, not the page
	var sort: OptionButton = g.screens.find_children("*", "OptionButton", true, false).filter(func(b): return not b.is_queued_for_deletion())[0]
	sort.grab_focus()
	await pad(JOY_BUTTON_A)
	check(sort.get_popup().visible, "A opens the list of sorts")
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_B)
	check(g.screens.open and not sort.get_popup().visible, "B closes that list and nothing else")
	# what he takes off and what he puts on: he stays where he was
	for q in ["h_ajax", "t_achilles", "l_theseus"]:
		var u: String = Chest.put(g.save, ItemData.of(5, q))
		Chest.wear(g.save, g.save["class"], u, Chest.free_slot(g.save, g.save["class"], u))
	g.screens.chest_ui.show()
	await frames(3)
	var slot_: Control = g.screens._stands().filter(func(c): return c.get_meta("slot", "") == "legs")[0]
	slot_.grab_focus()
	await frames(2)
	check(bar()[0] == ["A", "Take it off"], "a thing he wears: the bar says so %s" % [bar()])
	await pad(JOY_BUTTON_A)
	await frames(3)
	check(not Chest.worn(g.save, g.save["class"]).has("legs") and root.gui_get_focus_owner() != null and root.gui_get_focus_owner().get_global_rect().get_center().distance_to(slot_.get_global_rect().get_center() if is_instance_valid(slot_) else Vector2(200, 400)) < 330.0, "taken off, and the frame stays near")
	await pad(JOY_BUTTON_B)
	# his spells: the signs of the pad on the bar, X lays one at once
	g._on_interact("altar")
	await frames(4)
	check(on() != null and on().has_meta("place_on"), "the spells: he stands on the place that is meant")
	var free_: Button = g.screens._buttons().filter(func(b): return b.has_meta("spell") and not b.has_meta("place_on") and not SkillsData.DASH.values().has(b.get_meta("spell")) and not b.get_meta("spell") in GemData.of(g.save, g.save["class"]).bar)[0]
	var id_: String = free_.get_meta("spell")
	free_.grab_focus()
	await frames(2)
	check(bar().has(["X", "Onto the bar"]), "a spell: X is said to lay it on the bar")
	await pad(JOY_BUTTON_X)
	await frames(2)
	check(GemData.of(g.save, g.save["class"]).bar[g.screens._place_on] == id_ and on() != null and on().get_meta("spell", "") == id_, "and does, and he still stands on it")
	await pad(JOY_BUTTON_B)
	# the lobby: A opens what he stands at
	g.hub.player.global_position = g.hub.spots.filter(func(s): return s.id == "chest")[0].pos
	await frames(4)
	await pad(JOY_BUTTON_A)
	await frames(2)
	check(g.screens.open and g.screens._title == "The Chest" and not g.hub.player.flying(), "in the lobby A opens what he stands at")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_START)
	check(g.screens.open and on() != null and on().text == "Resume", "Start opens the pause menu, on Resume")
	await pad(JOY_BUTTON_A)
	check(not g.screens.open, "A presses it")
	await frames(3)
	check(not g.hub.player.flying() and g.hub.player.dash_since > 5.0, "and he does not dash for it")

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
	check(p.global_position.x > at.x + 60.0 and absf(p.global_position.y - at.y) < 20.0, "the left stick walks him (%s in %s, %s)" % [(p.global_position - at).round(), rm.fd.name, rm.things.map(func(t): return [t.label, ((t.pos as Vector2) - at).round()]).slice(0, 4)])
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
	check(p.dash_since < 1.0 and p.skills.cd.has(p.skills.def(SkillsData.BAR).id), "A dashes")
	await frames(30)
	# the button that closes a screen is no order to him, however long it is held; pressed anew it is
	var cast_ := []
	var note_ := func(s: Dictionary) -> void: cast_.append(s.id)
	p.skills.cast_done.connect(note_)
	for q in [[JOY_BUTTON_B, 3], [JOY_BUTTON_B, 1], [JOY_BUTTON_B, 40]]:
		p.skills.cd.clear()
		p.weapons.power = 100.0
		await pad(JOY_BUTTON_BACK)
		await frames(3)
		check(g.screens.open, "the inventory is open")
		await pad(q[0], q[1])
		await frames(20)
		check(not g.screens.open and cast_.is_empty(), "B, held for %d pictures, closes it and casts nothing %s" % [q[1], cast_])
		cast_.clear()
	await pad(JOY_BUTTON_BACK)
	await frames(3)
	var hurt_ := p.health.current
	p.health.current = p.health.max_health * 0.3
	p.potion_cd = 0.0
	for down in [true, false]:      # another button still down as the screen closes: not that one either
		for b in ([JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_B] if down else [JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]):
			var e_ := InputEventJoypadButton.new()
			e_.button_index = b
			e_.pressed = down
			Input.parse_input_event(e_)
		await frames(8)
	check(not g.screens.open and cast_.is_empty() and p.potion_cd <= 0.0, "nor does what was held besides: no spell, no potion %s" % [cast_])
	p.health.current = hurt_
	p.skills.cd.clear()
	p.weapons.power = 100.0
	await pad(JOY_BUTTON_B)
	await frames(6)
	check(cast_ == [p.skills.bar[2]], "pressed again, B is his third spell %s" % [cast_])
	p.skills.cast_done.disconnect(note_)
	await frames(60)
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
	await frames(3)
	check(g.screens.is_sheet and on() != null and on().has_meta("item"), "Back opens the character sheet, on the first of his things")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_START)
	await frames(3)
	check(g.screens.open and on() != null and on().text == "Resume", "Start opens it too, on Resume")
	await pad(JOY_BUTTON_START)
	check(not g.screens.open, "and closes it")
	await pad(JOY_BUTTON_BACK)
	await frames(3)
	for f in rm.enemies: if is_instance_valid(f): f.asleep = true
	await pad(JOY_BUTTON_Y)
	await frames(2)
	check(g.screens._title == "Your spells" and on() != null, "Y: his spells")
	var spare: Button = g.screens._buttons().filter(func(b): return b.has_meta("spell") and not b.has_meta("place_on") and not SkillsData.DASH.values().has(b.get_meta("spell")) and not b.get_meta("spell") in p.skills.bar)[0]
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
	var jump := SkillsData.BAR
	p.skills.cd.clear()
	p.weapons.power = 100.0
	stick(JOY_AXIS_LEFT_X, -1.0)
	await frames(2)
	var from := p.global_position
	await pad([JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_A][jump])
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
	for k in 150: Chest.put(g.save, ItemData.roll(dice, ["r_tyr", "h_ajax"][k % 2]))
	g._on_interact("chest")
	await frames(3)
	var ui := g.screens.chest_ui
	await trigger(JOY_AXIS_TRIGGER_RIGHT)
	check(ui.page == 1 and on() != null and on().has_meta("item"), "the right trigger turns the page, the focus on its first item")
	var n0: int = g.save.items.size()
	await pad(JOY_BUTTON_X)
	check(g.save.items.size() == n0 and ui.said.begins_with("Dismantle"), "X asks whether it is to be taken apart")
	await pad(JOY_BUTTON_B)
	await frames(2)
	g._on_interact("chest")
	await frames(3)
	await trigger(JOY_AXIS_TRIGGER_RIGHT)
	await pad(JOY_BUTTON_X)
	check(g.save.items.size() == n0 and ui.said.begins_with("Dismantle"), "left and opened again, the old question is no yes: it asks anew")
	await pad(JOY_BUTTON_A)
	await frames(2)
	if g.screens._title == "Take off what you are wearing?": await pad(JOY_BUTTON_B)
	ui.show()
	await frames(2)
	(g.screens._buttons().filter(func(b): return b.has_meta("item") and not Chest.kept(g.save).has(b.get_meta("item")))[0] as Button).grab_focus()
	await pad(JOY_BUTTON_X)
	check(g.save.items.size() == n0, "nor after anything else he did there")
	await pad(JOY_BUTTON_X)
	check(g.save.items.size() == n0 - 1, "and pressed once more it does it")
	ui.page = 1
	ui.show()
	await frames(2)
	await trigger(JOY_AXIS_TRIGGER_LEFT)
	check(ui.page == 0, "the left one turns back")
	InputSetup.named("DualSense Wireless Controller")
	await frames(2)
	check(bar().any(func(q): return q[0] == "Cross") and bar()[-1] == ["Circle", "Back"], "on a PlayStation gamepad the bar speaks of crosses and circles %s" % [bar()])
	InputSetup.named("")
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
