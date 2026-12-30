extends SceneTree
## The settings: keys and buttons that are laid elsewhere stay there, for every new hero, in the save, and in a new game; the picture and the words do what is chosen.
var g: Game
var fails := 0
func check(ok: bool, what: String) -> void:
	if not ok: fails += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
func frames(n: int) -> void:
	for i in n: await process_frame
func buttons() -> Array: return g.screens._buttons()
func mark(m: String) -> Button: return buttons().filter(func(b): return b.get_meta("mark", "") == m)[0]
func key(code: Key) -> void:
	for on in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.pressed = on
		Input.parse_input_event(e)
		await frames(2)
func pad(b: JoyButton) -> void:
	for on in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = on
		Input.parse_input_event(e)
		await frames(2)
func has_key(action: String, code: Key) -> bool: return InputMap.action_get_events(action).any(func(e): return e is InputEventKey and e.physical_keycode == code)
func has_pad(action: String, b: JoyButton) -> bool: return InputMap.action_get_events(action).any(func(e): return e is InputEventJoypadButton and e.button_index == b)
func wrong() -> Array:
	var out := []
	for l in g.screens._box.find_children("*", "Label", true, false):
		if not l.is_queued_for_deletion() and l.is_visible_in_tree() and (l.get_line_count() > l.get_visible_line_count() or l.clip_text and l.get_minimum_size().x > l.size.x + 1.0): out.append(l.text.left(40))
	for c in g.screens._box.find_children("*", "Control", true, false):
		if c.is_queued_for_deletion() or not c.is_visible_in_tree(): continue
		var pane: Node = c.get_parent()
		while pane != null and not pane.has_meta("pane"): pane = pane.get_parent()
		if pane is Control and not (pane as Control).get_global_rect().grow(1.5).encloses(c.get_global_rect()): out.append("%s %s out of its pane" % [c.get_class(), c.get_global_rect()])
	return out

func _init() -> void: _run.call_deferred()
func _run() -> void:
	SaveService.path = "user://test_settings_%d.json" % OS.get_process_id()
	SaveService.reset()
	await process_frame
	g = Game.new()
	root.add_child(g)
	await frames(3)
	check(g.save.settings.quality == 2 and g.save.settings.text == 1.0 and g.save.settings.shake == 1.0 and Looks.shadowed() == Stage.SHADOWED, "at first all is as the game was made")
	g.go_hub()
	await frames(3)
	var open := func(leaf: String) -> void: g.screens.settings(g.save, g.screens.close, leaf)
	# every leaf, at every size of the text
	for size in Looks.TEXT:
		g.save.settings.text = size[0]
		Looks.apply(g.save.settings, self)
		for leaf in ["sound", "picture", "words", "keys"]:
			open.call(leaf)
			await frames(3)
			check(wrong().is_empty(), "%s, %s text: everything in its field %s" % [leaf, size[1], wrong().slice(0, 4)])
	g.save.settings.text = 1.0
	Looks.apply(g.save.settings, self)
	# a key
	open.call("keys")
	await frames(2)
	mark("skill_1 false").pressed.emit()
	await frames(2)
	check(mark("skill_1 false").text == "Press a key", "the field waits for a key")
	OS.delay_msec(220)
	await key(KEY_1)
	check(has_key("skill_1", KEY_1) and not has_key("skill_1", KEY_Q) and InputSetup.word("skill_1") == "1" and mark("skill_1 false").text == "1", "the first spell lies on 1, and says so")
	mark("dash false").pressed.emit()
	OS.delay_msec(220)
	await key(KEY_W)
	check(has_key("dash", KEY_W) and has_key("skill_2", KEY_SPACE) and not has_key("skill_2", KEY_W), "what lay there takes its place: dash W, second spell Space")
	mark("potion false").pressed.emit()
	OS.delay_msec(220)
	await key(KEY_ESCAPE)
	check(g.screens.open and g.screens._title == "Settings" and has_key("potion", KEY_D), "Esc leaves it as it was, and the page open")
	mark("attack true").pressed.emit()
	OS.delay_msec(220)
	await pad(JOY_BUTTON_X)
	check(has_pad("attack", JOY_BUTTON_X) and not has_pad("skill_1", JOY_BUTTON_X) and InputMap.action_get_events("skill_1").any(func(e): return e is InputEventJoypadMotion and e.axis == JOY_AXIS_TRIGGER_RIGHT), "gamepad: strike on X, the first spell on the right trigger")
	mark("reload true").pressed.emit()
	OS.delay_msec(220)
	await pad(JOY_BUTTON_DPAD_UP)
	check(has_pad("reload", JOY_BUTTON_DPAD_UP) and not has_pad("interact", JOY_BUTTON_DPAD_UP), "up on the cross picks up no longer when something else lies there")
	check(InputMap.action_get_events("ui_accept").any(func(e): return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A) and has_key("pause", KEY_ESCAPE), "menus and Esc are as ever")
	g.screens.close()
	# a new hero does not bring the old keys back
	var p := Player.new()
	root.add_child(p)
	await frames(2)
	check(has_key("dash", KEY_W) and not has_key("dash", KEY_SPACE), "every new hero leaves them where they are")
	p.queue_free()
	# in the fight
	g.hub.player.equip("monk")
	g.hub.player.skills.cd.clear()
	await key(KEY_W)
	await physics_frame
	check(g.hub.player.dash_since < 1.0, "the new key dashes")
	# saved, read, a new game
	g.save.settings.shake = 0.0
	g.save.settings.quality = 0
	SaveService.save_data(g.save)
	var again := SaveService.load_data()
	check(again.settings.keys == g.save.settings.keys and again.settings.pads == g.save.settings.pads and again.settings.quality == 0 and again.settings.shake == 0.0, "all of it is in the save")
	g._new_game("mage")
	await frames(2)
	check(g.save.settings.keys == again.settings.keys and g.save.items.is_empty(), "a new game keeps his settings, and nothing else")
	Looks.apply(g.save.settings, self)
	var cam := g.get_viewport().get_camera_2d()
	cam.remove_meta("shake_tw") if cam.has_meta("shake_tw") else null
	Fx.shake(g.hub.player, 20.0)
	check(not cam.has_meta("shake_tw"), "no shaking at none")
	check(Looks.shadowed() == 0, "low quality: no torch throws a shadow")
	# nonsense in a save
	var bad := Looks.clean({"text": 99, "quality": -4, "window": 8, "sharp": 0.0})
	check(bad.text == 1.3 and bad.quality == 0 and bad.window == 2 and bad.sharp == 0.5, "nonsense becomes the nearest there is")
	check(InputSetup.clean({"dash": "k81", "nope": "k5", "attack": 7}, false).is_empty() and InputSetup.clean({"dash": "k49"}, false) == {"dash": "k49"} and InputSetup.clean({"dash": "RT"}, true).is_empty(), "two on one key: as it was at first")
	InputSetup.apply({})
	Looks.take(Looks.REST)
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails else 0)
