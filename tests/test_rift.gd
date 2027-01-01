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
	check(rc.rs.clock == 0.0, "a normal rift has no clock")
	rc.queue_free()
	rc = _run(0, 5)
	rc.player.health.god = true
	for i in 60: await process_frame
	var t := rc.rs.clock
	check(t > 0.5, "it runs in a keystone rift (%.1f s)" % t)
	paused = true
	for i in 30: await process_frame
	paused = false
	check(rc.rs.clock - t < 0.05, "and stands while a menu is open")
	rc.room.state = "cleared"
	t = rc.rs.clock
	for i in 30: await process_frame
	check(rc.rs.clock == t, "and when the guardian is dead")
	rc.room.state = "hunt"
	var got := []
	rc.finished.connect(func(won: bool, sum: Dictionary) -> void: got.append([won, sum.time, sum.late]))
	rc.rs.clock = RiftData.TIME - 0.01
	for i in 3: await process_frame
	check(rc.rs.clock > RiftData.TIME and not rc.over, "out of time he can go on")
	rc.finish(true)
	check(got.size() == 1 and got[0][0] and got[0][2] and got[0][1] >= RiftData.TIME, "and it is told that it was too late")
	rc.queue_free()
	# the dungeon burns as hard as he chose, whatever he deals; what he deals is measured, so that the gate knows where he belongs
	var rs_ := rc.rs
	check(range(9).all(func(t): return is_equal_approx(TierData.asks(t + 1), TierData.asks(t) * TierData.STEP) and TierData.threat(t + 1) > TierData.threat(t) and TierData.horde(t + 1) > TierData.horde(t) and TierData.more(t + 1) >= TierData.more(t)) and is_equal_approx(TierData.threat(9), 3.0) and TierData.asks(0) == 1200.0, "ten tiers, each harder than the one before, the last three times as cruel")
	check(is_equal_approx(RiftData.life_of("leader", 0, TierData.deals(2)), TierData.asks(2) * RiftData.LASTS.leader) and is_equal_approx(RiftData.life_of("boss", 0, TierData.deals(5)), TierData.asks(5) * RiftData.LASTS.boss), "its elites and bosses live so many seconds of what the tier is made for")
	check([[600.0, 0], [1200.0, 0], [6000.0, 2], [200000.0, 6], [5e6, 9]].all(func(q): return TierData.fits({"elite": q[0], "boss": q[0]}, 99.0) == q[1]) and TierData.fits({"elite": 5e6, "boss": 5e6}, 1.0) <= 4, "who deals much belongs higher, but not one whom a breath knocks over")
	rs_.deals = RiftData.guess({})
	var foe_ := rc.room.add_enemy("cursed_sentinel", rc.player.global_position + Vector2(300, 0), "leader")
	var life_ := foe_.health.max_health
	foe_.health.take_damage(1e9)
	check(rs_.deals.elite < 1200.0 + life_ and rs_.deals.elite > 1200.0, "one blow out of all measure counts for one life, no more (%.0f of %.0f)" % [rs_.deals.elite, life_])
	var known_: float = rs_.deals.elite
	rc.room.add_enemy("cursed_sentinel", rc.player.global_position + Vector2(300, 0), "leader").health.take_damage(1e12)
	check(rs_.deals.elite == known_, "and what the game itself ends says nothing about him")
	check(RiftData.known({"elite": 800000.0, "boss": 500000.0, "of": 80000.0}, RiftData.guess({})) == {"elite": 12000.0, "boss": 7500.0, "of": 1200.0}, "what is known of him is weighed by what he wears now")
	check(range(1, 151).all(func(l: int) -> bool: return RiftData.life_of("champion", l, {}) < RiftData.life_of("leader", l, {}) and RiftData.life_of("leader", l, {}) < RiftData.life_of("boss", l, {}) * 0.5 and RiftData.life_of("boss", l, {}) > RiftData.life_of("boss", l - 1, {}) * 0.999 if l > 1 else true), "in the rifts a champion has less than a leader, he less than a boss, and each level more")
	check(range(6).map(func(b: int) -> int: return Game.opened({"rift_best": b, "class": "mage", "deals": {"mage": {"elite": 4e6, "boss": 4e6, "of": 1200.0}}})) == [1, 2, 3, 4, 5, 6] and Game.opened({"rift_best": 150}) == 150, "only the level behind the last he has beaten stands open, however strong he is")
	check(range(1, 151).all(func(l: int) -> bool: return RiftData.guardian_shards(l) > RiftData.guardian_shards(0, 9) * 4.0 and RiftData.guardian_items(l) >= 10), "every guardian of a keystone rift pays far more than any of a normal one")
	var g := Game.new()
	root.add_child(g)
	await process_frame
	g.save = SaveService.defaults()
	var end := func(level: int, best: int, time: float, won: bool) -> Array:
		g.save.keystones = 1
		g.save.rift_best = best
		g.save.shards = 0
		g.go_hub()
		g.start_run(level)
		await process_frame
		g.run.rs.clock = time
		g.run.finish(won)
		await process_frame
		var said := g.screens._box.find_children("*", "Label", true, false).filter(func(l): return not l.is_queued_for_deletion()).map(func(l): return (l as Label).text)
		return [g.save.keystones, g.save.rift_best, g.save.shards, " | ".join(said)]
	var due := roundi(RiftData.guardian_shards(5))
	var in_time: Array = await end.call(5, 4, 850.0, true)
	check(in_time[0] == 1 and in_time[1] == 5 and in_time[2] == due and in_time[3].contains("level 6 stands open") and in_time[3].contains("14:10"), "in time: his shards, the keystone and the next level (%s)" % [in_time.slice(0, 3)])
	var flew: Array = await end.call(5, 4, 60.0, true)
	check(flew[0] == 1 and flew[1] == 5, "however fast he was: one level, no more")
	var late: Array = await end.call(5, 4, 950.0, true)
	check(late[0] == 0 and late[1] == 4 and late[2] == due and late[3].contains("Too Late") and late[3].contains("no new level"), "too late: what the guardian has, no keystone, no level")
	check((await end.call(3, 40, 100.0, true))[1] == 40 and (await end.call(150, 149, 100.0, true))[1] == 150, "an easy one takes nothing back, and nothing is deeper than the deepest")
	var fell: Array = await end.call(5, 4, 100.0, false)
	check(fell[0] == 0 and fell[1] == 4 and fell[2] == 0 and fell[3].contains("guardian lives"), "leaving spends the keystone, and nothing is paid")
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
				p.skills.cd.clear()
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
	check(AffixData.POWERS.size() == 40 and AffixData.POWERS.keys().filter(func(q): return AffixData.roll(dice, 40, "boss").has(q) and AffixData.POWERS[q].get("no_boss", false)).is_empty(), "%d powers, and a boss has none that need a pack" % AffixData.POWERS.size())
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
	check(sizes == {"leader": 4, "leader horde": 6, "champion": 3, "champion horde": 5}, "a leader has a name of its own and three with it; a horde is more %s" % [sizes])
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
		if pw == "hardened": ok = e.health.max_health > RiftData.life_of("leader", rm.def.level, rm.deals) * 1.0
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
				"cyclone":      # it wanders: he stands in its way
					if i >= 80: for z in get_nodes_in_group("hazard"): if z.kind == "ball" and z.live(): p.global_position = z.global_position
					ok = ok or p.health.current < p.health.max_health - 2.0
				"starfall", "reaper": ok = ok or p.health.current < p.health.max_health - 2.0
				"bonestorm": ok = ok or p.health.current < p.health.max_health - 2.0 or rm.get_children().any(func(n): return n is Hazard and n.kind == "ring" and n.live() and (n.h.gaps as Array).size() == 3 and n.t > 1.6)      # (he may stand in one of its gaps)
				"ground", "doom", "tethering", "tidal", "ringing": ok = ok or p.health.current < p.health.max_health - 2.0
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
				"arcane": ok = ok or p.health.current < p.health.max_health and rm.get_children().any(func(n): return n is Hazard and n.kind == "beam" and n.f("spin") != 0.0 and n.global_position.distance_to(p.global_position) < 200.0)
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
	check(is_equal_approx(RiftData.item_mods("w_sword_excalibur").damage as float, 0.12 * RiftData.ITEM) and is_equal_approx(RiftData.item_mods("g_cyber_legs", 2).dash_charges as float, 1.0), "every thing has the same strength, whatever rift it came from; counts do not grow")
	var rs := RunState.new()
	var pl := Player.new()
	root.add_child(pl)
	check(rs.equip("r_tyr", pl, "", 5) and rs.equip("r_tyr", pl, "", 9) and rs.relics.size() == 1, "another copy takes the place of the one worn")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var seen := {}
	var good := true
	for id in RelicsData.all():
		var n := ItemData.lines_of(id)
		var it := ItemData.roll(rng, id)
		var stats := (it.lines as Array).map(func(l): return l[0])
		good = good and stats.size() == n and stats.all(func(s): return stats.count(s) == 1 and ItemData.pool(id).has(s) and RelicsData.EFFECT_STATS.has(s) and Modifiers.CAPS.has(s) or s == "special_dmg")
		seen[it.lines[0][0]] = true
	check(good and seen.size() >= 10, "every relic rolls its own lines, all of stats combat knows (%d kinds seen first)" % seen.size())
	var plain := ItemData.of(0)
	var own: float = RelicsData.get_def("r_tyr").mods.damage * RiftData.ITEM
	var fine := {"lines": [["damage", 100, 0]], "sealed": false}
	check(is_equal_approx(ItemData.total("r_tyr", fine).damage as float, own + 0.12) and is_equal_approx(ItemData.total("r_tyr", plain).damage as float, own), "lines add to the relic's own stats")
	check(is_equal_approx(ItemData.value(["damage", 100, 1], ItemData.of(0, "r_tyr")), 0.24), "a demonic line counts double")
	check(ItemData.luck_of(fine) == 100, "a perfect line is all luck")
	var staked := {"id": "r_tyr", "rank": 0, "lines": [["damage", 3, 0]], "sealed": false, "wagered": true}
	check(ItemData.clean("r_tyr", staked, false) == staked, "lines rerolled at the Wager Table stay with the item in the save")
	check(rs.equip("r_tyr", pl, "", fine) and is_equal_approx(pl.mods.total("damage"), own + 0.12), "a worn copy gives its lines")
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
	check(b.shards == a.shards and b.worn == a.worn and int(SaveService.read(SaveService.path).version) == ProgressionData.SAVE_VERSION and b.items == a.items, "the conversion happens once")
	check(FileAccess.file_exists(SaveService.path + ".v1.bak"), "what he had before is kept beside it")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path + ".v1.bak"))
	var c := SaveService.validate({"version": 6, "rift_best": 999, "keystones": -4, "items": {"r_tyr": 900, "nope": 1}, "worn": {"knight": {"ring_1": "r_tyr", "ring_2": "r_tyr", "head": "r_tyr", "amulet": "a_horus"}, "sword": {"ring_1": "r_tyr"}}})
	check(c.rift_best == 150 and c.keystones == 0 and one.call(c, "nope").is_empty() and c.worn.knight == {"ring_1": one.call(c, "r_tyr").uid} and not c.worn.has("sword"), "a broken save is cleaned")
	var d := SaveService.validate({"version": 3, "items": {"r_tyr": {"level": 7.0, "lines": [["damage", 500.0, 0.0], ["bogus", 5, 0], ["crit", 40.0, 1.0], ["echo", 1, 0]], "sealed": true}}})
	check(one.call(d, "r_tyr").lines == [["damage", 100, 0], ["crit", 40, 1], ["echo", 1, 0]] and one.call(d, "r_tyr").sealed, "a sealed copy survives the save as it is; false lines do not")
	var up := SaveService.validate({"version": 3, "items": {"h_ajax": {"level": 7, "lines": [["max_health", 88, 0]], "sealed": false}}})
	check(one.call(up, "h_ajax").lines.size() >= 2 and one.call(up, "h_ajax").lines[0] == ["max_health", 88, 0], "an older item keeps its line and gains the ones a legendary has")
	var g := Game.new()
	root.add_child(g)
	g.save = SaveService.defaults()
	g.go_hub()
	g.start_run(1)
	check(g.run == null, "no keystone rift without a keystone")
	g.save.keystones = 1
	g.start_run(40)
	check(g.run.rs.level == 1 and g.save.keystones == 0, "the first keystone rift is level 1 whatever is asked, and takes the keystone")
	g.run.finish(true)
	check(g.save.rift_best == 1 and g.save.keystones == 1, "closing level 1 opens level 2 and returns the keystone")
	g.go_hub()
	g.start_run(2)
	check(g.run.rs.level == 2, "level 2 can be entered")
	g.run.finish(false)
	check(g.save.rift_best == 1 and g.save.keystones == 0, "leaving spends the keystone and opens nothing")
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
	check(absi(made[1].pays() - roundi(RiftData.guardian_shards(30) * 1.95 * (1.0 + made[1].player.mods.total("shards")))) <= 1 and made[1].pays() > made[0].pays(), "and its guardian pays for it")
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
	for i in RunController.STREAK_MIN + 2:
		var e: Enemy = rc0.room.add_enemy("cursed_sentinel", rc0.room.entry)
		e.points = 1.0
		rc0._on_enemy_died(e)
	var full_p := rc0.player.weapons.power
	rc0.rs.shards = 0
	rc0._process(2.9)
	var alive := rc0.streak == RunController.STREAK_MIN + 2
	rc0._process(0.2)
	check(alive and rc0.streak == 0 and full_p == RunController.STREAK_POWER and rc0.rs.shards == 0, "Slaughter: every %dth kill gives Power" % RunController.STREAK_MIN)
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
		var it := ItemData.roll(rng, id)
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
	var boots := ItemData.roll(rng, "g_storms_legs", 0, 1)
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
		for id in ["g_bell_head", "g_bell_torso", "g_bell_shoulders", "t_karna", "a_brisingamen"]: m.add_all(RiftData.item_mods(id, 2 if lv == 150 else int(lv == 100)))      # what is worn there
		share[lv] = 12.0 * RiftData.dmg_mult(lv) * (1.0 - minf(m.total("armor"), 0.6)) / (100.0 * (1.0 + m.total("max_health")))
	check(share[150] < 0.7 and share[150] > share[1] and share[1] > share[0], "blows hurt more with every level but never kill at once (%.0f%% of his life in the dungeon, %.0f%% at 1, %.0f%% at 150)" % [share[0] * 100.0, share[1] * 100.0, share[150] * 100.0])
	var up := true
	for lv in range(0, 150):
		up = up and RiftData.hp_mult(lv + 1) > RiftData.hp_mult(lv) and RiftData.dmg_mult(lv + 1) > RiftData.dmg_mult(lv)
	var life := func(lv: int) -> float: return RiftData.life_of("boss", lv, {})
	check(is_equal_approx(RiftData.deep(25), 1.0) and life.call(150) / life.call(100) > 15.0 and life.call(150) > 6e10, "the last levels are the edge of the best things there are: their guardian has %s life, that of level 100 %s" % [Fx.short(life.call(150)), Fx.short(life.call(100))])
	check(up, "every level is harder than the last, and level 1 than a normal rift")
