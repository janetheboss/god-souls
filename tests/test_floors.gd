extends SceneTree
## Down and up again: every floor stands as he left it, with those he left alive, what he has seen of it and its tree; the bar is the rift's; and so it is after a while in the town.

var fails := 0
var g: Game
func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1
func steps(n: int) -> void: for i in n: await physics_frame
func gate(what: String) -> Dictionary:
	for t in g.run.room.things: if t.has(what): return t
	return {}
func go(what: String) -> void:
	g.run.room.use(gate(what))
	await steps(4)
	g.run.player.health.god = true
	g.run.dropped = 99
	g.run.room._strike_t = 9999.0
func living() -> Array:
	var out := g.run.room.enemies.filter(func(e): return is_instance_valid(e) and not e.health.is_dead()).map(func(e): return [e.def_id, e.kind, roundi(e.health.current), roundi(e.health.max_health), snappedf(e.points, 0.01)])
	out.sort()
	return out
func seen() -> int:
	var n := 0
	var im := g.run.room.fog
	for y in im.get_height(): for x in im.get_width(): n += int(im.get_pixel(x, y).a > 0.0)
	return n

func _initialize() -> void:
	SaveService.path = "user://test_floors_%d.json" % OS.get_process_id()
	SaveService.reset()
	await process_frame
	g = Game.new()
	root.add_child(g)
	await steps(3)
	g.go_hub()
	await steps(3)
	g.start_run(0, [], 0)
	await steps(3)
	var run := g.run
	run.auto_pick = true
	run.player.health.god = true
	run.player.controls_enabled = false
	run.room._strike_t = 9999.0
	check(gate("back").is_empty() and not gate("way").is_empty(), "from the first floor there is only a way down")
	# he walks about, slays some, hurts one, asks the tree
	var rm := run.room
	var first: Dictionary = rm.packs[0]
	rm.place_hero(rm.map.pos_of(first.cell))
	while first.members.size() < first.foes.size(): await steps(2)
	await steps(30)
	(first.members[0] as Enemy).health.take_damage(1e9)
	(first.members[1] as Enemy).health.take_damage((first.members[1] as Enemy).health.max_health * 0.5)
	for t in rm.things.duplicate(): if t.has("sign"): rm.use(t)
	await steps(5)
	for e in rm.enemies: e.set_physics_process(false)
	await steps(2)
	var was := living()
	var bar := rm.progress
	var fog := seen()
	var seed1: int = run.plan[0].seed
	check(was.size() >= 3 and bar > 0.0 and rm.asked, "one slain, one hurt, the tree asked (%d left, bar %.4f)" % [was.size(), bar])
	await go("way")
	check(run.rs.floor_i == 1 and not gate("back").is_empty() and gate("back").label == "Back to floor 1" and gate("back").pos.distance_to(run.player.global_position) > 84.0, "a floor down, a way leads back up")
	var n2 := run.room.packs.size()
	await go("back")
	rm = run.room
	check(run.rs.floor_i == 0 and int(rm.def.seed) == seed1, "back on the first")
	var now := living()
	check(was.all(func(f): return now.count(f) >= was.count(f)), "they are there as he left them (%d; now %d)" % [was.size(), now.size()])
	check(is_equal_approx(rm.progress, bar), "the bar goes on (%.4f)" % rm.progress)
	check(rm.asked and not rm.things.any(func(t): return t.has("sign")), "its tree has answered him already")
	check(seen() >= fog, "and he knows the way (%d cells seen, %d before)" % [seen(), fog])
	check(run.player.global_position.distance_to(rm.portal) < 220.0 and not rm.solid_at(run.player.global_position), "he comes out where the way down is (%.0f px)" % run.player.global_position.distance_to(rm.portal))
	rm.kill_all()
	await steps(3)
	var left := rm.packs.filter(func(pk): return not pk.spawned).size()
	# down, down, into the town, back, and up twice
	await go("way")
	check(run.rs.floor_i == 1 and run.room.packs.size() == n2, "down again")
	await go("way")
	g.leave_run()
	await steps(4)
	check(g.hub != null, "a while in the town")
	g._on_interact("back")
	await steps(4)
	run = g.run
	run.auto_pick = true
	run.player.health.god = true
	run.player.controls_enabled = false
	check(run.rs.floor_i == 2, "and into the rift where he left it")
	await go("back")
	await go("back")
	rm = run.room
	check(run.rs.floor_i == 0 and living().size() <= 14 and rm.packs.filter(func(pk): return not pk.spawned).size() <= left and rm.asked, "the first floor is still as he left it: %d awake, %d packs he has not met" % [living().size(), left])
	# nobody leaves once the guardian comes
	rm.fill_bar()
	await steps(2)
	check(gate("way").is_empty() and gate("back").is_empty(), "the bar is full: no way leads on, and none back")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
