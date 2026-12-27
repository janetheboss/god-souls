extends SceneTree
## The stones of a rift: two on every floor, each another, within reach and in nobody's way; each gives at a touch what it says, for half a minute, once.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/test_stones.gd

var fails := 0
var rc: RunController
var p: Player
var rm: Room

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n: await physics_frame

func foe(at: Vector2) -> Enemy:
	var e := rm.add_enemy("cursed_sentinel", at)
	e.health.max_health = 1e9
	e.health.current = 1e9
	e.def = e.def.duplicate()
	e.def["speed"] = 0.0
	e.cd = 9999.0
	e.asleep = false
	return e

func _init() -> void:
	SaveService.path = "user://test_stones_save.json"
	SaveService.reset()
	await process_frame
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), "druid", 5, 20)
	p = rc.player
	var bad := []
	var kinds := {}
	for theme in FloorsData.FLOORS.size():
		for k in 2:
			rc.jump(theme)
			var r := rc.room
			var them := r.things.filter(func(t): return t.has("boon"))
			var where := "%s: " % r.fd.name
			if them.size() != 2 or r.stones.size() != 2: bad.append(where + "%d stones" % them.size())
			elif them[0].boon == them[1].boon: bad.append(where + "twice the same")
			for t in them:
				kinds[t.boon] = true
				var c := r.map.cell_of(t.pos)
				if r.map.solid_at(t.pos) or r.map.dist[r.map._i(c)] < 0: bad.append(where + "one stands in the rock")
				if (t.pos as Vector2).distance_to(r.shrine_at) < 400.0 or r.hazards.any(func(h): return (h.rect as Rect2).grow(60.0).has_point(t.pos)): bad.append(where + "one stands by the shrine or in a pool")
				if (t.label as String).length() > 52: bad.append(where + "too long: " + t.label)
	check(bad.is_empty() and kinds.size() == Boons.KINDS.size(), "two stones on every floor of every kind, each another, each within reach %s" % [bad.slice(0, 6)])
	rm = rc.room
	rm.packs.clear()
	rm.kill_all()
	rm._strike_t = 9999.0
	p.global_position = rm.map.pos_of(rm.map.arena.get_center())
	await frames(4)
	# the trunk of the Burning Tree: he comes round it even when he walks straight at it, a leap passes it, and its shaders are sound
	var tree_was := rm.shrine_at
	rm.shrine_at = p.global_position
	p.global_position += Vector2(100, 1)
	Input.action_press("move_left")
	var least := 999.0
	for i in 60:
		await physics_frame
		least = minf(least, p.global_position.distance_to(rm.shrine_at))
	Input.action_release("move_left")
	check(least > Room.TRUNK - 12.0 and p.global_position.x < rm.shrine_at.x - 40.0, "round the tree, not through it (%.0f, %s)" % [least, p.global_position - rm.shrine_at])
	p.global_position = rm.shrine_at + Vector2(5, 0)
	p.collision_mask = 8
	rm._round_the_trunk()
	check(p.global_position.distance_to(rm.shrine_at) < 6.0, "in a leap he passes it")
	p.collision_mask = 1
	rm.shrine_at = tree_was
	p.global_position = rm.map.pos_of(rm.map.arena.get_center())
	check(Auras.tree().size() == 2 and Auras.tree().all(func(q): return (q[0] as Mesh).get_surface_count() == 1) and (Auras.tree()[0][1].shader as Shader).get_shader_uniform_list().size() == 3, "the tree has its wood, its leaves and its bark")
	# every find has a body of its own: no orb is a plain ball of glass any more
	var orbs := RelicsData.all().keys().filter(func(id): return RelicsData.get_def(id).get("weapon", "") == "orb" and RelicsData.get_def(id).kind == "weapon")
	var poor := []
	for id in orbs:
		var it := Auras.thing(id)
		var parts := it.find_children("*", "MeshInstance3D", true, false) if it != null else []
		if parts.is_empty() or (parts[0].mesh as Mesh).get_surface_count() < 3 or parts[0].mesh is SphereMesh: poor.append(id)
		if it != null: it.free()
	check(orbs.size() == 9 and poor.is_empty(), "each of the nine orbs is a thing of its own %s" % [poor])
	check(RelicsData.all().keys().filter(func(id): return Auras._rows().get(id, []).is_empty()).is_empty(), "and nothing falls that has no body")
	await frames(4)
	var thing: Dictionary = rm.things.filter(func(t): return t.has("boon"))[0]
	rm.use(thing)
	check(p.boons.left.size() == 1 and p.boons.left.has(thing.boon) and not rm.things.has(thing) and p.legend.clocks().any(func(c): return c[0] == Boons.KINDS[thing.boon].word), "a touch, and he has it, and the screen counts it down (%s)" % thing.label)
	rm.use(thing)
	check(p.boons.left.size() == 1, "once only")
	p.boons.clear()
	check(p.boons.left.is_empty() and p.mods.layer("boon_wind").is_empty(), "taken back, nothing is left")
	# wrath
	var e := foe(p.global_position + Vector2(70, 0))
	var hits := []
	for with in [false, true]:
		if with: p.boons.give("wrath")
		e.health.current = 1e9
		p.mods.set_layer("test", {"crit": -5.0})
		p.weapons._hit(e, 10.0, p.global_position)
		p.weapons.hit_with(e, 10.0, p.global_position, "fireball")
		hits.append(1e9 - e.health.current)
	check(is_equal_approx(hits[1], hits[0] * Boons.TIMES), "wrath: all his blows strike three times as hard (%.0f, before %.0f)" % [hits[1], hits[0]])
	p.boons.clear()
	# storm: he stands still
	await frames(5)
	e.health.current = 1e9
	await frames(60)
	var idle := 1e9 - e.health.current
	p.boons.give("storm")
	e.health.current = 1e9
	await frames(60)
	check(idle == 0.0 and 1e9 - e.health.current > 0.0, "storm: lightning strikes whoever is near (%.0f in a second)" % (1e9 - e.health.current))
	p.boons.clear()
	# spring
	p.weapons.power = 5.0
	p.skills.cd[p.skills.bar[1]] = 8.0
	p.boons.give("spring")
	await frames(60)
	check(p.weapons.power == WeaponController.POWER_MAX and absf((p.skills.cd[p.skills.bar[1]] as float) - 4.0) < 0.2, "spring: his %s is always full, and what cools down does so four times as fast (%.1f s left of 8 after one)" % [ClassData.fuel.name, p.skills.cd[p.skills.bar[1]]])
	p.boons.clear()
	# mountain
	p.health.reset()
	p.health.god = false
	var life := p.health.current
	p.boons.give("mountain")
	await frames(3)
	for i in 20:
		p.hurt(30.0, p.global_position + Vector2(20, 0))
		await frames(2)
	var kept := p.health.current == life
	p.boons.clear()
	await frames(30)
	p.hurt(30.0, p.global_position + Vector2(20, 0))
	check(kept and p.health.current < life, "mountain: nothing hurts him, and afterwards it does again")
	p.health.reset()
	# wind, and its time
	var slow := p.move_speed()
	p.boons.give("wind")
	check(p.move_speed() > slow * 1.4 and p.mods.total("attack_speed") >= 0.4, "wind: he runs far faster (%.0f, before %.0f)" % [p.move_speed(), slow])
	await frames(int((Boons.SEC - 1.0) * 60.0))
	var still := p.boons.left.has("wind")
	await frames(70)
	check(still and p.boons.left.is_empty() and is_equal_approx(p.move_speed(), slow), "and after half a minute it is over")
	# it goes with him to the next floor, not into the next life
	p.boons.give("wrath")
	rc._advance()
	await frames(3)
	check(rc.room != rm and p.boons.left.has("wrath"), "it goes with him to the next floor")
	p.health.take_damage(1e9)
	await frames(3)
	check(p.boons.left.is_empty(), "and ends with him")
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
