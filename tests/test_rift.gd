extends SceneTree
## Rifts: walls hold, packs find their way, elites' powers work, items grow, levels climb, old saves convert once, and the
## numbers stay sane from level 1 to 150. Run: godot --headless --path . --script res://tests/test_rift.gd

var fails := 0

func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func _run(theme: int, level: int = 0, weapon: String = "knight") -> RunController:
	var rc := RunController.new()
	root.add_child(rc)
	rc.auto_pick = true
	rc.start(SaveService.defaults(), weapon, 11, level)
	rc.jump(theme)
	rc.player.controls_enabled = false
	return rc

func _init() -> void:
	var part: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""      # walls, packs, powers, clock, rest; without one: all
	SaveService.path = "user://test_rift_%s_save.json" % part
	SaveService.reset()
	await process_frame
	if part in ["", "walls"]: await _walls()
	if part in ["", "packs"]: await _packs()
	if part in ["", "powers"]: await _powers()
	if part in ["", "clock"]: await _clock()
	if part in ["", "rest"]:
		for what in [_items, _wagers, _saves, _balance]: what.call()
	SaveService.reset()
	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)

## The time of an enhanced rift: when it runs, when it stands, and what comes of being fast or late.
func _clock() -> void:
	var rc := _run(0)
	await frames(30)
	check(rc.rs.clock == 0.0, "the dungeon has no clock")
	rc.queue_free()
	rc = _run(0, 5)
	rc.player.health.god = true
	for i in 60: await process_frame
	var t := rc.rs.clock
	check(t > 0.5, "it runs in an enhanced rift (%.1f s)" % t)
	paused = true
	for i in 30: await process_frame
	paused = false
	check(rc.rs.clock - t < 0.05, "and stands while a menu is open")
	rc.room.state = "cleared"
	t = rc.rs.clock
	for i in 30: await process_frame
	check(rc.rs.clock == t, "and on a floor that is won")
	rc.room.state = "hunt"
	var got := []
	rc.finished.connect(func(won: bool, sum: Dictionary) -> void: got.append([won, sum.time, sum.late]))
	rc.rs.clock = RiftData.TIME - 0.01
	for i in 3: await process_frame
	check(rc.rs.clock > RiftData.TIME and not rc.over, "out of time he can go on")
	rc.finish(true)
	check(got.size() == 1 and got[0][0] and got[0][2] and got[0][1] >= RiftData.TIME, "and it is told that it was too late")
	rc.queue_free()
	# the dungeon measures him: what he dealt to one is what the next are made for, and no single blow makes them unkillable
	var rs_ := rc.rs
	rs_.deals = RiftData.guess({})
	check(RiftData.life_of("leader", 0, 0, rs_.deals) == 1200.0 * RiftData.LASTS.leader[0] and RiftData.life_of("boss", 0, 2, {"elite": 5000.0, "boss": 100.0}) == 3000.0 * RiftData.LASTS.boss[2], "an elite of the dungeon lives so many seconds of what he deals, and a boss knows what he has found since the last")
	var foe_ := rc.room.add_enemy("cursed_sentinel", rc.player.global_position + Vector2(300, 0), "leader")
	var life_ := foe_.health.max_health
	foe_.health.take_damage(1e9)
	check(rs_.deals.elite < 1200.0 + life_ and rs_.deals.elite > 1200.0, "one blow out of all measure counts for one life, no more (%.0f of %.0f)" % [rs_.deals.elite, life_])
	var known_: float = rs_.deals.elite
	rc.room.add_enemy("cursed_sentinel", rc.player.global_position + Vector2(300, 0), "leader").health.take_damage(1e12)
	check(rs_.deals.elite == known_, "and what the game itself ends says nothing about him")
	# he comes in other things: the first of them is brought down to what he can do now, while they fight
	check(RiftData.known({"elite": 800000.0, "boss": 500000.0, "of": 80000.0}, RiftData.guess({})) == {"elite": 12000.0, "boss": 7500.0, "of": 1200.0}, "what is known of him is weighed by what he wears now")
	var rc_ := RunController.new()
	root.add_child(rc_)
	rc_.auto_pick = true
	rc_.start(SaveService.defaults(), "knight", 5)
	rs_ = rc_.rs
	rc_.room.packs.clear()
	rc_.player.health.god = true
	rs_.deals["elite"] = 1000000.0
	var wall_ := rc_.room.add_enemy("cursed_sentinel", rc_.player.global_position + Vector2(300, 0), "leader")
	var first_ := wall_.health.max_health
	for i in 20:
		wall_.health.take_damage(300.0)
		for q in 15: await physics_frame
	check(first_ > 1e6 and wall_.health.max_health < 1200.0 * RiftData.LASTS.leader[rs_.floor_i] * 2.5 and wall_.health.current / wall_.health.max_health > 0.5 and absf(rs_.deals.elite - 1200.0) < 300.0, "one made for a far stronger hero is brought down to what he can do (%.0f, then %.0f; he deals %.0f)" % [first_, wall_.health.max_health, rs_.deals.elite])
	check(range(1, 151).all(func(l: int) -> bool: return RiftData.life_of("champion", l, 0, {}) < RiftData.life_of("leader", l, 0, {}) and RiftData.life_of("leader", l, 0, {}) < RiftData.life_of("boss", l, 0, {}) * 0.5 and RiftData.life_of("boss", l, 0, {}) > RiftData.life_of("boss", l - 1, 0, {"elite": 1.0, "boss": 1.0})), "in rifts a champion has less than a leader, a leader less than half a boss, and each level more than the last")
	check(RiftData.answers(1.0) == 1.0 and RiftData.answers(3.6) == 3.0 and RiftData.answers(99.0) == 8.0, "and blows grow with what he can take, up to eightfold")
	rc_.queue_free()
	check([[0.0, 10], [RiftData.TIME - 659.0, 6], [RiftData.TIME - 599.0, 3], [RiftData.TIME - 481.0, 3], [RiftData.TIME - 479.0, 2], [RiftData.TIME - 299.0, 1], [RiftData.TIME - 1.0, 1], [RiftData.TIME, 0], [9999.0, 0]].all(func(q): return RiftData.opens(q[0]) == q[1]), "the faster, the more levels open")
	var g := Game.new()
	root.add_child(g)
	await process_frame
	g.save = SaveService.defaults()
	var end := func(level: int, best: int, time: float, won: bool) -> Array:
		g.save.keystones = 0
		g.save.rift_best = best
		g.save.shards = 0
		g._on_run_finished(won, {"victory": won, "floor": 6, "level": level, "kills": 0, "shards": 10, "found": [], "time": time, "late": time >= RiftData.TIME})
		var said := g.screens._box.find_children("*", "Label", true, false).map(func(l): return (l as Label).text)
		return [g.save.keystones, g.save.rift_best, g.save.shards, " | ".join(said)]
	var in_time: Array = end.call(5, 4, 850.0, true)
	check(in_time[0] == 1 and in_time[1] == 5 and in_time[2] > 100 and in_time[3].contains("level 6 stands open") and in_time[3].contains("14:10"), "in time: keystone, bonus and the next level (%s)" % [in_time.slice(0, 3)])
	var fast: Array = end.call(5, 4, 380.0, true)
	check(fast[0] == 1 and fast[1] == 7 and fast[3].contains("up to 8 stand open"), "far ahead of it: three levels")
	var flew: Array = end.call(5, 4, 200.0, true)
	check(flew[1] == 14 and flew[3].contains("up to 15 stand open"), "and one who is far too strong for it is soon where he belongs: ten")
	var late: Array = end.call(5, 4, 950.0, true)
	check(late[0] == 0 and late[1] == 4 and late[2] == 10 and late[3].contains("Too Late") and late[3].contains("spent"), "too late: the shards he has, no keystone, no level")
	check(end.call(3, 40, 100.0, true)[1] == 40 and end.call(150, 149, 100.0, true)[1] == 150, "an easy one takes nothing back, and nothing is deeper than the deepest")
	var fell: Array = end.call(5, 4, 100.0, false)
	check(fell[0] == 0 and fell[1] == 4 and fell[2] == 5, "falling spends the keystone")
	g.queue_free()
	await process_frame

func _walls() -> void:
	for theme in [0, 1, 2]:
		var rc := _run(theme)
		var rm := rc.room
		rm.packs.clear()
		var p := rc.player
		p.health.god = true
		p.mods.add("dash_dist", 0.8)
		var bad := 0
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		for i in 25:   # dash at walls from random floor cells: never ends inside rock
			p.global_position = rm.map.pos_of(rm.map.spots(rng, 5.0, 12)[i % 12])
			for k in 3:
				p.dash_cooldown_left = 0.0
				p.try_dash(Vector2.from_angle(rng.randf() * TAU))
				await frames(18)
				if rm.solid_at(p.global_position): bad += 1
		check(bad == 0, "theme %d: 75 dashes, none ends in rock (%d)" % [theme, bad])
		rc.queue_free()
		await frames(1)

func _packs() -> void:
	var rc := _run(2)
	var rm := rc.room
	var p := rc.player
	p.health.god = true
	var elite := rm.packs.filter(func(k): return (k.foes[0] as Dictionary).kind != "")
	check(elite.size() == RiftData.ELITE_PACKS, "%d elite packs on a floor" % elite.size())
	check(elite.all(func(k): return not ((k.foes[0] as Dictionary).powers as Array).is_empty()), "every elite has a power")
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	var held := 0
	var many := 0
	for i in 600:
		var pw := AffixData.roll(dice, 5)
		held = maxi(held, pw.filter(func(q): return AffixData.POWERS[q].get("holds", false)).size())
		many += int(pw.size() == 5 and pw.all(func(q): return pw.count(q) == 1))
	check(held == AffixData.HOLDS and many == 600, "five powers at once, all different, and no more than two that hold him")
	check(AffixData.POWERS.size() == 33 and AffixData.POWERS.keys().filter(func(q): return AffixData.roll(dice, 40, "boss").has(q) and AffixData.POWERS[q].get("no_boss", false)).is_empty(), "%d powers, and a boss has none that need a pack" % AffixData.POWERS.size())
	var sizes := {}
	for sd in 40:
		var r2 := Room.new()
		r2.def = {"theme": 0, "level": 60, "seed": sd}
		r2.fd = FloorsData.get_floor(0)
		r2.map = RiftMap.generate("cave", 3)
		r2._rng.seed = sd
		r2._plan_packs()
		for k in r2.packs:
			var f: Dictionary = k.foes[0]
			if f.kind == "": continue
			var key := "%s%s" % [f.kind, " horde" if f.powers.has("horde") else ""]
			sizes[key] = k.foes.size()
			if f.kind == "leader" and not (f.get("name", "") as String).contains(" "): sizes["nameless"] = 1
		r2.free()
	check(sizes == {"leader": 5, "leader horde": 7, "champion": 3, "champion horde": 5}, "a leader has a name of its own and four with it; a horde is more %s" % [sizes])
	var alive := rm.enemies.size()
	check(alive < 45, "only packs near the hero exist (%d foes)" % alive)
	rm.packs.clear()
	rm.kill_all()
	# a foe round the corner comes: put it 9 steps away without a clear line
	var from := p.global_position
	var flow := rm.map.flow_from(rm.map.cell_of(from), 22)
	var at := Vector2.ZERO
	for i in flow.size():
		var q := rm.map.pos_of(Vector2i(i % rm.map.w, i / rm.map.w))
		if flow[i] >= 10 and not rm.map.clear_line(from, q):
			at = q
			break
	check(at != Vector2.ZERO, "found a place round a corner")
	var e := rm.add_enemy("throne_guard", at)
	rm._strike_t = 999.0
	var got := false
	for i in 900:
		await physics_frame
		if e.global_position.distance_to(from) < 90.0:
			got = true
			break
	check(got, "a foe finds its way round the corner")
	e.queue_free()
	rm.enemies.clear()
	var hidden := Projectile.spawn(rm, from, Vector2(-1400, 0), 1.0, Color.RED, true)
	await frames(90)
	check(not is_instance_valid(hidden), "shots stop at rock")
	rc.queue_free()
	await frames(1)

func _powers() -> void:
	var rc := _run(0, 40)
	var rm := rc.room
	rm.packs.clear()
	rm.kill_all()
	rm._strike_t = 9999.0
	var p := rc.player
	for pw in AffixData.POWERS:
		p.health.reset()
		p.reset_for_run()
		p.global_position = rm.map.pos_of(rm.map.arena.get_center())
		var e := rm.add_enemy("cursed_sentinel", p.global_position + Vector2(230, 0), "leader", [pw])
		e.cd = 999.0
		if pw != "swift" and pw != "molten": e.def = e.def.duplicate(); e.def["speed"] = 0.0
		for k in e.kit._cd: e.kit._cd[k] = 0.05
		var ok := false
		var hp0 := e.health.current
		if pw == "swift": ok = (e.def.speed as float) > (EnemiesData.get_def("cursed_sentinel").speed as float)
		var mate: Enemy = null
		if pw == "hardened": ok = e.health.max_health > RiftData.life_of("leader", rm.def.level, rm.def.depth, rm.deals) * 1.0
		if pw == "horde": ok = true      # it comes with more: _elites
		if pw in ["firechain", "avenger", "linked", "gravecall"]:
			mate = rm.add_enemy("cursed_sentinel", p.global_position + Vector2(-120, 0))
			mate.cd = 999.0
			mate.def = mate.def.duplicate(); mate.def["speed"] = 0.0
		if pw == "illusion": e.health.current = e.health.max_health * 0.5
		var foes0 := rm.enemies.size()
		var dmg0 := e.dmg_mult
		for i in 460:
			await physics_frame
			match pw:
				"thunder", "erupting", "toxic", "pulsing", "firechain", "orbiter": 
					if pw == "orbiter" and i >= 70:   # he stands where they pass
						for z in get_nodes_in_group("hazard"): if z.kind == "orbit": p.global_position = z.global_position + Vector2(105, 0)
					ok = ok or p.health.current < p.health.max_health - 2.0
				"linked":
					if i == 2:
						e.kit.pack = [e, mate]
						mate.health.max_health = 1e6
						mate.health.current = 1e6
						e.take_hit(100.0, p.global_position)
						ok = is_equal_approx(hp0 - e.health.current, 50.0) and is_equal_approx(1e6 - mate.health.current, 50.0)
				"gravecall":
					if i == 2:
						e.kit.pack = [e, mate]
						e.kit.mourn(mate)
						mate.queue_free()
						rm.enemies.erase(mate)
					ok = ok or rm.enemies.any(func(o): return is_instance_valid(o) and o.raised and o.points == 0.0)
				"hurling":
					if i == 2: e._strike(p, 1.0, e.global_position)
					if i == 30: ok = p.global_position.distance_to(e.global_position) > 400.0
				"dread":
					if i == 2:
						e._strike(p, 1.0, e.global_position)
						ok = p.fear_t > 0.0
					if i == 40: ok = ok and p.global_position.distance_to(e.global_position) > 300.0
				"hushing":
					if i == 2: Projectile.spawn(rm, e.global_position + Vector2(-60, 60), Vector2(600, 0), 1.0, Color.WHITE)
					if i == 12: ok = rm.get_children().any(func(n): return n is Projectile and not n.hostile and n.global_position.distance_to(e.global_position + Vector2(-60, 60)) < 60.0)
				"doors": ok = ok or p.global_position.distance_to(e.global_position) < 130.0
				"ground", "doom": ok = ok or p.health.current < p.health.max_health - 2.0
				"walling": ok = ok or not get_nodes_in_group("barrier").is_empty() and get_nodes_in_group("barrier").size() == 1
				"illusion": ok = ok or rm.enemies.size() == foes0 + 2 and rm.enemies.slice(-2).all(func(t): return t.uncounted and t.points == 0.0)
				"thorned":
					if e.kit.thorns > 0.0: e.take_hit(1.0, p.global_position)
					if i == 0: e.global_position = p.global_position + Vector2(120, 0)
					ok = ok or p.health.current < p.health.max_health
				"unstoppable":
					e.stun(2.0); e.knockback(Vector2(500, 0)); e.chill_t = 2.0
					if i == 3: ok = e.stun_t <= 0.0 and e._kb == Vector2.ZERO
				"avenger":
					if i == 2: e.kit.mourn()
					ok = ok or e.dmg_mult > dmg0
				"molten", "frozen", "mortar", "blighted": ok = ok or p.health.current < p.health.max_health or (pw == "molten" and rm.get_children().any(func(n): return n is Hazard))
				"arcane": ok = ok or rm.get_children().any(func(n): return n is Projectile and n.hostile)
				"vortex": ok = ok or p.global_position.distance_to(e.global_position) < 120.0
				"jailer": ok = ok or p.root_t > 0.0
				"teleporter": ok = ok or p.global_position.distance_to(e.global_position) < 140.0
				"shielding":
					if e.kit.shield > 0.0 and not ok:
						e.take_hit(50.0, p.global_position)
						ok = e.health.current == hp0
				"electrified":
					e.take_hit(0.01, p.global_position)
					ok = ok or rm.get_children().any(func(n): return n is Projectile and n.hostile)
				"vampiric":
					if i == 5:
						e.health.take_damage(e.health.max_health * 0.5)
						hp0 = e.health.current
						p.hurt(3.0, e.global_position)
					ok = ok or (i > 5 and e.health.current > hp0)
			if ok: break
		check(ok, "elite power %s works" % pw)
		rm.kill_all()
		for n in rm.get_children():
			if n is AoeZone or n is Projectile or n is Hazard or n is Barrier: n.queue_free()
		await frames(2)
	rc.jump(0, true)
	await frames(10)
	check(rc.room.boss != null and rc.room.boss.kit != null and rc.room.boss.kit.powers.size() == RiftData.boss_powers(40), "an enhanced boss carries powers of its own")
	rc.queue_free()
	await frames(1)

func _items() -> void:
	check(is_equal_approx(RiftData.item_mods("w_sword_excalibur", 100).damage as float, 0.24) and is_equal_approx(RiftData.item_mods("w_sword_excalibur", 0).damage as float, 0.12), "a level 100 item is twice as strong")
	check(is_equal_approx(RiftData.item_mods("g_cyber_legs", 150).dash_charges as float, 1.0), "counts do not grow")
	var rs := RunState.new()
	var pl := Player.new()
	root.add_child(pl)
	check(rs.equip("r_tyr", pl, "", 5) and rs.equip("r_tyr", pl, "", 9) and rs.items.ring_1.level == 9 and rs.relics.size() == 1, "another copy takes the place of the one worn")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var seen := {}
	var good := true
	for id in RelicsData.all():
		var n := ItemData.lines_of(id)
		var it := ItemData.roll(rng, id, 0)
		var stats := (it.lines as Array).map(func(l): return l[0])
		good = good and stats.size() == n and stats.all(func(s): return stats.count(s) == 1 and ItemData.pool(id).has(s) and RelicsData.EFFECT_STATS.has(s) and Modifiers.CAPS.has(s) or s == "special_dmg")
		seen[it.lines[0][0]] = true
	check(good and seen.size() >= 10, "every relic rolls its own lines, all of stats combat knows (%d kinds seen first)" % seen.size())
	var plain := ItemData.of(0)
	var own: float = RelicsData.get_def("r_tyr").mods.damage
	var fine := {"level": 0, "lines": [["damage", 100, 0]], "sealed": false}
	check(is_equal_approx(ItemData.total("r_tyr", fine).damage as float, own + 0.08) and is_equal_approx(ItemData.total("r_tyr", plain).damage as float, own), "lines add to the relic's own stats")
	check(is_equal_approx(ItemData.value(["damage", 100, 1], ItemData.of(0, "r_tyr")), 0.16) and is_equal_approx(ItemData.value(["damage", 100, 0], ItemData.of(100, "r_tyr")), 0.16), "a demonic line counts double, and lines grow with level")
	check(ItemData.luck_of(fine) == 100, "a perfect line is all luck")
	var staked := {"id": "r_tyr", "level": 1, "rank": 0, "lines": [["damage", 3, 0]], "sealed": false, "wagered": true}
	check(ItemData.clean("r_tyr", staked, false) == staked, "lines rerolled at the Wager Table stay with the item in the save")
	check(rs.equip("r_tyr", pl, "", fine) and is_equal_approx(pl.mods.total("damage"), own + 0.08), "a worn copy gives its lines")
	var low := 0.0
	var high := 0.0
	for i in 300:
		low += ItemData.quality(rng)
		high += ItemData.quality(rng, 2)
	check(high / 300.0 > low / 300.0 + 15.0, "luck throws again and keeps the best (%.0f against %.0f)" % [high / 300.0, low / 300.0])
	pl.queue_free()

func _saves() -> void:
	var old := {"version": 1, "shards": 26, "perm": {"vitality": 2}, "tree": {"sword": ["sword_0_0", "sword_1_1"]}, "relics_found": ["g_cyber_ring", "junk", "w_sword_gram"],
		"relics_shrined": ["w_sword_gram"], "start_relic": "w_sword_gram", "selected_weapon": "sword"}
	var f := FileAccess.open(SaveService.path, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var a := SaveService.load_data()
	check(a.shards == 26 + 40 + 64 + 50 + 120, "shards spent on the old skills come back (%d)" % a.shards)
	var one := func(s: Dictionary, id: String) -> Dictionary:      # his copy of it, if he has just one
		var them := (s.items as Dictionary).values().filter(func(it): return it.id == id)
		return them[0] if them.size() == 1 else {}
	check(not one.call(a, "g_cyber_ring").is_empty() and one.call(a, "w_sword_gram").lines.size() == 3 and one.call(a, "junk").is_empty(), "old relics become owned items")
	var b := SaveService.load_data()
	check(b.shards == a.shards and b.worn == a.worn and int(JSON.parse_string(FileAccess.get_file_as_string(SaveService.path)).version) == ProgressionData.SAVE_VERSION and b.items == a.items, "the conversion happens once")
	check(FileAccess.file_exists(SaveService.path + ".v1.bak"), "what he had before is kept beside it")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path + ".v1.bak"))
	var c := SaveService.validate({"version": 6, "rift_best": 999, "keystones": -4, "items": {"r_tyr": 900, "nope": 1}, "worn": {"knight": {"ring_1": "r_tyr", "ring_2": "r_tyr", "head": "r_tyr", "amulet": "a_horus"}, "sword": {"ring_1": "r_tyr"}}})
	check(c.rift_best == 150 and c.keystones == 0 and one.call(c, "nope").is_empty() and one.call(c, "r_tyr").level == 150 and c.worn.knight == {"ring_1": one.call(c, "r_tyr").uid} and not c.worn.has("sword"), "a broken save is cleaned")
	var d := SaveService.validate({"version": 3, "items": {"r_tyr": {"level": 7.0, "lines": [["damage", 500.0, 0.0], ["bogus", 5, 0], ["crit", 40.0, 1.0], ["echo", 1, 0]], "sealed": true}}})
	check(one.call(d, "r_tyr").lines == [["damage", 100, 0], ["crit", 40, 1], ["echo", 1, 0]] and one.call(d, "r_tyr").level == 7 and one.call(d, "r_tyr").sealed, "a sealed copy survives the save as it is; false lines do not")
	var up := SaveService.validate({"version": 3, "items": {"h_ajax": {"level": 7, "lines": [["max_health", 88, 0]], "sealed": false}}})
	check(one.call(up, "h_ajax").lines.size() >= 2 and one.call(up, "h_ajax").lines[0] == ["max_health", 88, 0] and one.call(up, "h_ajax").level == 7, "an older item keeps its line and gains the ones a legendary has")
	var g := Game.new()
	root.add_child(g)
	g.save = SaveService.defaults()
	g.go_hub()
	g.start_run(1)
	check(g.run == null, "no enhanced rift without a keystone")
	g.save.keystones = 1
	g.start_run(40)
	check(g.run.rs.level == 1 and g.save.keystones == 0, "the first enhanced rift is level 1 whatever is asked, and takes the keystone")
	g._on_run_finished(true, {"victory": true, "floor": 2, "level": 1, "kills": 0, "shards": 10, "found": [], "time": 800.0})
	check(g.save.rift_best == 1 and g.save.keystones == 1, "closing level 1 opens level 2 and returns the keystone")
	g.go_hub()
	g.start_run(2)
	check(g.run.rs.level == 2, "level 2 can be entered")
	g._on_run_finished(false, {"victory": false, "floor": 0, "level": 2, "kills": 0, "shards": 10, "weapon": "sword", "found": []})
	check(g.save.rift_best == 1 and g.save.keystones == 0, "falling spends the keystone and opens nothing")
	g.queue_free()

## The demon's bets: terms change the rift and pay for it; the table never makes an item it should not.
func _wagers() -> void:
	var made: Array[RunController] = []
	for t in [[], ["restless", "stubborn", "glass"], ["dry", "crowned", "court"], ["mortal", "hollow"]]:
		var rc := RunController.new()
		root.add_child(rc)
		rc.auto_pick = true
		rc.start(SaveService.defaults(), "knight", 6, 30, t)
		made.append(rc)
	var plain := made[0].room
	var hard := made[1].room
	check(is_equal_approx(hard.threat, plain.threat * 1.33) and is_equal_approx(hard.hp_scale, plain.hp_scale * 1.5), "Glass Oath and Stubborn Flesh bite")
	var a := plain.add_enemy("cursed_sentinel", plain.entry)
	var b := hard.add_enemy("cursed_sentinel", hard.entry)
	check(is_equal_approx(b.def.speed, a.def.speed * 1.25) and is_equal_approx(EnemiesData.get_def("cursed_sentinel").speed, a.def.speed), "Restless Dead are faster, and only in that rift")
	var most := func(r: Room) -> int: return r.packs.map(func(q): return (q.foes[0].powers as Array).size()).max()
	check(most.call(made[2].room) == most.call(plain) + 1 and made[2].room.boss_powers.size() == plain.boss_powers.size() + 2, "Crowned Horde and the Demon's Favourite add powers")
	var geared := SaveService.defaults()
	var his := {}
	for id in ["h_ajax", "m_jarn", "r_tyr"]: his[id] = Chest.put(geared, {"id": id, "level": 100, "rank": 0, "lines": [["max_health", 100, 0], ["power_gain", 100, 0]], "sealed": false})
	geared.worn = {"knight": {"head": his.h_ajax, "ring_1": his.r_tyr}}
	var two: Array[RunController] = []
	for t in [[], ["mortal", "hollow"]]:
		var rc := RunController.new()
		root.add_child(rc)
		rc.auto_pick = true
		rc.start(geared, "knight", 6, 30, t)
		two.append(rc)
	var shares := func() -> bool:
		for rc in two:
			rc.player.weapons.power = 0.0
			rc.player.weapons._paid = false
			rc.player.weapons._gain_power()
		return is_equal_approx(two[1].player.health.max_health, two[0].player.health.max_health * 0.75) and is_equal_approx(two[1].player.weapons.power, two[0].player.weapons.power * 0.67) and two[0].player.weapons.power > 0.0
	var at_first: bool = shares.call()
	for rc in two: rc.rs.equip("m_jarn", rc.player, "", geared.items[his.m_jarn])
	check(two[0].player.health.max_health > 125.0 and at_first and shares.call(), "Pound of Flesh and Hollow Hands take their share of a geared hero too, whatever he puts on later")
	for rc in two: rc.queue_free()
	made[0]._pay(100); made[1]._pay(100)
	check(made[1].rs.shards == roundi(100 * RiftData.shard_mult(30) * 1.95) and made[1].rs.shards > made[0].rs.shards, "and the rift pays for it")
	var orbs := func(rc: RunController) -> int: return rc.room.get_children().filter(func(n): return n is BloodOrb).size()
	for rc in [made[0], made[2]]:
		var e: Enemy = rc.room.add_enemy("cursed_sentinel", rc.room.entry, "leader")
		rc._on_enemy_died(e)
	check(orbs.call(made[0]) == 1 and orbs.call(made[2]) == 0, "Dry Altars: no healing orbs")
	check(WagerData.clean(["dry", "dry", "nope", "glass", "court", "hollow"]) == ["dry", "glass", "court"], "three known terms at most")
	var rc0 := made[0]
	rc0.streak = 0
	rc0.rs.shards = 0
	rc0.player.weapons.power = 0.0
	for i in 12: rc0._on_enemy_died(rc0.room.add_enemy("cursed_sentinel", rc0.room.entry))
	check(rc0.streak == 0 and rc0.player.weapons.power == 0.0, "what a boss calls up counts for no Slaughter")
	for i in 12:
		var e: Enemy = rc0.room.add_enemy("cursed_sentinel", rc0.room.entry)
		e.points = 1.0
		rc0._on_enemy_died(e)
	var full_p := rc0.player.weapons.power
	rc0.rs.shards = 0
	rc0._process(2.9)
	var alive := rc0.streak == 12
	rc0._process(0.2)
	check(alive and rc0.streak == 0 and full_p == RunController.STREAK_POWER and rc0.rs.shards == roundi(6 * RiftData.shard_mult(30)), "Slaughter: the tenth kill gives Power, the end of it shards")
	for i in Remains.MOST + 20: Remains.leave(rc0.room, rc0.room.entry, {}, Color.WHITE, 12.0)
	check(rc0.room.remains.size() == Remains.MOST, "the floor keeps only the last remains")
	for rc in made: rc.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var wins := 0
	var bad := 0
	var became := {}
	var all: Array = RelicsData.all().keys()
	for id in all:
		var it := ItemData.roll(rng, id, 20)
		var n: int = it.lines.size()
		var at := WagerData.places(id, it)      # its fixed stats and the rolled ones: any of them can become anything, but nothing it has already
		for k in at.size() * 2:
			var others := at.filter(func(p): return not is_same(p, at[k % at.size()])).map(func(p): return WagerData.stat_at(it, p))
			WagerData.offer(rng, id, it, at[k % at.size()])
			var thrown: Array = it.offer.new
			if thrown[0][0] == thrown[1][0] or others.has(thrown[0][0]) or others.has(thrown[1][0]) or ItemData.clean(id, JSON.parse_string(JSON.stringify(it)), false) != it or at.any(func(p): return WagerData.can_stake(it, p)): bad += 1
			WagerData.take(it, k % 2)
			var got := WagerData.stat_at(it, at[k % at.size()])
			if it.lines.size() != n or others.has(got) or not ItemData.RANGE.has(got): bad += 1
			became[got] = true
		var st: Array = at.map(func(p): return WagerData.stat_at(it, p))
		if st.any(func(s): return st.count(s) > 1) or ItemData.total(id, it).size() != at.size() or ItemData.own(id, it).size() != at.size() - n: bad += 1
		if WagerData.last_bet(rng, id, it):
			wins += 1
			if it.lines.size() != n + 1 or it.lines[n][2] != 1: bad += 1
		elif it.lines.size() != n - 1: bad += 1
		if not it.sealed or WagerData.can_stake(it, 0) or ItemData.clean(id, it, false) != it: bad += 1
	check(bad == 0, "every item can be staked and sealed, and survives the save (%d wrong)" % bad)
	check(became.size() == ItemData.RANGE.size(), "a stat can become any of the %d there are (%d seen)" % [ItemData.RANGE.size(), became.size()])
	# the boots of the Monkey King: move speed and dash distance
	var boots := ItemData.roll(rng, "g_storms_legs", 90, 0, 1)
	var before := ItemData.own("g_storms_legs", boots)
	boots["made"] = {"dash_dist": ["damage", 100]}
	var now := ItemData.own("g_storms_legs", boots)
	var best := ItemData.value(["damage", 100, 0], boots)
	check(before.has("dash_dist") and not now.has("dash_dist") and now.move_speed == before.move_speed and now.damage >= best and not WagerData.open_stats("g_storms_legs", boots, "move_speed").has("damage")
		and WagerData.open_stats("g_storms_legs", boots, "dash_dist").has("damage"), "the Monkey King's boots: dash distance becomes %.1f%% damage (a rolled one %.1f%% at best), and move speed can become anything but that" % [now.damage * 100.0, best * 100.0])
	check(absf(wins / float(all.size()) - 0.5) < 0.13, "the Last Bet is even odds (%d of %d won)" % [wins, all.size()])

## What the curve promises; how long foes last against real builds is the bot's to say (tests/sim_balance.gd: abilities, sets and
## powers are worth many plain blows, and no sum of stats tells it).
func _balance() -> void:
	var share := {}
	for lv in [0, 1, 50, 100, 150]:
		var m := Modifiers.new()
		for id in ["g_waste_head", "g_waste_torso", "g_waste_shoulders", "t_karna", "a_brisingamen"]: m.add_all(RiftData.item_mods(id, lv))
		share[lv] = 12.0 * RiftData.dmg_mult(lv, 0) * (1.0 - minf(m.total("armor"), 0.6)) / (100.0 * (1.0 + m.total("max_health")))
	check(share[150] < 0.5 and share[150] > share[1] and share[1] > share[0], "blows hurt more with every level but never kill at once (%.0f%% of his life in the dungeon, %.0f%% at 1, %.0f%% at 150)" % [share[0] * 100.0, share[1] * 100.0, share[150] * 100.0])
	var up := true
	for lv in range(0, 150):
		up = up and RiftData.hp_mult(lv + 1, 0) > RiftData.hp_mult(lv, 0) and RiftData.dmg_mult(lv + 1, 0) > RiftData.dmg_mult(lv, 0)
	check(up, "every level is harder than the last, and level 1 than the dungeon")
