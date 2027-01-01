extends SceneTree
## How foes act together and what they choose: a leader's guard, powers from the first moment, the small ones that scatter, archers that stand; and the guardian, who
## comes on and strikes, takes the move that fits the distance, closes in on whoever keeps away, and staggers under many stuns.

var fails := 0
func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok: fails += 1
func steps(n: int) -> void: for i in n: await physics_frame

func _initialize() -> void:
	SaveService.path = "user://test_packs_%d.json" % OS.get_process_id()
	SaveService.reset()
	await process_frame
	var rc := RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), "knight", 4)
	rc.dropped = 99
	var p := rc.player
	p.controls_enabled = false
	p.health.god = true
	var rm := rc.room
	rm._strike_t = 99999.0
	# --- a crowd larger than the bodies' sheet: whoever finds no room is painted flat in every picture, not only when it is its turn
	var crowd: Array[Enemy] = []
	for i in 4: crowd.append(rm.add_enemy("cursed_sentinel", p.global_position + Vector2(120 + 60 * i, 0)))
	await process_frame
	var pp := Puppets.one(p)
	var room_: Array = pp._free.duplicate()
	for e in crowd: Puppets.leave(e)
	pp._free.clear()
	Puppets._known["cursed_sentinel"] = true      # (without a screen nobody has a body)
	check(crowd.all(func(e: Enemy) -> bool: return not CreatureArt._solid(e, 90.0, 10.0, Vector2.ZERO, Color.WHITE)), "with no room for more bodies nobody is left unseen")
	pp._free.assign(room_)
	Puppets._known.clear()
	for e in crowd: e.free()
	rm.enemies.clear()
	# --- who makes up a pack
	var led := 0
	var common := []
	for turn in 6:
		rm.packs.clear()
		rm._people(range(18).map(func(i): return Vector2i(i, i)))
		for pk in rm.packs:
			var kinds: Array = pk.foes.map(func(f): return f.kind)
			if kinds[0] == "leader":
				led += 1
				var own: Dictionary = pk.foes[0]
				if not (kinds.size() >= 4 and kinds.slice(1).all(func(k): return k == "guard") and pk.foes.all(func(f): return f.id == own.id) and pk.foes.slice(1).all(func(f): return f.powers.all(func(w): return w in own.powers and w in AffixData.GUARD))): check(false, "a leader's guard: %s" % [pk.foes])
			elif kinds[0] == "": common.append(pk.foes.size())
	check(led > 3, "a leader has a guard of its own kind, with some of its powers (%d packs)" % led)
	check(common.min() >= RiftData.FOLLOW.x and common.max() <= (RiftData.HORDES[0][1] as Vector2i).y and common.reduce(func(a, b): return a + b, 0) / common.size() >= 10, "hordes of %d to %d, %.1f on average" % [common.min(), common.max(), common.reduce(func(a, b): return a + b, 0) / float(common.size())])
	check(rm.packs.all(func(q): return q.foes.filter(func(f): return EnemiesData.get_def(f.id).behavior == "mend").size() <= RiftData.FEW.mend or q.foes[0].kind != ""), "and no more than one of them mends the others")
	# --- a horde stands on floor, each in a place of its own, is weaker one by one, and does not strike all at once
	rm.packs.clear()
	rm.kill_all()
	await steps(3)
	rm.packs = [{"cell": rm.map.spots(RandomNumberGenerator.new(), 9.0, 8)[3], "foes": range(24).map(func(_i): return {"id": "ash_thrall", "kind": "", "powers": []}), "spawned": false, "awake": false, "members": [], "waits": false}]
	var many: Dictionary = rm.packs[0]
	rm.place_hero(rm.map.pos_of(many.cell) + Vector2(0, 0))
	while many.members.size() < 24: rm._bring(many)
	var near_ := INF
	for i in 24: for j in i: near_ = minf(near_, many.members[i].position.distance_to(many.members[j].position))
	check(many.members.all(func(e): return not rm.solid_at(e.position)) and near_ > 20.0, "24 of them stand on floor, none in another (%.0f px at least)" % near_)
	var one := rm.add_enemy("ash_thrall", p.global_position + Vector2(60, 0))
	check(is_equal_approx(many.members[0].health.max_health, one.health.max_health * RiftData.THIN.hp) and many.members[0].dmg_mult < one.dmg_mult, "each has less life and a weaker blow than one that comes alone")
	one.free()
	rm.enemies = rm.enemies.filter(func(e): return is_instance_valid(e))
	rm._wake(many)
	var at_once := 0
	var struck := 0
	for i in 420:
		await physics_frame
		var now: int = many.members.filter(func(e): return is_instance_valid(e) and e.state == "tele").size()
		at_once = maxi(at_once, now)
		struck += int(now > 0)
	check(at_once >= 3 and at_once <= RiftData.AT_ONCE.near and struck > 200, "%d of 24 strike at the same time at most, and they never rest" % at_once)
	rm.packs.clear()
	rm.kill_all()
	await steps(3)
	var mid := rm.map.pos_of(rm.map.arena.get_center())
	rm.place_hero(mid)
	# --- champions: the first powers within a second and a half of waking, not three times the same
	var pk := {"cell": rm.map.cell_of(mid + Vector2(540, 0)), "foes": range(3).map(func(_i): return {"id": "ash_thrall", "kind": "champion", "powers": ["mortar", "ground", "blighted"]}), "spawned": false, "awake": false, "members": [], "waits": false}
	for z in get_nodes_in_group("hazard"): z.free()      # what those before them have left
	rm.packs.append(pk)
	while pk.members.size() < 3: rm._bring(pk)
	await steps(30)
	check(get_nodes_in_group("hazard").is_empty(), "asleep they use none")
	rm._wake(pk)
	await steps(90)
	var cols := {}
	for z in get_nodes_in_group("hazard"): cols[z.col()] = true
	check(cols.size() >= 2, "awake, they open with %d different ones within a second and a half" % cols.size())
	rm.kill_all()
	rm.packs.clear()
	await steps(2)
	for z in get_nodes_in_group("hazard"): z.free()
	# --- the strong one falls, the small ones run
	pk = {"cell": rm.map.cell_of(mid + Vector2(200, 0)), "foes": ["cursed_sentinel", "ash_thrall", "ash_thrall", "spawnling"].map(func(id): return {"id": id, "kind": "", "powers": []}), "spawned": false, "awake": false, "members": [], "waits": false}
	rm.packs.append(pk)
	while pk.members.size() < 4: rm._bring(pk)
	rm._wake(pk)
	await steps(10)
	var small: Array = pk.members.slice(1)
	for e in small:
		e.state = "move"
		e.trick_cd = 99.0
	var was: Array = small.map(func(e): return e.global_position.distance_to(p.global_position))
	(pk.members[0] as Enemy).health.take_damage(1e9)
	await steps(35)
	var off := range(3).filter(func(i): return small[i].global_position.distance_to(p.global_position) > was[i] + 15.0).size()
	check(off >= 2, "the strong one has fallen: %d of 3 run" % off)
	await steps(120)
	check(small.all(func(e): return e.flee_t <= 0.0), "and come back")
	rm.kill_all()
	rm.packs.clear()
	await steps(2)
	# --- an archer stands
	var a := rm.add_enemy("cinder_archer", mid + Vector2(70, 0))
	a.trick_cd = 99.0
	await steps(5)
	var at := a.global_position
	await steps(120)
	check(a.global_position.distance_to(at) < 25.0, "an archer he comes up to stands its ground (%.0f px)" % a.global_position.distance_to(at))
	rm.kill_all()
	await steps(2)
	# --- the guardian
	rm.def.boss = "forge_titan"
	rm.full = true
	rm.boss_powers.clear()
	rm._boss_wakes()
	var b := rm.boss
	b.health.max_health = 1e9
	b.health.current = 1e9
	await steps(120)
	p.health.god = false
	p.health.max_health = 1e6
	p.health.current = 1e6
	var plain := 0
	for i in 200:      # he stands beside him, and no great move is due
		b.cd = 5.0
		p.global_position = b.global_position + Vector2(b.hit_radius + 60.0, 0)
		var had := p.health.current
		await physics_frame
		if p.health.current < had and b.last_t == "blow": plain += 1
	check(plain >= 2, "whoever stands beside him is struck, again and again (%d in 3 s)" % plain)
	for i in 100:
		if b.state != "tele": await physics_frame
	p.health.current = 1e6
	while b.state != "tele" or b._pending.t != "blow":
		b.cd = 5.0
		p.global_position = b.global_position + Vector2(b.hit_radius + 60.0, 0)
		await physics_frame
	p.global_position = b.global_position + Vector2(-b.hit_radius - 60.0, 0)
	await steps(26)
	check(p.health.current == 1e6, "stepping round him one is not")
	# far off: he closes in
	b._next_dash = 0.0
	b.state = "move"
	b.global_position = b.arena.get_center() + Vector2(-380, 0)
	p.global_position = b.arena.get_center() + Vector2(300, 0)
	var far := b.global_position.distance_to(p.global_position)
	for i in 60:
		b.cd = 5.0
		await physics_frame
	check(b.global_position.distance_to(p.global_position) < far - 300.0, "whoever keeps away he closes with (%.0f px, then %.0f)" % [far, b.global_position.distance_to(p.global_position)])
	# what he chooses
	var pats := [{"t": "slam"}, {"t": "charge"}, {"t": "volley"}, {"t": "anvil"}, {"t": "summon"}]
	b._used.clear()
	b._call_t = 9.0
	var near := {}
	var away := {}
	for i in 12:
		b._age += 1.0
		var k := b.choose(pats, 80.0)
		b._used[k] = b._age
		near[pats[k].t] = true
	b._used.clear()
	for i in 12:
		b._age += 1.0
		var k := b.choose(pats, 600.0)
		b._used[k] = b._age
		away[pats[k].t] = true
	check(near.keys().size() == 2 and near.has("slam") and near.has("anvil") and away.keys().size() == 3 and not away.has("slam"), "near he uses %s, far off %s" % [near.keys(), away.keys()])
	for id in BossesData.BOSSES: for ph in BossesData.BOSSES[id].phases:      # nothing any of them can do is never seen
		b._used.clear()
		b._call_t = 0.0
		var seen := {}
		for i in 60:
			b._age += 1.0
			var k := b.choose(ph.patterns, [80.0, 260.0, 600.0][i % 3])
			b._used[k] = b._age
			seen[k] = true
		if seen.size() < ph.patterns.size(): check(false, "%s never uses %s" % [id, range(ph.patterns.size()).filter(func(i): return not seen.has(i)).map(func(i): return ph.patterns[i].t)])
	# stagger
	b._used.clear()
	b._stun = 0.0
	b.state = "move"
	b.daze = 0.0
	var n := 0
	while b._stun <= 0.0 and n < 40:
		b.state = "move"
		b.cd = 5.0
		b._swing_t = 5.0
		b._next_dash = 5.0
		b.stun(1.3)
		n += 1
		await steps(30)
	check(n >= 3 and n <= 6 and b.firm_at > Boss.FIRM, "%d stuns make him stagger, and the next time it takes more" % n)
	var stood := b.global_position
	b.cd = 0.0
	await steps(60)
	check(b.state == "move" and b.global_position.distance_to(stood) < 2.0, "then he does nothing")
	await steps(150)
	check(b.state != "move" or b._stun <= 0.0, "until he is himself again")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path))
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
