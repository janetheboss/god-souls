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
	for id in RelicsData.all(): g.save.items[id] = 5
	for id in ["gate", "weapons", "tree", "table", "reliquary", "ferryman"]:
		g._on_interact(id)
		await frames(3)
		var first := on()
		check(first != null and g.screens.is_ancestor_of(first), "%s: a button has the focus" % id)
		if id != "weapons" and first != null:   # there the stick turns the weapons
			var moved := false
			for b in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT]:
				await pad(b)
				moved = moved or on() != first
			check(moved or g.screens._buttons().size() == 1, "%s: and the cross moves it" % id)
		await pad(JOY_BUTTON_B)
		check(not g.screens.open and not paused, "%s: B leaves" % id)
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
	await pad(JOY_BUTTON_RIGHT_SHOULDER, 20)
	check(e.health.current < 1e6, "the shoulder button strikes what he faces")
	stick(JOY_AXIS_RIGHT_X, -1.0)
	await frames(3)
	check(p.facing.x < -0.9, "the right stick turns his aim")
	stick(JOY_AXIS_RIGHT_X, 0.0)
	p.weapons.power = 100.0
	p.skills.cd.clear()
	await pad(JOY_BUTTON_DPAD_LEFT)
	check(p.skills.cd.size() > 0, "the cross casts")
	await frames(60)
	await pad(JOY_BUTTON_A, 1)
	check(p.is_dashing() or p.dash_cooldown_left > 0.0, "A dashes")
	await frames(30)
	g.run._lay(Loot.drop(rm, "r_tyr", ItemData.of(5), p.global_position, p.global_position))
	await frames(4)
	await pad(JOY_BUTTON_X)
	check(g.screens.open and on() != null, "X looks at what lies there, a button under the pad")
	await pad(JOY_BUTTON_A)
	await frames(2)
	check(g.run.rs.relics.values().has("r_tyr") and not g.screens.open, "and A takes it")
	await pad(JOY_BUTTON_BACK)
	check(g.screens.is_sheet and on() != null, "Back opens the character sheet")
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
