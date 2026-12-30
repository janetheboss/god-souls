extends SceneTree
## The hero driven as a player drives him: real mouse buttons, a real cursor and real keys, in a rift and in the lobby.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_controls.gd

var fails := 0
var g: Game
var at := Vector2.ZERO            ## the cursor, in the world

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func hero() -> Player:
	return g.run.player if g.run != null else g.hub.player

## The cursor is held over a place in the world while the camera moves.
func frames(n: int) -> void:
	for i in n:
		_point()
		await physics_frame
		await process_frame

func _point() -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_canvas_transform() * at
	ev.position = root.get_final_transform() * ev.position
	ev.global_position = ev.position
	Input.parse_input_event(ev)

func button(b: MouseButton, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = b
	ev.pressed = down
	ev.position = root.get_canvas_transform() * at
	Input.parse_input_event(ev)

func click(b: MouseButton, where: Vector2) -> void:
	at = where
	await frames(2)
	button(b, true)
	await frames(2)
	button(b, false)
	await frames(1)

func key(k: Key, hold: int = 2) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		ev.pressed = down
		Input.parse_input_event(ev)
		await frames(hold if down else 1)

func arrive(to: Vector2, most: int) -> int:
	for i in most:
		await frames(1)
		if hero().global_position.distance_to(to) < 24.0:
			return i
	return -1

func _init() -> void:
	SaveService.path = "user://test_controls_save.json"
	SaveService.reset()
	g = Game.new()
	root.add_child(g)
	await process_frame
	g.go_hub()
	await frames(3)
	# --- the lobby
	var p := hero()
	p.global_position = Hub.START
	at = Hub.START + Vector2(-240, 60)
	await frames(2)
	check(p.cursor().distance_to(at) < 3.0, "the cursor is where the mouse is (%s)" % p.cursor())
	var there_ := at
	await click(MOUSE_BUTTON_RIGHT, there_)
	check(await arrive(there_, 90) >= 0, "one right click walks him there")
	await frames(20)
	check(p.velocity.length() < 20.0 and not p.mover.active, "and he stops")
	var stood := p.global_position
	for k in [KEY_W, KEY_A]:      # (S opens his spells)
		await key(k, 6)
	check(p.global_position.distance_to(stood) < 60.0 or p.skills.cd.size() > 0, "the old walking keys walk no more")
	p.global_position = (Hub.AT.keeper as Vector2) + Vector2(-330, -60)
	await frames(60)
	await click(MOUSE_BUTTON_RIGHT, (Hub.AT.keeper as Vector2) + Vector2(0, -60))
	for i in 200:
		await frames(1)
		if g.screens.open: break
	check(g.screens.open and g.screens._box != null, "a click on the Keeper walks up to them and talks")
	button(MOUSE_BUTTON_LEFT, true)
	await frames(2)
	g.screens.close()
	await frames(10)
	check(p.weapons.anim <= 0.0 and p.weapons._cd <= 0.0, "the click that closes a screen strikes nothing")
	button(MOUSE_BUTTON_LEFT, false)
	await frames(2)
	await click(MOUSE_BUTTON_LEFT, p.global_position + Vector2(-60, -90))
	check(p.weapons._cd > 0.0 or p.weapons.anim > 0.0, "the next one does")
	# --- a rift
	g.start_run()
	await frames(3)
	var run := g.run
	p = hero()
	p.health.god = true
	var bad := 0
	var walks := 0
	for theme in [0, 3, 4, 0, 3, 4]:
		if walks >= 9: break      # maps are random: now and then three of them hold too few walks round rock
		run.jump(theme)
		var rm := run.room
		rm.packs.clear()
		rm._strike_t = 99999.0
		rm.things.clear()      # a click on the stairs would lead him away, and a pool in his way slow him
		rm.hazards.clear()
		var rng := RandomNumberGenerator.new()
		rng.seed = theme + 1
		var cells := rm.map.spots(rng, 5.0, 40)
		var tried := 0
		for a in cells:
			for b in cells:
				var pa := rm.map.pos_of(a)
				var pb := rm.map.pos_of(b)
				if tried >= 4 or pa.distance_to(pb) > 620.0 or pa.distance_to(pb) < 300.0 or rm.map.clear_line(pa, pb):
					continue
				var steps := rm.map.flow_from(b, 60)[rm.map._i(a)]
				if steps < 0 or steps > 22:
					continue
				tried += 1
				walks += 1
				rm.place_hero(pa)
				at = pb
				await frames(40)   # the camera settles
				await click(MOUSE_BUTTON_RIGHT, pb)
				var told := p.mover.goal
				if told.distance_to(pb) > 90.0 or await arrive(told, 60 + steps * 18) < 0:
					bad += 1
					print("  lost: theme %d, told %s, asked %s, stands at %s, cell value %s" % [theme, told, pb, p.global_position, rm.map.flow_from(rm.map.cell_of(told), 90)[rm.map._i(rm.map.cell_of(p.global_position))]])
	check(walks >= 9 and bad == 0, "he finds his way round rock (%d walks, %d failed)" % [walks, bad])
	var rm := run.room
	rm.place_hero(rm.map.pos_of(rm.map.arena.get_center()))
	var c := p.global_position
	await click(MOUSE_BUTTON_RIGHT, c + Vector2(200, 0))
	await frames(8)
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_SPACE
	ev.pressed = true
	p.equip("monk")      # (his dash is a kick; the knight's is a horse)
	at = p.global_position + Vector2(0, 200)
	await frames(1)
	Input.parse_input_event(ev)
	await frames(1)
	check(p.flying() and not p.mover.active and absf(p.facing.y) > 0.8, "space dashes toward the cursor and forgets the walk")
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await frames(30)
	# after a dash he sprints, as long as he keeps moving
	var pace := func() -> float: return p.velocity.length()
	rm.place_hero(c)
	at = c + Vector2(260, 0)
	button(MOUSE_BUTTON_RIGHT, true)
	for i in 14:
		at = p.global_position + Vector2(260, 0)
		await frames(1)
	var walk: float = pace.call()
	p.skills.cd.clear()
	Input.parse_input_event(ev)
	for i in 30:
		at = p.global_position + Vector2(-260 if i > 12 else 260, 0)
		await frames(1)
	Input.parse_input_event(up)
	check(not p.flying() and walk > 100.0 and pace.call() > walk * 1.4, "after a dash he runs on much faster, round a turn too (%d, before %d)" % [pace.call(), walk])
	button(MOUSE_BUTTON_RIGHT, false)
	p.mover.clear()
	await frames(40)
	check(p._sprint <= 0.0 and pace.call() < 5.0, "standing still ends it")
	button(MOUSE_BUTTON_RIGHT, true)
	for i in 14:
		at = p.global_position + Vector2(260, 0)
		await frames(1)
	check(absf(pace.call() - walk) < 20.0, "and then he walks as before")
	p.skills.cd.clear()
	Input.parse_input_event(ev)
	await frames(14)
	Input.parse_input_event(up)
	var ran := p._sprint > 0.0
	button(MOUSE_BUTTON_RIGHT, false)
	p.mover.clear()
	var stand := InputEventKey.new()
	stand.physical_keycode = KEY_SHIFT
	stand.pressed = true
	Input.parse_input_event(stand)
	button(MOUSE_BUTTON_LEFT, true)
	await frames(3)
	check(ran and p._sprint <= 0.0, "a blow ends it")
	p.skills.cd[SkillsData.DASH.monk] = 1.0
	button(MOUSE_BUTTON_LEFT, false)
	var stand_up := stand.duplicate()
	stand_up.pressed = false
	Input.parse_input_event(stand_up)
	p.mover.clear()
	Input.parse_input_event(ev)
	await frames(2)
	Input.parse_input_event(up)
	check(not p.flying() and p._sprint > 0.0, "too soon for a dash he sprints all the same")
	p.equip("knight")
	await frames(30)
	# loot
	rm.place_hero(c)
	run.bag.clear()
	run._lay(Loot.drop(rm, "a_gorgon", ItemData.roll(run.rng, "a_gorgon"), c, c + Vector2(260, 60)))
	await click(MOUSE_BUTTON_RIGHT, c + Vector2(260, 60))
	for i in 120:
		await frames(1)
		if not run.bag.is_empty(): break
	check(run.bag.size() == 1 and run.bag[0].id == "a_gorgon" and not g.screens.open and p.global_position.distance_to(c + Vector2(260, 60)) < 95.0, "a click on an item walks up, and it is his")
	await frames(3)
	# a foe out of reach
	rm.place_hero(c)
	var e := rm.add_enemy("cursed_sentinel", c + Vector2(330, 0))
	e.def = e.def.duplicate()
	e.def["speed"] = 0.0
	e.cd = 9999.0
	e.health.max_health = 1e6
	e.health.current = 1e6
	at = WeaponController.center_of(e)
	await frames(2)
	button(MOUSE_BUTTON_LEFT, true)
	await frames(70)
	check(e.health.current < 1e6 and p.global_position.distance_to(c) > 120.0, "the left button on a far foe runs him up and strikes")
	var lost := e.health.current
	button(MOUSE_BUTTON_RIGHT, true)
	at = c + Vector2(-200, 0)
	var from := p.global_position
	await frames(30)
	check(p.global_position.distance_to(from) > 75.0, "walking wins over striking when both are held: he is off at once (%.0f px)" % p.global_position.distance_to(from))
	button(MOUSE_BUTTON_RIGHT, false)
	button(MOUSE_BUTTON_LEFT, false)
	await frames(20)
	# keys
	at = p.global_position + Vector2(120, 0)
	p.weapons.power = 100.0
	p.skills.cd.clear()
	await key(KEY_Q)
	check(p.skills.cd.get(p.skills.bar[0], 0.0) > 0.0, "Q casts the first ability")
	p.health.current = 20.0
	await key(KEY_D)
	check(p.health.current >= 78.0 and p.potion_cd > 19.0, "D drinks: 60%% of his life (%.0f)" % p.health.current)
	p.health.current = 20.0
	await key(KEY_D)
	check(p.health.current < 30.0, "and not again before it is ready")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
