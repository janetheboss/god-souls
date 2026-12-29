extends SceneTree
## Up to four in one rift: foes turn to whoever is nearest, each falls and rises by himself, and together they close it. (Over the network: test_net.gd)
var fails := 0
var run: RunController
var pilots: Array = []
func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1
func steps(n: int) -> void: for i in n: await physics_frame
func hero(i: int) -> Player: return run.party[i].p
func quiet() -> void:
	run.dropped = 99
	run.room.packs.clear()
	run.room.kill_all()
	run.room._strike_t = 1e9

func begin(level: int, classes: Array, sd: int = 1000) -> void:
	if run != null:
		run.queue_free()
		await process_frame
	pilots = classes.map(func(_c): return Pilot.new(true))
	run = RunController.new()
	root.add_child(run)
	run.auto_pick = true
	var save := SaveService.defaults()
	save["class"] = classes[0]
	run.start(save, classes[0], sd, level, [], 0 if level == 0 else -1, {}, range(1, classes.size()).map(func(i): return {"id": i, "save": SaveService.defaults().merged({"class": classes[i]}, true)}))
	for i in classes.size(): hero(i).pilot = pilots[i]
	await steps(3)

func _initialize() -> void:
	SaveService.path = "user://test_coop_%d.json" % OS.get_process_id()
	SaveService.reset()
	await process_frame
	await begin(30, ["knight"])
	var alone := [run.room.hp_scale, RiftData.life_of("boss", 30, {})]
	var four := ["knight", "hunter", "monk", "mage"]
	await begin(30, four)
	var rm := run.room
	check(rm.heroes.size() == 4 and Player.here.size() == 4 and range(4).all(func(i): return hero(i).weapons.cls == four[i] and hero(i).get_parent() == rm and hero(i).global_position.distance_to(rm.entry) < 90.0 and not rm.solid_at(hero(i).global_position)), "four go in, side by side, each as his class")
	check(is_equal_approx(rm.hp_scale, alone[0] * 2.5), "foes live two and a half times as long against four")
	# each his own controls
	quiet()
	rm.place_hero(rm.map.pos_of(rm.map.arena.get_center()))
	var was := range(4).map(func(i): return hero(i).global_position)
	pilots[2].held = {"move_right": 1.0}
	await steps(20)
	pilots[2].held = {}
	await steps(10)
	check(hero(2).global_position.x > was[2].x + 40.0 and [0, 1, 3].all(func(i): return hero(i).global_position.distance_to(was[i]) < 4.0), "one walks, the others stand")
	var casts := [0, 0, 0, 0]
	for i in 4: hero(i).skills.cast_done.connect(func(_s): casts[i] += 1)
	var dummy := rm.add_enemy("cursed_sentinel", hero(1).global_position + Vector2(90, 0))
	dummy.health.max_health = 1e12
	dummy.health.current = 1e12
	hero(1).weapons.power = 100.0
	pilots[1].held = {"skill_1": 1.0}
	await steps(4)
	pilots[1].held = {}
	await steps(50)
	check(casts[1] > 0 and casts[0] + casts[2] + casts[3] == 0, "one casts, the others do not %s" % [casts])
	# whom a foe goes for
	dummy.health.current = 0.001
	rm.kill_all()
	await steps(2)
	hero(0).global_position = rm.map.pos_of(rm.map.arena.get_center())
	for i in [1, 2, 3]: hero(i).global_position = hero(0).global_position + Vector2(-260 + 40 * i, 0)
	var foe := rm.add_enemy("cursed_sentinel", hero(0).global_position + Vector2(60, 0))
	foe.health.max_health = 1e12
	foe.health.current = 1e12
	foe.asleep = false
	await steps(3)
	check(foe.player_ref() == hero(0), "a foe goes for the nearest")
	hero(0).health._iframes = 0.0
	hero(0).health.take_damage(1e9)
	await steps(80)
	check(hero(0).health.is_dead() and foe.player_ref() != hero(0) and not run.over and run.rs.falls == 1, "he falls: it turns to another, the fight goes on")
	await steps(40)
	check(not hero(0).health.is_dead(), "and he rises again by himself")
	rm.kill_all()
	# all are struck by what falls on all of them
	for i in 4: hero(i).health.reset()
	for h in 4: hero(h).health._iframes = 0.0
	for i in 4: hero(i).global_position = hero(0).global_position + Vector2(20 * i, 0)
	AoeZone.spawn(rm, hero(0).global_position, 160.0, 0.1, 5.0, Color.RED)
	await steps(20)
	check(range(4).all(func(i): return hero(i).health.current < hero(i).health.max_health), "a blow on the floor strikes everybody who stands in it")
	# down, and the guardian
	quiet()
	run._advance()
	await steps(3)
	rm = run.room
	check(run.rs.floor_i == 1 and range(4).all(func(i): return hero(i).get_parent() == rm and hero(i).global_position.distance_to(rm.entry) < 90.0), "all of them come down")
	quiet()
	run.jump(run.plan[1].theme, true, "gate_warden")
	await steps(5)
	rm = run.room
	check(rm.boss != null and is_equal_approx(rm.boss.health.max_health, alone[1] * 2.5) and range(4).all(func(i): return rm.arena_rect().grow(40.0).has_point(hero(i).global_position)), "the guardian has life for four, and all stand before him")
	var ended := []
	run.finished.connect(func(ok, s): ended.append([ok, s]))
	var n := run.found.size()
	rm.boss.health.take_damage(1e15)
	await steps(30)
	check(ended.size() == 1 and ended[0][0] and ended[0][1].with == ["hunter", "monk", "mage"] and run.found.size() - n == RiftData.guardian_items(30), "he falls: closed together, and what fell for him is his own (%d)" % (run.found.size() - n))
	# a normal rift, played: all four go for whoever is there
	await begin(0, ["druid", "mage", "hunter", "monk"], 77)
	rm = run.room
	for i in 4: hero(i).health.god = true
	var t0 := Time.get_ticks_msec()
	var done := 0
	while Time.get_ticks_msec() - t0 < 45000 and done < 60 * 100:
		done += 1
		await physics_frame
		if done % 6 != 0: continue
		var to: Vector2 = rm.portal
		var bd := 1 << 30
		for pk in rm.packs:
			var left: bool = not pk.spawned or (pk.members as Array).any(func(m): return is_instance_valid(m))
			if left and rm.map.dist[rm.map._i(pk.cell)] < bd:
				bd = rm.map.dist[rm.map._i(pk.cell)]
				to = rm.map.pos_of(pk.cell)
		for i in 4:
			var h := hero(i)
			var way := rm.map.clear_line(h.global_position, to)
			var go := (to - h.global_position).normalized() if way else h.mover.towards(h, to)
			var near: bool = is_instance_valid(h.aimed) and h.aimed.global_position.distance_to(h.global_position) < 330.0
			pilots[i].held = {"attack": 1.0, "skill_%d" % (1 + (done / 30 + i) % 4): float(done % 12 == 0)} if near else {}
			if not near: pilots[i].held.merge({"move_right": maxf(go.x, 0.0), "move_left": maxf(-go.x, 0.0), "move_down": maxf(go.y, 0.0), "move_up": maxf(-go.y, 0.0)})
			pilots[i].held = pilots[i].held.duplicate()
			for k in pilots[i].held.keys(): if pilots[i].held[k] <= 0.01: pilots[i].held.erase(k)
	var took := (Time.get_ticks_msec() - t0) / float(done)
	check(run.rs.kills > 25, "together they fight their way: %d slain in %d s, %.1f ms a step" % [run.rs.kills, done / 60, took])
	run.queue_free()
	await process_frame
	check(Player.here.is_empty(), "and nobody is left behind when it is over")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

