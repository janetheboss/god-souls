extends SceneTree
## The ground breaks open where he stands when the bar is full: on every kind of floor, from wide halls to the narrowest passage, the boss gets a whole stage,
## nobody can leave it, nothing stands in it, and when he is dead the way back is open.
## Run: godot --headless --fixed-fps 60 --path . -s tests/test_rising.gd -- <cave|dungeon|open|city|isles|warren|stacks|rules>

var fails := 0
var rc: RunController

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func frames(n: int) -> void:
	for i in n: await physics_frame

func _start(level: int) -> void:
	if rc != null:
		rc.queue_free()
		await process_frame
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), "druid", 21, level)
	rc.player.controls_enabled = false
	rc.player.health.god = true

## What really stops a body, against what the grid says should.
func _rock_right(rm: Room) -> bool:
	var there := []
	for n in rm.get_children():
		if n is StaticBody2D and not n.is_queued_for_deletion() and (n as StaticBody2D).collision_layer != 0:
			for c in n.get_children(): if (c as CollisionShape2D).shape is ConvexPolygonShape2D: there.append(str(((c as CollisionShape2D).shape as ConvexPolygonShape2D).points))
	var want := []
	for list in rm.map.wall_polygons().values(): for poly in list:
		var sh := ConvexPolygonShape2D.new()
		sh.points = poly
		want.append(str(sh.points))
	there.sort()
	want.sort()
	return there == want

func _wait(rm: Room) -> int:
	for i in 600:
		if rm.state != "rising": return i
		await physics_frame
	return 600

func _init() -> void:
	var part: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "rules"
	SaveService.path = "user://test_rising_%s_%d.json" % [part, OS.get_process_id()]
	SaveService.reset()
	await process_frame
	if part == "rules": await _rules()
	else: await _places(part)
	if rc != null: rc.queue_free()
	await frames(2)
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

func _places(kind: String) -> void:
	var themes := range(FloorsData.FLOORS.size()).filter(func(t: int) -> bool: return FloorsData.get_floor(t).layout == kind)
	var bad := {}
	var note := func(ok: bool, what: String, where: String) -> void:
		if not bad.has(what): bad[what] = []
		if not ok: (bad[what] as Array).append(where)
	var tight := 0
	var rose := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	await _start(0)
	for k in 9:
		var theme: int = themes[k % themes.size()]
		rc.jump(theme)
		var rm := rc.room
		var p := rc.player
		rm.packs.clear()
		var cells: Array[Vector2i] = []
		for i in rm.map.grid.size(): if rm.map.dist[i] >= 0: cells.append(Vector2i(i % rm.map.w, i / rm.map.w))
		var wide := func(c: Vector2i) -> int:
			var n := 0
			for y in range(-3, 4): for x in range(-3, 4): n += rm.map.at(c + Vector2i(x, y))
			return n
		var at: Vector2i = cells[rng.randi() % cells.size()]
		if k == 0: at = rm.map.start
		elif k == 1: at = rm.map.arena.get_center()
		elif k % 2 == 0:      # as tight as it gets
			for q in 60:
				var o: Vector2i = cells[rng.randi() % cells.size()]
				if wide.call(o) < wide.call(at): at = o
			tight += 1
		var where := "%s %d at %s" % [rm.fd.name, k, at]
		rm.place_hero(rm._free(rm.map.pos_of(at)))
		await frames(2)
		var pet := p.helpers.call_ally("pet_wolf", 60.0)
		pet.global_position = rm.map.pos_of(rm.map.start)
		var foe := rm.add_enemy("cursed_sentinel", p.global_position + Vector2(120, 0))
		foe.health.max_health = 1e9
		foe.health.current = 1e9
		var was := rm.map.grid.duplicate()
		var spot := p.global_position
		var next: Dictionary = Room._next
		rm.fill_bar()
		await _wait(rm)
		await frames(1)
		var r := rm.arena_rect()
		note.call(rm.state == "sealed_in" and is_instance_valid(rm.boss), "the boss is there", where)
		if not is_instance_valid(rm.boss): continue
		rose += 1
		var open := 0
		for y in range(rm.map.arena.position.y, rm.map.arena.end.y): for x in range(rm.map.arena.position.x, rm.map.arena.end.x): open += rm.map.at(Vector2i(x, y))
		note.call(open == RiftMap.ARENA.x * RiftMap.ARENA.y and rm.map.arena.size == RiftMap.ARENA, "all of his stage is floor", where)
		var way := rm.map.flow_from(rm.map.cell_of(p.global_position), 1 << 30)
		note.call(range(way.size()).filter(func(i: int) -> bool: return way[i] >= 0).size() == open, "and there is no way out of it", where)
		note.call(_rock_right(rm), "rock is where the map says", where)
		note.call(r.has_point(p.global_position) and p.global_position.distance_to(spot) < 200.0, "he stands where he stood", where)
		note.call(is_instance_valid(pet) and r.has_point(pet.global_position) and is_instance_valid(foe) and r.has_point(foe.global_position), "his wolf and his foe are inside", where + ("" if is_instance_valid(pet) and is_instance_valid(foe) else " (wolf %s, foe %s)" % [is_instance_valid(pet), is_instance_valid(foe)]))
		note.call(r.grow(-40.0).has_point(rm.boss.global_position) and rm.boss.arena == r and rm.boss.global_position.distance_to(p.global_position) > 150.0, "the boss beside him, not on him", where)
		note.call(rm.standing.filter(func(s: Array) -> bool: return r.has_point(s[0])).size() <= 4 and rm.standing.all(func(s: Array) -> bool: return (s[1] as Array).all(is_instance_valid)) and rm._tall.all(func(t: Array) -> bool: return is_instance_valid(t[0])) and not rm.hazards.any(func(h: Dictionary) -> bool: return r.intersects(h.rect)), "nothing stands or burns there but the four fires", where)
		note.call(rm.stage.torches.all(func(l: Variant) -> bool: return is_instance_valid(l) and not (l as Node).is_queued_for_deletion()) and rm.stage.torches.size() == rm.stage._flicker.size(), "every torch that is counted burns", where)
		for i in 3: await process_frame
		var grounds := rm.stage.get_children().filter(func(n: Node) -> bool: return n is Node3D and (n as Node3D).visible and n.get_child_count() > 9 and n.get_children().all(func(m: Node) -> bool: return m is MeshInstance3D))
		note.call(r.has_point(rm.portal) and rm.stage.ground.visible and grounds == [rm.stage.ground], "one ground is seen, and the portal's place on it", where + " %s %s" % [grounds.size(), rm.portal])
		note.call(next.is_empty() or Room._next == next, "the next floor stays prepared", where)
		await frames(20)
		rm.boss.health.take_damage(1e12)
		await frames(6)
		var back := rm.map.flow_from(rm.map.start, 1 << 30)
		note.call(rm.state == "cleared" and rm.exit_open and back[rm.map._i(rm.map.cell_of(p.global_position))] >= 0 and back[rm.map._i(rm.map.cell_of(rm.portal))] >= 0, "when he is dead the way back is open", where)
		var same := true
		for i in was.size(): if not rm.map.arena.has_point(Vector2i(i % rm.map.w, i / rm.map.w)) and was[i] != rm.map.grid[i]: same = false
		note.call(same and _rock_right(rm), "and all else is as it was", where)
		note.call(rm.get_node_or_null("Upheaval") == null and (rm.upheaval == null or not is_instance_valid(rm.upheaval)), "and nothing goes on working", where)
	check(rose == 9 and tight >= 3, "%s: nine floors, %d of them in tight places" % [kind, tight])
	for what in bad: check((bad[what] as Array).is_empty(), "%s: %s %s" % [kind, what, bad[what]])

func _rules() -> void:
	# who comes up: anybody, nobody twice
	var rng := RandomNumberGenerator.new()
	var met := {}
	var twice := 0
	for s in 200:
		rng.seed = s
		var who := RunController.make_plan(rng, 0).map(func(d): return d.boss)
		for b in who:
			met[b] = true
			twice += int(who.count(b) > 1)
	check(met.size() == BossesData.BOSSES.size() and twice == 0, "any of the %d bosses may come up, none twice in a run" % met.size())
	# the dungeon: the others live, and those on his heels are with him
	await _start(0)
	rc.rs.floor_i = 3
	rc.load_room()
	var rm := rc.room
	var p := rc.player
	rm.packs.clear()
	var calm := rm.threat
	p.global_position = rm.map.pos_of(rm.map.spots(rng, 5.0, 30)[9])
	await frames(2)
	var near := rm.add_enemy("cursed_sentinel", p.global_position + Vector2(90, 0))
	var hunter := rm.add_enemy("cursed_sentinel", p.global_position + Vector2(900, 0))
	var sleeper := rm.add_enemy("cursed_sentinel", rm.map.pos_of(rm.map.start))
	for e in [near, hunter, sleeper]:
		e.health.max_health = 1e9
		e.health.current = 1e9
	sleeper.asleep = true
	rm.fill_bar()
	check(rm.state == "rising" and rm.boss == null and not rc.calm(), "the ground trembles first, and he has no quiet to change his spells")
	var r := rm.arena_rect()
	var out := 0
	for i in 60:      # he runs for it
		p.velocity = Vector2(1400, 0)
		p.move_and_slide()
		out += int(not r.has_point(p.global_position))
		await physics_frame
	check(out == 0, "nobody leaves the stage while it trembles")
	await _wait(rm)
	check(is_instance_valid(near) and is_instance_valid(hunter) and r.has_point(hunter.global_position) and is_instance_valid(sleeper) and not r.has_point(sleeper.global_position), "in the dungeon the others live, and who was on his heels is with him")
	check(is_equal_approx(rm.threat, calm * RiftData.DEEP_FURY[3]) and not rm.boss.kit.powers.is_empty(), "its boss makes everything hurt more, and has a power of the elites (%s)" % AffixData.names(rm.boss.kit.powers))
	rm.boss.spawn_cb.call("ash_thrall", rm.boss.global_position)
	var his: Enemy = rm.enemies.back()
	rm.boss.health.take_damage(1e12)
	await frames(3)
	check(not is_instance_valid(his) and is_instance_valid(near) and is_equal_approx(rm.threat, calm), "whom he called goes with him, the others stay")
	# an enhanced rift: it is between the two of them
	await _start(12)
	rm = rc.room
	p = rc.player
	p.global_position = rm.map.pos_of(rm.packs[4].cell)
	await frames(30)
	var there := rm.enemies.size()
	var had := [rc.rs.kills, rc.rs.shards, rc.dropped, rc.streak]
	var loot := rc.found.size()
	rm.fill_bar()
	await _wait(rm)
	await frames(2)
	check(there > 3 and rm.enemies.size() == 1 and rm.enemies[0] == rm.boss and rm.packs.is_empty(), "in a rift everybody else is swept away (%d of them)" % there)
	check([rc.rs.kills, rc.rs.shards, rc.dropped, rc.streak] == had and rc.found.size() == loot, "and that is no kill: no shards, no things")
	await frames(120)
	check(rm.enemies.all(func(e: Enemy) -> bool: return e == rm.boss or e.called), "nobody comes after them")
	# he leaves, or falls, while it trembles
	for how in ["leaves", "falls"]:
		await _start(3)
		rc.room.fill_bar()
		await frames(3)
		if how == "falls":
			rc.player.health.god = false
			rc.player.health.take_damage(1e9)
			await frames(200)
			check(not rc.over and not rc.player.health.is_dead(), "he can fall while it trembles, and rises again")
			rc.rs.falls = TierData.RISES
			rc.rs.level = 0
			rc.player.health._iframes = 0.0
			rc.player.health.take_damage(1e9)
			await frames(200)
			check(rc.over, "and the last time it is over")
		rc.queue_free()
		rc = null
		await frames(5)
		check(Room._next.is_empty() and get_nodes_in_group("enemy").is_empty(), "he %s while it trembles: nothing is left" % how)
	await _start(3)
	rc.room.fill_bar()
	await _wait(rc.room)
	rc.room.boss.health.take_damage(1e12)
	await frames(3)
	rc._advance()
	await frames(5)
	check(rc.rs.floor_i == 1 and rc.room.state == "hunt" and rc.room.upheaval == null, "and the next floor is whole again")
