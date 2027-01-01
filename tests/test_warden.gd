extends SceneTree
## Floor 1 boss, every ability through the real loop (the boss picks the pattern, winds up, fires): does each one land,
## spawn what it should and leave a way out. Run: godot --headless --path . --script res://tests/test_warden.gd

var fails := 0
var spawned: Array = []
var n_zones := 0
var n_shots := 0
var first_zone_at := Vector2.INF
var arts := {}   # spell art of everything spawned since the last reset

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func _init() -> void:
	SaveService.path = "user://test_warden_save.json"
	SaveService.reset()
	var game := Game.new()
	root.add_child(game)
	await process_frame
	game.go_hub()   # closes the main menu (it pauses the tree)
	await frames(3)
	game.save["class"] = "knight"
	game.start_run()   # as the game does: the hub (and its player) is gone, attacks find the run's player
	await frames(3)
	var rc: RunController = game.run
	rc.jump(0, true)
	await frames(60)
	var b: Boss = rc.room.boss
	var p: Player = rc.player
	check(b != null and b.def_id == "gate_warden", "floor 1 boss is the Warden")
	if b.kit != null:      # an elite's powers, rolled anew each time: their hazards are not what is tested here
		b.kit.queue_free()
		b.kit = null
	b.get_parent().child_entered_tree.connect(_on_spawn)
	b.def = b.def.duplicate(true)   # his own old attacks here; the signatures are in test_bosses.gd
	for ph in b.def.phases: ph.patterns = ph.patterns.filter(func(q): return not BossMoves.MOVES.has(q.t))
	var pats: Array = b.def.phases[0].patterns
	var arena := b.arena

	# --- every phase-1 pattern, fired by the boss itself
	for i in pats.size():
		var pat: Dictionary = pats[i]
		var t := pat.t as String
		await _reset(b, p, arena)
		var aim := Vector2.LEFT
		if t == "slam":
			p.global_position = b.global_position + aim * float(pat.reach)   # stands where it will land
		elif t == "charge":
			p.global_position = b.global_position + aim * 220.0
		else:
			p.global_position = b.global_position + aim * 260.0
		var hp0 := p.health.current
		var res := await _fire(b, p, i, pat, 90)
		match t:
			"slam":
				check(arts.keys() == ["seal"], "gate slam: painted seal strike and bolts (got %s)" % [arts.keys()])
				check(res.zones == 1 and res.shots >= int(pat.n), "gate slam: one strike and a ring of %d (got %d zone, %d shots)" % [int(pat.n), res.zones, res.shots])
				check(p.health.current < hp0, "gate slam: hurts the player standing where it lands")
			"charge":
				check(p.health.current < hp0, "shield bash: hits the player in its lane")
			"wave":
				check(arts.keys() == ["bar"], "portcullis: painted iron bars")
				check(res.shots >= int(pat.n) - int(pat.gap), "portcullis: %d bars fall (got %d)" % [int(pat.n) - int(pat.gap), res.shots])
			"radial":
				check(res.shots == int(pat.n), "seal burst: %d bolts (got %d)" % [int(pat.n), res.shots])

	# --- shield bash: a player at the far end of the warning lane is still inside it (the lane is not short)
	await _reset(b, p, arena)
	p.global_position = b.global_position + Vector2.LEFT * 460.0
	var hp3 := p.health.current
	await _fire(b, p, 1, pats[1], 60)
	check(p.health.current < hp3 and Boss.CHARGE_SPEED * Boss.CHARGE_TIME + b.hit_radius >= 460.0, "shield bash: reaches as far as its warning lane shows")
	# --- slam aimed at a player standing well away: lands short, the player is not hit by the strike itself
	await _reset(b, p, arena)
	p.global_position = b.global_position + Vector2.LEFT * 420.0
	p.health.invulnerable = false
	var res2 := await _fire(b, p, 0, pats[0], 5, true)
	check(res2.zones == 1 and (res2.at as Vector2).distance_to(p.global_position) > float(pats[0].radius), "gate slam: a player far away is outside the strike")

	# --- portcullis: standing in the gap is safe, standing under a bar is not
	await _reset(b, p, arena)
	p.global_position = Vector2(arena.get_center().x, arena.end.y - 60.0)
	var wave: Dictionary = pats[2]
	b._pat_i = 2
	b.cd = 0.0
	b.state = "move"
	await frames(2)
	var gap := b._wave_gap
	var col_x := func(c: int) -> float: return arena.position.x + arena.size.x * (float(c) + 0.5) / int(wave.n)
	p.global_position.x = col_x.call(gap)
	var hp1 := p.health.current
	await _hold(p, 260, b)   # bars fall the whole room height (~3 s)
	check(p.health.current == hp1, "portcullis: the gap is safe")
	await _reset(b, p, arena)
	p.global_position = Vector2(arena.get_center().x, arena.end.y - 60.0)
	b._pat_i = 2
	b.cd = 0.0
	b.state = "move"
	await frames(2)
	p.global_position.x = col_x.call((b._wave_gap + int(wave.gap) + 1) % int(wave.n))
	var hp2 := p.health.current
	await _hold(p, 260, b)   # bars fall the whole room height (~3 s)
	check(p.health.current < hp2, "portcullis: a bar hits the player under it")

	await _soak(b, p, arena)
	# --- phase 2: the seal breaks; double slam, chains, the gate opens
	b.health.take_damage(b.health.max_health * 0.55)
	await frames(80)
	check(b.phase == 1, "the seal breaks below half health")
	var pats2: Array = b.def.phases[1].patterns
	for i in pats2.size():
		var pat: Dictionary = pats2[i]
		var t := pat.t as String
		if t not in ["slam", "zones", "summon"]:
			continue
		await _reset(b, p, arena)
		p.global_position = b.global_position + Vector2.LEFT * 200.0
		var e0 := rc.room.enemies.size()
		var res3 := await _fire(b, p, i, pat, 140)
		match t:
			"slam":
				check(res3.zones == 2 and res3.shots >= 2 * int(pat.n), "phase 2 gate slam comes twice (got %d strikes, %d shots)" % [res3.zones, res3.shots])
			"zones":
				check(arts.keys() == ["chain"], "chains: painted chain marks")
				check(res3.zones == int(pat.count), "chains: %d marks around the player (got %d)" % [int(pat.count), res3.zones])
			"summon":
				check(rc.room.enemies.size() - e0 == int(pat.n), "the gate opens: %d thralls join (got %d)" % [int(pat.n), rc.room.enemies.size() - e0])

	await _soak(b, p, arena)
	# --- floor 1 casters cast their painted spells; other floors keep the plain look
	b.process_mode = Node.PROCESS_MODE_DISABLED
	for id in ["cinder_archer", "soul_wraith"]:
		await _reset(b, p, arena)
		p.health.god = true
		var e := rc.room.add_enemy(id, p.global_position + Vector2(260, 0))
		for f in 400:
			await physics_frame
			if not arts.is_empty():
				break
		check(arts.keys() == [EnemiesData.get_def(id).spell], "%s casts its painted spell (got %s)" % [id, arts.keys()])
		e.queue_free()
		p.health.god = false
	check(not EnemiesData.get_def("ash_archer").has("spell") and Projectile.new().art == "", "other floors and the hero's shots keep the plain bolt")
	var need := {}
	for id in ["cinder_archer", "soul_wraith"]:
		need[EnemiesData.get_def(id).spell] = "bolt" if EnemiesData.get_def(id).behavior == "ranged" else "zone"
	need[FloorsData.get_floor(0).strike.art] = "zone"
	for ph in b.def.phases:
		for q in ph.patterns:
			if q.has("art"):
				need[q.art] = "zone" if q.t == "zones" else ("bolt" if q.t in ["wave", "radial"] else "both")
	var missing := []
	for a in need:
		var files := []
		if need[a] != "zone":
			for i in 4: files.append("%s_bolt_%d" % [a, i])
		if need[a] != "bolt":
			files.append("%s_mark" % a)
			for i in 4: files.append("%s_blast_%d" % [a, i])
		for f in files:
			if WeaponArt.fx("spells/" + f) == null:
				missing.append(f)
	check(missing.is_empty() and need.size() == 5, "every floor 1 spell has its painted frames (%d sets; missing %s)" % [need.size(), missing])
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

## Quiet room, full health, boss idle in the middle facing left with no cooldown.
func _reset(b: Boss, p: Player, arena: Rect2) -> void:
	for n in b.get_parent().get_children():
		if n is Projectile or n is AoeZone:
			n.queue_free()
	await frames(2)
	b.global_position = arena.get_center() + Vector2(120, 0)
	b.state = "move"
	b._pending = {}
	b._stun = 0.0
	b.cd = 99.0
	b._next_dash = 99.0
	b._swing_t = 99.0
	p.health.reset()
	p.health.invulnerable = false
	p.velocity = Vector2.ZERO
	spawned.clear()
	n_zones = 0
	arts.clear()
	n_shots = 0
	first_zone_at = Vector2.INF

## Let the boss pick pattern i itself, then watch for n frames while the player stands still. Returns what it spawned.
func _fire(b: Boss, p: Player, i: int, pat: Dictionary, n: int, stop_at_cast: bool = false) -> Dictionary:
	var pos := p.global_position
	b._pat_i = i
	b.cd = 0.0
	var fired := false
	for f in int(float(pat.get("wind", 0.6)) * 60.0) + n:
		p.global_position = pos
		p.velocity = Vector2.ZERO
		b._next_dash = 99.0
		b._swing_t = 99.0
		await physics_frame
		if b.state != "tele" and f > 2:
			fired = true
		if stop_at_cast and n_zones > 0:
			break
		if fired and b.cd > 0.0:
			b.cd = 99.0   # no next attack while we look at this one
	return {"zones": n_zones, "shots": n_shots, "at": first_zone_at}

func _hold(p: Player, n: int, b: Boss) -> void:
	var pos := p.global_position
	for f in n:
		p.global_position = pos
		p.velocity = Vector2.ZERO
		b._next_dash = 99.0
		b._swing_t = 99.0
		if b.state != "tele":   # only this attack: no next one while the bars fall
			b.cd = 99.0
			b.velocity = Vector2.ZERO
		await physics_frame

## A long real fight: every ability of the current phase gets used, the boss stays in the room.
func _soak(b: Boss, p: Player, arena: Rect2) -> void:
	var used := {}
	var out_of_room := false
	await _reset(b, p, arena)
	b.cd = 0.5
	b._next_dash = 1.0
	p.health.god = true
	for f in 1500:
		await physics_frame
		if b.state == "tele":
			used[str(b._pending.get("label", b._pending.t))] = true
		if not arena.grow(4.0).has_point(b.global_position):
			out_of_room = true
		if f % 120 == 0:   # the player keeps moving round the boss
			p.global_position = (b.global_position + Vector2.from_angle(f * 0.7) * (200.0 if f % 240 == 0 else 330.0)).clamp(arena.position + Vector2(40, 40), arena.end - Vector2(40, 40))
	var want := (b.def.phases[b.phase].patterns as Array).map(func(q: Dictionary) -> String: return str(q.get("label", q.t)))
	check(want.all(func(w: String) -> bool: return used.has(w)), "phase %d: every ability used in a real fight (%s)" % [b.phase + 1, ", ".join(used.keys())])
	check(not out_of_room, "phase %d: the boss stays inside the room" % (b.phase + 1))
	p.health.god = false

func _on_spawn(n: Node) -> void:
	if n is AoeZone or n is Projectile:   # read after the spawner has set it (it is added first)
		(func() -> void: if is_instance_valid(n): arts[n.get("art")] = true).call_deferred()
	if n is AoeZone:
		n_zones += 1
		if n_zones == 1:
			first_zone_at = (n as Node2D).position
	elif n is Projectile:
		n_shots += 1
