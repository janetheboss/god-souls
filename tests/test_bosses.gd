extends SceneTree
## The fifty bosses: each has five moves nobody else has; every one of them warns before it hurts, can hit one who stands there,
## spares one who reads it, and is gone when its maker is. Run: godot --headless --fixed-fps 60 --path . -s tests/test_bosses.gd [-- part of 4]

var fails := 0
var rc: RunController
var p: Player
var rm: Room

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func hazards() -> Array:
	return get_nodes_in_group("hazard").filter(func(z) -> bool: return not z.is_queued_for_deletion())

func wake(id: String) -> Boss:
	for n in rm.get_children():
		if n is Boss or n is Hazard or n is Projectile or n is AoeZone or n is Enemy: n.free()
	rm.enemies.clear()
	rm.def.boss = id
	rm.state = "hunt"
	rm.boss_powers.clear()      # only the move, and no pool of the floor under him
	rm.hazards.clear()
	rm._boss_wakes()
	var b := rm.boss
	b.health.max_health = 1e9
	b.health.current = 1e9
	b.set_physics_process(true)
	b.cd = 9999.0
	b._next_dash = 9999.0
	b._swing_t = 9999.0
	return b

## Casts one move and lets it play. how: "stand" (or walk, for what punishes moving), "read" (steps to the nearest safe spot).
## [damage taken, first moment it hurt, most hazards at once]
func play(id: String, move: String, amp: bool, how: String, at0: Vector2 = Vector2(150, 90)) -> Array:
	var b := wake(id)
	seed(hash(move) % 1000)
	var a := b.arena
	p.global_position = a.get_center() + at0
	p.velocity = Vector2.ZERO
	b.global_position = a.get_center() + Vector2(-130, -60)
	b.phase = 1 if amp else 0
	b.health.current = 1e9 * (0.4 if amp else 1.0)
	p.health.max_health = 1e5
	p.health.current = 1e5
	p.health._iframes = 0.0
	p.health.hit_invuln_time = 0.1
	p.root_t = 0.0
	await physics_frame
	b._stun = 0.0
	b.last_mark = p.global_position
	BossMoves.cast(b, p, move, amp)
	var first := -1.0
	var most := 0
	var quiet := 0
	var walk := Vector2(1, 0)
	for i in 900:
		b.cd = 9999.0
		b._next_dash = 9999.0
		b._swing_t = 9999.0
		var had := p.health.current
		var hz := hazards()
		p.controls_enabled = false
		if how == "read":
			var bad := func(at: Vector2) -> int: return hz.reduce(func(n: int, z) -> int: return n + int(z.soon(at)), 0) \
				+ int(b.state in ["bounce", "charge"] and Geometry2D.get_closest_point_to_segment(at, b.global_position, b.global_position + b.velocity * 0.7).distance_to(at) < 85.0) \
				+ rm.get_children().reduce(func(n: int, z) -> int: return n + int(z is Projectile and z.hostile and Geometry2D.get_closest_point_to_segment(at, z.position, z.position + z.vel * 0.6).distance_to(at) < 34.0), 0)
			var go := Vector2.ZERO
			var least: int = (bad.call(p.global_position) as int) * 1000
			if least > 0:
				for r in [50.0, 100.0, 170.0, 260.0, 340.0, 420.0, 520.0, 640.0]:
					for q in 32:      # (a moon to hide under is easily missed)
						var d := Vector2.from_angle(TAU * q / 32.0)
						var at: Vector2 = p.global_position + d * r
						if not a.grow(-30.0).has_point(at): continue
						var n: int = bad.call(at) * 1000 + int(r)
						if n < least:
							least = n
							go = d
			p._sprint = p.SPRINT_REST      # he has pressed Space: from then on he sprints
			p.velocity = go * p.move_speed()
			if hz.any(func(z) -> bool: return z.kind == "still" and z.t > z.warn() - 0.2): p.velocity = Vector2.ZERO
			if go != Vector2.ZERO and hz.any(func(z) -> bool: return z.t + 0.12 > z.warn() and z.hits(p.global_position, z.t + 0.12)): p.try_dash(go)      # as a player does: when it is about to strike
		elif move in ["kneel", "not_a_sound"]:
			if not a.grow(-60.0).has_point(p.global_position): walk = (a.get_center() - p.global_position).normalized()
			p.velocity = walk * 300.0
		else:
			p.velocity = Vector2.ZERO
		await physics_frame
		if p.health.current < had - 0.5 and first < 0.0: first = i / 60.0
		most = maxi(most, hz.size())
		quiet = quiet + 1 if hz.is_empty() and b._soon.is_empty() and b.state == "move" else 0
		if quiet > 40: break
	return [1e5 - p.health.current, first, most]

func _init() -> void:
	SaveService.path = "user://test_bosses_%d.json" % OS.get_process_id()
	SaveService.reset()
	await process_frame
	rc = RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), "knight", 4)
	rc.dropped = 99
	rc.set_process(false)
	p = rc.player
	rm = rc.room
	rm.packs.clear()
	rm._strike_t = 99999.0
	rm.full = true
	var part := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else -1
	var parts := int(OS.get_environment("PARTS")) if OS.has_environment("PARTS") else 4
	var ids: Array = BossesData.BOSSES.keys()
	if part <= 0:
		check(ids.size() == 50, "fifty bosses (%d)" % ids.size())
		var homes: Array = []
		for h in BossesData.HOME.slice(0, 10) + BossesData.HOME.slice(10).map(func(r): return r.slice(0, 2)): homes.append_array(h)
		homes.sort()
		var all := ids.duplicate()
		all.sort()
		check(homes == all and BossesData.HOME.size() == FloorsData.FLOORS.size() and BossesData.HOME.all(func(h): return h.size() == 3), "three at home on every floor")
		var unready := ids.filter(func(i): return not FileAccess.file_exists("res://art/bosses_real/%s/frames.json" % i))
		check(unready.is_empty(), "all of them painted and moving %s" % [unready])
	for i in ids.size():
		if part >= 0 and i % parts != part: continue
		var id: String = ids[i]
		var mine := BossMoves.of(id)
		var used := {}
		for ph in BossesData.get_def(id).phases:
			for q in ph.patterns:
				if BossMoves.MOVES.has(q.t): used[q.t] = BossMoves.MOVES[q.t][0]
		check(mine.size() == 5 and used.size() == 5 and used.values().all(func(o): return o == id), "%s: five moves, all its own %s" % [id, used.keys()])
		for m in mine:
			var stand := await play(id, m, false, "stand")
			if stand[0] <= 0.0: stand = await play(id, m, false, "stand", Vector2(-60, -150))
			var read := await play(id, m, false, "read")
			var amped := await play(id, m, true, "stand")
			check((stand[0] > 0.0 or amped[0] > 0.0) and (stand[1] < 0.0 or stand[1] >= 0.3) and read[0] < maxf(maxf(stand[0], amped[0]), 1.0) * 0.75, "%s / %s: struck %.0f standing (first after %.2f s), %.0f in its second life; %.0f read" % [id, m, stand[0], stand[1], amped[0], read[0]])
	# it ends with him
	if part <= 0:
		var b := wake("pyre_saint")
		BossMoves.cast(b, p, "wheel_of_stakes", true)
		BossMoves.cast(b, p, "penance", true)
		for i in 40: await physics_frame
		var were := hazards().size()
		b.health.take_damage(1e12)
		for i in 4: await physics_frame
		check(were > 0 and hazards().is_empty(), "his fires go out with him (%d)" % were)
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
