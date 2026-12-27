extends SceneTree
## The second move of every creature (FoeTricks), the pack that lies in wait, sizes by weight. Run: godot --headless --path . --script res://tests/test_tricks.gd
var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1
func steps(n: int) -> void: for i in n: await physics_frame
func _initialize() -> void:
	SaveService.path = "user://test_tricks_save.json"; SaveService.reset(); _go()

func _go() -> void:
	var g: Game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(g); await steps(3); g.go_hub(); await steps(3); g.start_run(0, [], 0); await steps(3)
	var run := g.run; var p := run.player; p.controls_enabled = false
	run.rng.seed = 5; run.jump(3); await steps(3)
	var rm := run.room; rm._strike_t = 9999.0; rm.packs.clear(); rm.kill_all(); await steps(2)
	for id: String in EnemiesData.ENEMIES: if not FoeTricks.OF.has(id) and id != "lantern_ghoul": check(false, "%s has no trick" % id)
	var at := rm.map.pos_of(rm.map.arena.get_center()); rm.place_hero(at)
	var far := {"wall": 200.0, "roll": 100.0, "howl": 250.0, "rock": 300.0, "frenzy": 200.0, "dig": 260.0, "shade": 220.0, "part": 100.0, "volley": 260.0}
	var known := {}
	for id: String in FoeTricks.OF:
		var what: String = FoeTricks.OF[id]
		if known.has(what) or what == "split": continue
		known[what] = id
		p.health.god = true
		var mates: Array = []
		if what == "howl": for k in 2: mates.append(rm.add_enemy(id, at + Vector2(250.0, 60.0 * (k + 1))))
		var e := rm.add_enemy(id, at + Vector2(far[what], 0.0)); await steps(2)
		for m in mates + [e]: m.cd = 99.0; m.trick_cd = 99.0
		if what == "frenzy": e.health.current = e.health.max_health * 0.3
		e.trick_cd = 0.0
		var was := e.global_position; var speed := e.def.speed as float
		await steps(2)
		var began := e.state.begins_with("t_") or what == "part"
		if what == "wall":
			var h := e.health.current; e.take_hit(10.0, p.global_position); var front := h - e.health.current
			h = e.health.current; e.take_hit(10.0, e.global_position + e.tele_dir * -80.0)
			check(front < 5.0 and h - e.health.current > 9.0, "%s: its guard turns %.0f of 10 from the front, nothing from behind" % [id, 10.0 - front])
		await steps(260)
		check(began and is_instance_valid(e) and not e.state.begins_with("t_") and e.visible and e.modulate.a == 1.0 and e.grown == 1.0 and e.is_in_group("damageable") and not e.health.invulnerable, "%s: %s begins, ends, and leaves it whole" % [id, what])
		match what:
			"frenzy": check(e.mad and (e.def.speed as float) > speed * 1.3, "nearly dead, it is quicker")
			"dig": check(e.global_position.distance_to(p.global_position) < 160.0, "it came up beside him (%.0f px)" % e.global_position.distance_to(p.global_position))
			"part": check(was.distance_to(p.global_position) < 120.0 and e.global_position.distance_to(p.global_position) > 150.0, "it got away from him")
		# begun again, and stunned in the middle of it
		if e.state == "move" and what != "part":
			rm.place_hero(at); e.global_position = at + Vector2(far[what], 0.0); e.mad = false; e._stun_rest = 0.0; e.cd = 99.0; e.trick_cd = 0.0
			await steps(10 if what == "roll" else (24 if what != "dig" else 40))
			var state := e.state; e.stun(0.3); await steps(2)
			check(state.begins_with("t_") and not e.state.begins_with("t_") and e.visible and e.modulate.a == 1.0 and e.grown == 1.0 and e.is_in_group("damageable") and not e.health.invulnerable, "%s: stunned in %s it is whole at once" % [id, state])
		rm.kill_all(); await steps(3); for z in get_nodes_in_group("hazard"): z.queue_free()
		rm.place_hero(at)
	check(known.size() == 9, "all nine tricks were seen (%s)" % str(known.keys()))
	# one that falls into two
	var s := rm.add_enemy("infernal_slime", at + Vector2(200, 0)); await steps(2); s.health.take_damage(1e9); await steps(3)
	var two: Array = rm.enemies.filter(func(x) -> bool: return is_instance_valid(x) and not x.health.is_dead())
	check(two.size() == 2 and two.all(func(x) -> bool: return x.uncounted and x.size_k < 0.7), "a slime falls into two small ones, worth nothing")
	for x in two: x.health.take_damage(1e9)
	await steps(3)
	check(rm.enemies.filter(func(x) -> bool: return is_instance_valid(x) and not x.health.is_dead()).is_empty(), "and those into none")
	# the pack that lies in wait
	run.rng.seed = 9; run.jump(1); await steps(3); rm = run.room; rm._strike_t = 9999.0
	var lying: Array = rm.packs.filter(func(k) -> bool: return k.waits)
	check(lying.size() > 0 and lying.size() < rm.packs.size() / 2, "%d of %d packs lie in wait" % [lying.size(), rm.packs.size()])
	var pk: Dictionary = lying[0]; rm._bring(pk); while (pk.members as Array).size() < (pk.foes as Array).size(): rm._bring(pk)
	check((pk.members as Array).all(func(m) -> bool: return not m.visible and not m.is_in_group("damageable")), "nobody sees them, and nothing strikes them")
	rm._wake(pk); await steps(90)
	check((pk.members as Array).all(func(m) -> bool: return is_instance_valid(m) and m.visible and m.is_in_group("damageable") and m.grown == 1.0 and not m.health.invulnerable), "woken, all of them are up within a second and a half")
	# sizes
	check(CreatureArt.stature(10.0, 0.6) < CreatureArt.HERO_PX * 0.7 and is_equal_approx(CreatureArt.stature(15.0, 0.6), CreatureArt.HERO_PX) and CreatureArt.stature(24.0, 0.6) > CreatureArt.HERO_PX * 1.6, "vermin at his knee, brutes far above him")
	SaveService.reset(); print("FAILURES: %d" % fails); quit(1 if fails > 0 else 0)
