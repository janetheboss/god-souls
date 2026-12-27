extends SceneTree
## A stun takes everything: a foe loses the blow it was winding up and stands still, an elite's powers stop, and he himself can neither
## walk, strike, cast nor dash until it passes; and nobody can be kept stunned for ever.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_stun.gd

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func ticks(n: int) -> void:
	for i in n: await physics_frame

func key(action: String, down: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = down
	Input.parse_input_event(ev)

func _init() -> void:
	SaveService.path = "user://test_stun_save.json"
	SaveService.reset()
	await process_frame
	var g := Game.new()
	root.add_child(g)
	await process_frame
	g.go_hub()
	g.save["class"] = "knight"
	g.start_run()
	await ticks(3)
	var rm := g.run.room
	var p := g.run.player
	rm.packs.clear(); rm.kill_all(); rm._strike_t = 9999.0
	p.global_position = rm.map.pos_of(rm.map.arena.get_center())
	call_group("hazard", "queue_free")      # what burns in the floor is not the foe's blow
	await ticks(2)

	# a foe
	var e := rm.add_enemy("cursed_sentinel", p.global_position + Vector2(30, 0))
	e.asleep = false
	e.health.max_health = 1e6; e.health.current = 1e6
	for i in 200:
		await physics_frame
		if e.state == "tele": break
	check(e.state == "tele", "a foe winds up its blow")
	p.health.current = p.health.max_health
	e.stun(1.3)
	var was := e.global_position
	var held := true
	var n := 0
	while e.stun_t > 0.0 and n < 200:
		await physics_frame
		n += 1
		held = held and e.state != "tele" and e.velocity.length() < 1.0
	check(held and n > 60 and e.global_position.distance_to(was) < 1.0 and p.health.current == p.health.max_health, "stunned it stands still, and its blow never comes (%d ticks, moved %.1f, held %s, hurt %.0f)" % [n, e.global_position.distance_to(was), held, p.health.max_health - p.health.current])
	e.stun(1.3)
	check(e.stun_t <= 0.0, "and it is not stunned again at once")
	e.queue_free()

	# an elite's powers
	var el := rm.add_enemy("cursed_sentinel", p.global_position + Vector2(200, 0))
	el.elite = true; el.asleep = false
	el.health.max_health = 1e6; el.health.current = 1e6
	var kit := EliteKit.new()
	kit.powers.assign(["arcane"])
	el.kit = kit
	el.add_child(kit)
	kit._wheel = 2.0; kit._shot = 0.0
	kit._cd["arcane"] = 0.1
	el.stun(2.0)
	for q in rm.get_children(): if q is Projectile: q.queue_free()
	await ticks(40)
	check(el.stun_t > 0.0 and kit._wheel == 0.0 and not rm.get_children().any(func(c): return c is Projectile and c.hostile), "a stunned elite uses none of its powers")
	el.queue_free()

	# he himself
	p.health.god = true
	p.weapons._cd = 0.0
	await ticks(30)
	p.weapons.power = 100.0
	var at := p.global_position
	p.hinder("stun")
	check(p.stun_t > 0.5, "he is stunned")
	check(not p.try_dash(Vector2.RIGHT) and not p.weapons.press_primary(Vector2.RIGHT) and not p.skills.cast(0, Vector2(100, 0)), "he cannot dash, strike or cast")
	key("move_right", true)
	key("attack", true)
	var moved := 0.0
	var struck := false
	n = 0
	while p.stun_t > 0.0 and n < 200:
		await physics_frame
		n += 1
		if p.stun_t > 0.0:
			moved = maxf(moved, p.global_position.distance_to(at))
			struck = struck or p.weapons.anim > 0.0
	check(moved < 1.0 and n > 30 and not struck, "nor walk or strike, with the keys held down (%d ticks, %.1f px)" % [n, moved])
	await ticks(20)
	key("attack", false)
	check(p.weapons.anim > 0.0 or p.global_position.distance_to(at) > 5.0, "and he acts again the moment it passes")
	await ticks(20)
	key("move_right", false)
	p.hinder("stun")
	check(p.stun_t <= 0.0, "nothing stuns him again straight away")
	await ticks(int((Player.STUN_REST + 0.2) * 60))
	p.hinder("stun")
	check(p.stun_t > 0.0, "later it can")
	p.stun_t = 0.0
	p._stun_rest = 0.0
	p.mods.set_layer("t", {"free": 1.0})
	p.hinder("stun")
	check(p.stun_t <= 0.0, "whoever cannot be held cannot be stunned")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
